import 'dart:async';
import 'dart:io';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/domain/utils/background_sync.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/models/auth/auxilary_endpoint.model.dart';
import 'package:picstouch_mobile/models/auth/central_login_response.model.dart';
import 'package:picstouch_mobile/models/auth/login_response.model.dart';
import 'package:picstouch_mobile/providers/api.provider.dart';
import 'package:picstouch_mobile/providers/app_settings.provider.dart';
import 'package:picstouch_mobile/providers/background_sync.provider.dart';
import 'package:picstouch_mobile/repositories/auth.repository.dart';
import 'package:picstouch_mobile/repositories/auth_api.repository.dart';
import 'package:picstouch_mobile/repositories/central_auth.repository.dart';
import 'package:picstouch_mobile/repositories/central_instance.repository.dart';
import 'package:picstouch_mobile/services/api.service.dart';
import 'package:picstouch_mobile/services/app_settings.service.dart';
import 'package:picstouch_mobile/services/network.service.dart';
import 'package:logging/logging.dart';
import 'package:openapi/api.dart';

final authServiceProvider = Provider(
  (ref) => AuthService(
    ref.watch(authApiRepositoryProvider),
    ref.watch(authRepositoryProvider),
    ref.watch(centralAuthRepositoryProvider),
    ref.watch(centralInstanceRepositoryProvider),
    ref.watch(apiServiceProvider),
    ref.watch(networkServiceProvider),
    ref.watch(backgroundSyncProvider),
    ref.watch(appSettingsServiceProvider),
  ),
);

class AuthService {
  final AuthApiRepository _authApiRepository;
  final AuthRepository _authRepository;
  final CentralAuthRepository _centralAuthRepository;
  final CentralInstanceRepository _centralInstanceRepository;
  final ApiService _apiService;
  final NetworkService _networkService;
  final BackgroundSyncManager _backgroundSyncManager;
  final AppSettingsService _appSettingsService;
  final _log = Logger("AuthService");

  AuthService(
    this._authApiRepository,
    this._authRepository,
    this._centralAuthRepository,
    this._centralInstanceRepository,
    this._apiService,
    this._networkService,
    this._backgroundSyncManager,
    this._appSettingsService,
  );

  /// Validates the provided server URL by resolving and setting the endpoint.
  /// Also sets the device info header and stores the valid URL.
  ///
  /// [url] - The server URL to be validated.
  ///
  /// Returns the validated and resolved server URL as a [String].
  ///
  /// Throws an exception if the URL cannot be resolved or set.
  Future<String> validateServerUrl(String url) async {
    final validUrl = await _apiService.resolveAndSetEndpoint(url);
    await _apiService.setDeviceInfoHeader();
    Store.put(StoreKey.serverUrl, validUrl);

    return validUrl;
  }

  Future<bool> validateAuxilaryServerUrl(String url) async {
    final httpclient = HttpClient();
    bool isValid = false;

    try {
      final uri = Uri.parse('$url/users/me');
      final request = await httpclient.getUrl(uri);

      // add auth token + any configured custom headers
      final customHeaders = ApiService.getRequestHeaders();
      customHeaders.forEach((key, value) {
        request.headers.add(key, value);
      });

      final response = await request.close();
      if (response.statusCode == 200) {
        isValid = true;
      }
    } catch (error) {
      _log.severe("Error validating auxiliary endpoint", error);
    } finally {
      httpclient.close();
    }

    return isValid;
  }

  Future<LoginResponse> login(String identifier, String password) {
    return _authApiRepository.login(identifier, password);
  }

  Future<LoginResponse> loginWithCentralToken({required String token, required String instanceId}) {
    return _authApiRepository.loginWithCentralToken(token: token, instanceId: instanceId);
  }

  Future<CentralLoginResponse> loginCentral(String identifier, String password, {String? deviceLabel}) {
    return _centralAuthRepository.login(identifier: identifier, password: password, deviceLabel: deviceLabel);
  }

