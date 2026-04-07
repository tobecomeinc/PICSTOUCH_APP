import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_udid/flutter_udid.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/constants/constants.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/domain/models/user.model.dart';
import 'package:picstouch_mobile/domain/services/user.service.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/infrastructure/entities/user.entity.drift.dart';
import 'package:picstouch_mobile/infrastructure/repositories/db.repository.dart';
import 'package:picstouch_mobile/models/auth/central_login_response.model.dart';
import 'package:picstouch_mobile/models/auth/auth_state.model.dart';
import 'package:picstouch_mobile/models/auth/login_response.model.dart';
import 'package:picstouch_mobile/providers/api.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/db.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/user.provider.dart';
import 'package:picstouch_mobile/services/api.service.dart';
import 'package:picstouch_mobile/services/auth.service.dart';
import 'package:picstouch_mobile/services/secure_storage.service.dart';
import 'package:picstouch_mobile/services/server_discovery.service.dart';
import 'package:picstouch_mobile/services/upload.service.dart';
import 'package:picstouch_mobile/services/widget.service.dart';
import 'package:picstouch_mobile/utils/hash.dart';
import 'package:picstouch_mobile/utils/debug_print.dart';
import 'package:logging/logging.dart';
import 'package:openapi/api.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    // NOTE: AuthNotifier 상태는 앱 전역에서 안정적으로 유지되어야 해서,
    // 하위 의존성 provider(invalidate 등) 변화로 notifier가 재생성되지 않도록 read()를 사용한다.
    ref.read(authServiceProvider),
    ref.read(apiServiceProvider),
    ref.read(userServiceProvider),
    ref.read(uploadServiceProvider),
    ref.read(secureStorageServiceProvider),
    ref.read(widgetServiceProvider),
    ref.read(driftProvider),
    ref.read(serverDiscoveryServiceProvider),
  );
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;
  final ApiService _apiService;
  final UserService _userService;
  final UploadService _uploadService;
  final SecureStorageService _secureStorageService;
  final WidgetService _widgetService;
  final Drift _drift;
  final ServerDiscoveryService _serverDiscoveryService;
  final _log = Logger("AuthenticationNotifier");
  StreamSubscription<String>? _fcmTokenRefreshSubscription;

  static const Duration _timeoutDuration = Duration(seconds: 7);

  Future<void> _setFirebaseUserContext(CentralUser user) async {
    try {
      await FirebaseCrashlytics.instance.setUserIdentifier(user.id);
      await FirebaseCrashlytics.instance.setCustomKey('central_email', user.email);
      await FirebaseCrashlytics.instance.setCustomKey('central_is_admin', user.isAdmin);
      await FirebaseAnalytics.instance.setUserId(id: user.id);
    } catch (error, stackTrace) {
      _log.warning('Failed to set Firebase user context', error, stackTrace);
    }
  }

  Future<void> _clearFirebaseUserContext() async {
    try {
      await FirebaseCrashlytics.instance.setUserIdentifier('');
      await FirebaseAnalytics.instance.setUserId(id: null);
    } catch (error, stackTrace) {
      _log.warning('Failed to clear Firebase user context', error, stackTrace);
    }
  }

  Future<void> _tryRegisterFcmToken({required String deviceLabel}) async {
    try {
      if (Platform.isIOS) {
        await FirebaseMessaging.instance.requestPermission(alert: true, badge: true, sound: true);
      }

      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) {
        return;
      }

      final platform = Platform.isAndroid ? 'android' : Platform.isIOS ? 'ios' : 'unknown';
      await _authService.registerFcmToken(token: token, platform: platform, deviceLabel: deviceLabel);
      await FirebaseMessaging.instance.subscribeToTopic('picstouch_all');
      await FirebaseMessaging.instance.subscribeToTopic('picstouch_$platform');

      _fcmTokenRefreshSubscription ??= FirebaseMessaging.instance.onTokenRefresh.listen((nextToken) async {
        if (nextToken.isEmpty) {
          return;
        }
        try {
          await _authService.registerFcmToken(token: nextToken, platform: platform, deviceLabel: deviceLabel);
        } catch (error, stackTrace) {
          _log.warning('Failed to refresh FCM token', error, stackTrace);
        }
      });
    } catch (error, stackTrace) {
      _log.warning('Failed to register FCM token', error, stackTrace);
    }
  }

  AuthNotifier(
    this._authService,
    this._apiService,
    this._userService,
    this._uploadService,
    this._secureStorageService,
    this._widgetService,
    this._drift,
    this._serverDiscoveryService,
  ) : super(
        const AuthState(
          deviceId: "",
          userId: "",
          userEmail: "",
          name: '',
          profileImagePath: '',
          isAdmin: false,
          isAuthenticated: false,
        ),
      );

  Future<String> validateServerUrl(String url) {
    return _authService.validateServerUrl(url);
  }

  /// Validating the url is the alternative connecting server url without
  /// saving the information to the local database
  Future<bool> validateAuxilaryServerUrl(String url) async {
    try {
      final validEndpoint = await _apiService.resolveEndpoint(url);
      return await _authService.validateAuxilaryServerUrl(validEndpoint);
    } catch (_) {
      return false;
    }
  }

  Future<LoginResponse> login(String identifier, String password) async {
    CentralLoginResponse? centralResponse;
    try {
      centralResponse = await _authService.loginCentral(identifier, password, deviceLabel: "mobile-app");
      await _authService.saveCentralAuthInfo(centralResponse);
      await _setFirebaseUserContext(centralResponse.user);
      await _tryRegisterFcmToken(deviceLabel: 'mobile-app');
    } catch (error, stackTrace) {
      _log.severe("Central auth login failed", error, stackTrace);
      rethrow;
    }

    return loginWithCentralImmichToken();
  }

  Future<void> loginCentralOnly(String identifier, String password) async {
    final centralResponse = await _authService.loginCentral(identifier, password, deviceLabel: 'mobile-app');
    await _authService.saveCentralAuthInfo(centralResponse);
    await _setFirebaseUserContext(centralResponse.user);
    await _tryRegisterFcmToken(deviceLabel: 'mobile-app');
  }

  Future<Map<String, dynamic>> claimInstance(String code) async {
    final sanitized = code.replaceAll(RegExp(r'\D'), '');
    if (sanitized.length != 10) {
      throw Exception('10자리 코드를 입력하세요.');
    }
    // 로그인 단계에서 "정원 초과"로 막히지 않도록, 여기서는 존재 여부만 확인한다.
    // 실제 가입 가능 여부(정원)는 서버의 claimInstance에서 신규 멤버십 생성 시점에 판단한다.
    await _authService.verifyInstanceCodeExists(sanitized);
    final response = await _authService.claimInstance(sanitized);
    final instanceId = response['instanceId']?.toString();
    if (instanceId == null || instanceId.isEmpty) {
      throw Exception('인스턴스 정보를 가져오지 못했습니다.');
    }
    await Store.put(StoreKey.centralInstanceId, instanceId);
    await Store.put(StoreKey.centralInstanceCode, response['code']?.toString() ?? sanitized);
    return response;
  }

  Future<Map<String, dynamic>> verifyInstanceCode(String code) async {
    final sanitized = code.replaceAll(RegExp(r'\D'), '');
    if (sanitized.length != 10) {
      throw Exception('10자리 코드를 입력하세요.');
    }
    return _authService.verifyInstanceCode(sanitized);
  }

  Future<Map<String, dynamic>> verifyInstanceCodeExists(String code) async {
    final sanitized = code.replaceAll(RegExp(r'\D'), '');
    if (sanitized.length != 10) {
      throw Exception('10자리 코드를 입력하세요.');
    }
    return _authService.verifyInstanceCodeExists(sanitized);
  }

  Future<void> loginImmichOnly(String identifier, String password) async {
    final response = await _authService.login(identifier, password);
    final fallbackUser = UserDto(
      id: response.userId,
      email: response.userEmail,
      name: response.name,
      isAdmin: response.isAdmin,
      profileChangedAt: DateTime.now(),
      hasProfileImage: response.profileImagePath.isNotEmpty,
    );
    await saveAuthInfo(accessToken: response.accessToken, fallbackUserDto: fallbackUser);
  }

  Future<void> signupCentral({
    required String email,
    required String name,
    required String password,
    required String phoneNumber,
    required String verificationId,
  }) {
    return _authService.signupCentral(
      email: email,
      name: name,
      password: password,
      phoneNumber: phoneNumber,
      verificationId: verificationId,
    );
  }

  Future<CentralLoginResponse> loginWithSocial({
    required String provider,
    required String authorizationCode,
    String? state,
  }) async {
    final response = await _authService.loginCentralSocial(
      provider: provider,
      authorizationCode: authorizationCode,
      state: state,
      deviceLabel: 'mobile-app',
    );
    await _authService.saveCentralAuthInfo(response);
    await _setFirebaseUserContext(response.user);
    await _tryRegisterFcmToken(deviceLabel: 'mobile-app');
    return response;
  }

  Future<LoginResponse> loginWithCentralImmichToken() async {
    final centralToken = Store.tryGet(StoreKey.centralAccessToken);
    final instanceId = Store.tryGet(StoreKey.centralInstanceId);
    if (centralToken == null || centralToken.isEmpty || instanceId == null || instanceId.isEmpty) {
      throw Exception('중앙 인증 정보를 찾을 수 없습니다. 다시 로그인해주세요.');
    }

    var serverEndpoint = Store.tryGet(StoreKey.serverEndpoint);
    if (serverEndpoint == null || serverEndpoint.isEmpty) {
      await _serverDiscoveryService.triggerDiscovery(force: true);
      serverEndpoint = Store.tryGet(StoreKey.serverEndpoint);
    }
    if (serverEndpoint == null || serverEndpoint.isEmpty) {
      throw Exception('로컬 픽스터치 서버를 찾을 수 없습니다. 같은 Wi-Fi인지 확인해 주세요.');
    }

    await _apiService.setEndpoint(serverEndpoint);
    final response = await _authService.loginWithCentralToken(token: centralToken, instanceId: instanceId);
    final fallbackUser = UserDto(
      id: response.userId,
      email: response.userEmail,
      name: response.name,
      isAdmin: response.isAdmin,
      profileChangedAt: DateTime.now(),
      hasProfileImage: response.profileImagePath.isNotEmpty,
    );
    await saveAuthInfo(accessToken: response.accessToken, fallbackUserDto: fallbackUser);
    return response;
  }

  Future<void> completeCentralProfile({String? password, String? phoneNumber, String? name}) {
    return _authService.completeCentralProfile(password: password, phoneNumber: phoneNumber, name: name);
  }

  Future<Map<String, dynamic>> sendPhoneCode(String phoneNumber, {String? purpose}) {
    return _authService.requestPhoneCode(phoneNumber, purpose: purpose);
  }

  Future<Map<String, dynamic>> verifyPhoneCode({
    required String verificationId,
    required String code,
  }) {
    return _authService.verifyPhoneCode(verificationId: verificationId, code: code);
  }

  Future<Map<String, dynamic>> findCentralId({
    required String name,
    required String phoneNumber,
    required String verificationId,
  }) {
    return _authService.findCentralId(
      name: name,
      phoneNumber: phoneNumber,
      verificationId: verificationId,
    );
  }

  Future<Map<String, dynamic>> requestPasswordResetCode({
    required String email,
    required String phoneNumber,
  }) {
    return _authService.requestPasswordResetCode(
      email: email,
      phoneNumber: phoneNumber,
    );
  }

  Future<void> completePasswordReset({
    required String email,
    required String phoneNumber,
    required String verificationId,
    required String newPassword,
  }) {
    return _authService.completePasswordReset(
      email: email,
      phoneNumber: phoneNumber,
      verificationId: verificationId,
      newPassword: newPassword,
    );
  }

  Future<Map<String, dynamic>> requestWithdrawCode() {
    return _authService.requestWithdrawCode();
  }

  Future<void> confirmWithdraw({required String verificationId}) {
    return _authService.confirmWithdraw(verificationId: verificationId);
  }

  Future<void> logout() async {
    _log.warning('logout() called', null, StackTrace.current);
    try {
      await _fcmTokenRefreshSubscription?.cancel();
      _fcmTokenRefreshSubscription = null;
      await _secureStorageService.delete(kSecuredPinCode);
      await _widgetService.clearCredentials();

      await _authService.logout();
      await _uploadService.cancelBackup();
    } finally {
      await _clearFirebaseUserContext();
      await _authService.clearCentralAuthInfo();
      await _cleanUp();
    }
  }

  Future<void> _cleanUp() async {
    _log.info('Auth state cleanup (set isAuthenticated=false)');
    state = const AuthState(
      deviceId: "",
      userId: "",
      userEmail: "",
      name: '',
      profileImagePath: '',
      isAdmin: false,
      isAuthenticated: false,
    );
  }

  void updateUserProfileImagePath(String path) {
    state = state.copyWith(profileImagePath: path);
  }

  Future<bool> changePassword(String newPassword) async {
    try {
      await _authService.changePassword(newPassword);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> saveAuthInfo({
    required String accessToken,
    CentralUser? fallbackUser,
    UserDto? fallbackUserDto,
  }) async {
    await _apiService.setAccessToken(accessToken, persistToStore: true);

    final serverEndpoint = Store.get(StoreKey.serverEndpoint);
    final customHeaders = Store.tryGet(StoreKey.customHeaders);
    await _widgetService.writeCredentials(serverEndpoint, accessToken, customHeaders);

    // Get the deviceid from the store if it exists, otherwise generate a new one
    String deviceId = Store.tryGet(StoreKey.deviceId) ?? await FlutterUdid.consistentUdid;

    UserDto? user = _userService.tryGetMyUser();

    if (fallbackUserDto != null) {
      await Store.put(StoreKey.deviceId, deviceId);
      await Store.put(StoreKey.deviceIdHash, fastHash(deviceId));
      await Store.put(StoreKey.accessToken, accessToken);
      user = fallbackUserDto;
      await Store.put(StoreKey.currentUser, user);
    } else if (fallbackUser != null) {
      await Store.put(StoreKey.deviceId, deviceId);
      await Store.put(StoreKey.deviceIdHash, fastHash(deviceId));
      await Store.put(StoreKey.accessToken, accessToken);
      user = UserDto(
        id: fallbackUser.id,
        email: fallbackUser.email,
        name: fallbackUser.name,
        isAdmin: fallbackUser.isAdmin,
        quotaSizeInBytes: 0,
        quotaUsageInBytes: 0,
        hasProfileImage: false,
        profileChangedAt: DateTime.now(),
        avatarColor: AvatarColor.primary,
      );
      await Store.put(StoreKey.currentUser, user);
    } else {
      try {
        final serverUser = await _userService.refreshMyUser().timeout(_timeoutDuration);
        if (serverUser == null) {
          _log.severe("Unable to get user information from the server.");
        } else {
          user = serverUser;
          await Store.put(StoreKey.deviceId, deviceId);
          await Store.put(StoreKey.deviceIdHash, fastHash(deviceId));
          await Store.put(StoreKey.accessToken, accessToken);
        }
      } on ApiException catch (error, stackTrace) {
        if (error.code == 401) {
          _log.severe("Unauthorized access, token likely expired. Logging out.");
          return false;
        }
        _log.severe("Error getting user information from the server [API EXCEPTION]", stackTrace);
      } catch (error, stackTrace) {
        _log.severe("Error getting user information from the server [CATCH ALL]", error, stackTrace);
        dPrint(() => "Error getting user information from the server [CATCH ALL] $error $stackTrace");
      }
    }

    // If the user is null, the login was not successful
    // and we don't have a local copy of the user from a prior successful login
    if (user == null) {
      _log.severe("saveAuthInfo failed - user is null (token stored but auth state not updated)");
      return false;
    }

    state = state.copyWith(
      deviceId: deviceId,
      userId: user.id,
      userEmail: user.email,
      isAuthenticated: true,
      name: user.name,
      isAdmin: user.isAdmin,
    );
    _log.info(
      'saveAuthInfo ok (stateUserId=${state.userId} isAuthenticated=${state.isAuthenticated} email=${state.userEmail} tokenLength=${accessToken.length} endpoint=${Store.tryGet(StoreKey.serverEndpoint)})',
    );

    await _upsertRemoteUser(user);

    unawaited(_serverDiscoveryService.triggerDiscovery());

    return true;
  }

  Future<void> _upsertRemoteUser(UserDto user) async {
    final companion = UserEntityCompanion(
      id: Value(user.id),
      name: Value(user.name),
      email: Value(user.email),
      hasProfileImage: Value(user.hasProfileImage),
      profileChangedAt: Value(user.profileChangedAt),
      avatarColor: Value(user.avatarColor),
    );

    await _drift.into(_drift.userEntity).insertOnConflictUpdate(companion);
  }

  Future<void> saveWifiName(String wifiName) async {
    await Store.put(StoreKey.preferredWifiName, wifiName);
  }

  Future<void> saveLocalEndpoint(String url) async {
    await Store.put(StoreKey.localEndpoint, url);
  }

  String? getSavedWifiName() {
    return Store.tryGet(StoreKey.preferredWifiName);
  }

  String? getSavedLocalEndpoint() {
    return Store.tryGet(StoreKey.localEndpoint);
  }

  /// Returns the current server endpoint (with /api) URL from the store
  String? getServerEndpoint() {
    return Store.tryGet(StoreKey.serverEndpoint);
  }

  Future<String?> setOpenApiServiceEndpoint() {
    return _authService.setOpenApiServiceEndpoint();
  }

  Future<bool> unlockPinCode(String pinCode) {
    return _authService.unlockPinCode(pinCode);
  }

  Future<void> lockPinCode() {
    return _authService.lockPinCode();
  }

  Future<void> setupPinCode(String pinCode) {
    return _authService.setupPinCode(pinCode);
  }
}
