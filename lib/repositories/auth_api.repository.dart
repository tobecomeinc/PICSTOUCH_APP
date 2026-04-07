import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/models/auth/login_response.model.dart';
import 'package:picstouch_mobile/providers/api.provider.dart';
import 'package:picstouch_mobile/repositories/api.repository.dart';
import 'package:picstouch_mobile/services/api.service.dart';
import 'package:openapi/api.dart';

final authApiRepositoryProvider = Provider((ref) => AuthApiRepository(ref.watch(apiServiceProvider)));

class AuthApiRepository extends ApiRepository {
  final ApiService _apiService;

  AuthApiRepository(this._apiService);

  Future<void> changePassword(String newPassword) async {
    await _apiService.usersApi.updateMyUser(UserUpdateMeDto(password: newPassword));
  }

  Future<LoginResponse> login(String identifier, String password) async {
    final loginResponseDto = await checkNull(
      _apiService.authenticationApi.login(LoginCredentialDto(email: identifier, password: password)),
    );

    return _mapLoginReponse(loginResponseDto);
  }

  Future<LoginResponse> loginWithCentralToken({required String token, required String instanceId}) async {
    final loginResponseDto = await checkNull(
      _apiService.picstouchCentralLogin(token: token, instanceId: instanceId),
    );

    return _mapLoginReponse(loginResponseDto);
  }

  Future<void> logout() async {
    if (_apiService.apiClient.basePath.isEmpty) return;

    await _apiService.authenticationApi.logout().timeout(const Duration(seconds: 7));
  }

  _mapLoginReponse(LoginResponseDto dto) {
    return LoginResponse(
      accessToken: dto.accessToken,
      isAdmin: dto.isAdmin,
      name: dto.name,
      profileImagePath: dto.profileImagePath,
      shouldChangePassword: dto.shouldChangePassword,
      userEmail: dto.userEmail,
      userId: dto.userId,
    );
  }

  Future<bool> unlockPinCode(String pinCode) async {
    try {
      await _apiService.authenticationApi.unlockAuthSession(SessionUnlockDto(pinCode: pinCode));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> setupPinCode(String pinCode) {
    return _apiService.authenticationApi.setupPinCode(PinCodeSetupDto(pinCode: pinCode));
  }

  Future<void> lockPinCode() {
    return _apiService.authenticationApi.lockAuthSession();
  }
}