  Future<CentralLoginResponse> loginCentralSocial({
    required String provider,
    required String authorizationCode,
    String? state,
    String? deviceLabel,
  }) {
    return _centralAuthRepository.loginSocial(
      provider: provider,
      authorizationCode: authorizationCode,
      state: state,
      deviceLabel: deviceLabel,
    );
  }

  Future<void> completeCentralProfile({String? password, String? phoneNumber, String? name}) {
    return _centralAuthRepository.completeProfile(password: password, phoneNumber: phoneNumber, name: name);
  }

  Future<Map<String, dynamic>> requestPhoneCode(String phoneNumber, {String? purpose}) {
    return _centralAuthRepository.requestPhoneVerification(phoneNumber, purpose: purpose);
  }

  Future<Map<String, dynamic>> verifyPhoneCode({required String verificationId, required String code}) {
    return _centralAuthRepository.verifyPhoneCode(verificationId: verificationId, code: code);
  }

  Future<Map<String, dynamic>> findCentralId({
    required String name,
    required String phoneNumber,
    required String verificationId,
  }) {
    return _centralAuthRepository.findId(
      name: name,
      phoneNumber: phoneNumber,
      verificationId: verificationId,
    );
  }

  Future<Map<String, dynamic>> requestPasswordResetCode({
    required String email,
    required String phoneNumber,
  }) {
    return _centralAuthRepository.requestPasswordResetCode(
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
    return _centralAuthRepository.completePasswordReset(
      email: email,
      phoneNumber: phoneNumber,
      verificationId: verificationId,
      newPassword: newPassword,
    );
  }

  Future<void> signupCentral({
    required String email,
    required String name,
    required String password,
    required String phoneNumber,
    required String verificationId,
  }) {
    return _centralAuthRepository.signup(
      email: email,
      name: name,
      password: password,
      phoneNumber: phoneNumber,
      verificationId: verificationId,
    );
  }

  Future<void> saveCentralAuthInfo(CentralLoginResponse response) async {
    await Store.put(StoreKey.centralAccessToken, response.accessToken);
    await Store.put(StoreKey.centralAccessTokenExpiresAt, response.expiresAt.toIso8601String());
    await Store.put(StoreKey.centralUserEmail, response.user.email);
    await Store.put(StoreKey.centralUserName, response.user.name);
  }

  Future<void> registerFcmToken({
    required String token,
    String? platform,
    String? deviceLabel,
  }) {
    return _centralAuthRepository.registerFcmToken(
      token: token,
      platform: platform,
      deviceLabel: deviceLabel,
    );
  }

  Future<Map<String, dynamic>> requestWithdrawCode() {
    return _centralAuthRepository.requestWithdrawCode();
  }

  Future<void> confirmWithdraw({required String verificationId}) {
    return _centralAuthRepository.confirmWithdraw(verificationId: verificationId);
  }

  Future<void> clearCentralAuthInfo() async {
    await Store.delete(StoreKey.centralAccessToken);
    await Store.delete(StoreKey.centralAccessTokenExpiresAt);
    await Store.delete(StoreKey.centralUserEmail);
    await Store.delete(StoreKey.centralUserName);
    await Store.delete(StoreKey.centralInstanceId);
  }

  Future<Map<String, dynamic>> claimInstance(String code) {
    return _centralInstanceRepository.claimInstance(code);
  }

  Future<Map<String, dynamic>> verifyInstanceCode(String code) {
    return _centralInstanceRepository.verifyInstance(code);
  }

  Future<Map<String, dynamic>> verifyInstanceCodeExists(String code) {
    return _centralInstanceRepository.verifyInstanceExists(code);
  }

  /// Performs user logout operation by making a server request and clearing local data.
  ///
  /// This method attempts to log out the user through the authentication API repository.
  /// If the server request fails, the error is logged but local data is still cleared.
  /// The local data cleanup is guaranteed to execute regardless of the server request outcome.
  ///
  /// Throws any unhandled exceptions from the API request or local data clearing operations.
  Future<void> logout() async {
    try {
      await _authApiRepository.logout();
    } catch (error, stackTrace) {
      _log.severe("Error logging out", error, stackTrace);
    } finally {
      await clearLocalData().catchError((error, stackTrace) {
        _log.severe("Error clearing local data", error, stackTrace);
      });

      await _appSettingsService.setSetting(AppSettingsEnum.enableBackup, false);
    }
  }

  /// Clears all local authentication-related data.
  ///
  /// This method performs a concurrent deletion of:
  /// - Authentication repository data
  /// - Current user information
  /// - Access token
  /// - Asset ETag
  ///
  /// All deletions are executed in parallel using [Future.wait].
  Future<void> clearLocalData() async {
    // Cancel any ongoing background sync operations before clearing data
    await _backgroundSyncManager.cancel();
    // ApiService is a keepAlive provider; its in-memory token must be cleared
    // to prevent it from re-populating StoreKey.accessToken during endpoint switches.
    _apiService.clearInMemoryAccessToken();
    await Future.wait([
      _authRepository.clearLocalData(),
      Store.delete(StoreKey.currentUser),
      Store.delete(StoreKey.accessToken),
      Store.delete(StoreKey.assetETag),
      Store.delete(StoreKey.centralAccessToken),
      Store.delete(StoreKey.centralAccessTokenExpiresAt),
      Store.delete(StoreKey.centralUserEmail),
      Store.delete(StoreKey.centralUserName),
      Store.delete(StoreKey.autoEndpointSwitching),
      Store.delete(StoreKey.preferredWifiName),
      Store.delete(StoreKey.localEndpoint),
      Store.delete(StoreKey.externalEndpointList),
    ]);
  }

  Future<void> changePassword(String newPassword) {
    try {
      return _authApiRepository.changePassword(newPassword);
    } catch (error, stackTrace) {
      _log.severe("Error changing password", error, stackTrace);
      rethrow;
    }
  }

  Future<String?> setOpenApiServiceEndpoint() async {
    final enable = _authRepository.getEndpointSwitchingFeature();
    if (!enable) {
      return null;
    }

    final wifiName = await _networkService.getWifiName();
    final savedWifiName = _authRepository.getPreferredWifiName();
    String? endpoint;

    if (wifiName == savedWifiName) {
      endpoint = await _setLocalConnection();
    }

    endpoint ??= await _setRemoteConnection();

    return endpoint;
  }

  Future<String?> _setLocalConnection() async {
    try {
      final localEndpoint = _authRepository.getLocalEndpoint();
      if (localEndpoint != null) {
        await _apiService.resolveAndSetEndpoint(localEndpoint);
        return localEndpoint;
      }
    } catch (error, stackTrace) {
      _log.severe("Cannot set local endpoint", error, stackTrace);
    }

    return null;
  }

  Future<String?> _setRemoteConnection() async {
    List<AuxilaryEndpoint> endpointList;

    try {
      endpointList = _authRepository.getExternalEndpointList();
    } catch (error, stackTrace) {
      _log.severe("Cannot get external endpoint", error, stackTrace);
      return null;
    }

    for (final endpoint in endpointList) {
      try {
        return await _apiService.resolveAndSetEndpoint(endpoint.url);
      } on ApiException catch (error) {
        _log.severe("Cannot resolve endpoint", error);
        continue;
      } catch (_) {
        _log.severe("Auxiliary server is not valid");
        continue;
      }
    }

    return null;
  }

  Future<bool> unlockPinCode(String pinCode) {
    return _authApiRepository.unlockPinCode(pinCode);
  }

  Future<void> lockPinCode() {
    return _authApiRepository.lockPinCode();
  }

  Future<void> setupPinCode(String pinCode) {
    return _authApiRepository.setupPinCode(pinCode);
  }
}
