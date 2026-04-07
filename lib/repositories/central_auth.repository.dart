import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:picstouch_mobile/constants/constants.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/models/auth/central_login_response.model.dart';
import 'package:picstouch_mobile/models/auth/social_provider_config.model.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class CentralAuthRepository {
  CentralAuthRepository({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = (baseUrl ?? kCentralApiBaseUrl).replaceFirst(RegExp(r'/$'), '');

  final http.Client _client;
  final String _baseUrl;

  Future<void> signup({
    required String email,
    required String name,
    required String password,
    required String phoneNumber,
    required String verificationId,
  }) async {
    final instanceCode = (Store.tryGet(StoreKey.centralInstanceCode) ?? '')
        .toString()
        .replaceAll(RegExp(r'\D'), '')
        .trim();
    if (!RegExp(r'^\d{10}$').hasMatch(instanceCode)) {
      throw Exception('먼저 10자리 인스턴스 코드를 등록하세요.');
    }

    final uri = Uri.parse('$_baseUrl/v1/auth/signup');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'name': name,
        'password': password,
        'phoneNumber': phoneNumber,
        'verificationId': verificationId,
        'instanceCode': instanceCode,
      }),
    );

    if (response.statusCode >= 400) {
      final body = response.body.isEmpty ? null : jsonDecode(response.body);
      throw Exception(_extractErrorMessage(body, fallback: '회원가입에 실패했습니다.'));
    }
  }

  Future<CentralLoginResponse> login({
    required String identifier,
    required String password,
    String? deviceLabel,
  }) async {
    final uri = Uri.parse('$_baseUrl/v1/auth/login');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'phoneNumber': identifier,
        'password': password,
        if (deviceLabel != null) 'deviceLabel': deviceLabel,
      }),
    );

    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '로그인에 실패했습니다.'));
    }

    if (body == null) {
      throw Exception('잘못된 응답입니다.');
    }

    return CentralLoginResponse.fromJson(body);
  }

  Future<CentralLoginResponse> loginSocial({
    required String provider,
    required String authorizationCode,
    String? state,
    String? deviceLabel,
  }) async {
    final uri = Uri.parse('$_baseUrl/v1/auth/social/login');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'provider': provider,
        'authorizationCode': authorizationCode,
        if (state != null) 'state': state,
        if (deviceLabel != null) 'deviceLabel': deviceLabel,
      }),
    );

    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '소셜 로그인에 실패했습니다.'));
    }

    if (body == null) {
      throw Exception('잘못된 응답입니다.');
    }

    return CentralLoginResponse.fromJson(body);
  }

  Future<void> completeProfile({String? password, String? phoneNumber, String? name}) async {
    final token = Store.tryGet(StoreKey.centralAccessToken);
    if (token == null) {
      throw Exception('중앙 인증 토큰이 없습니다.');
    }

    final uri = Uri.parse('$_baseUrl/v1/auth/complete-profile');
    final response = await _client.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        if (password != null && password.isNotEmpty) 'password': password,
        if (phoneNumber != null && phoneNumber.isNotEmpty) 'phoneNumber': phoneNumber,
        if (name != null && name.isNotEmpty) 'name': name,
      }),
    );

    if (response.statusCode >= 400) {
      final body = response.body.isEmpty ? null : jsonDecode(response.body);
      throw Exception(_extractErrorMessage(body, fallback: '프로필 보완에 실패했습니다.'));
    }
  }

  Future<Map<String, dynamic>> requestPhoneVerification(String phoneNumber, {String? purpose}) async {
    final uri = Uri.parse('$_baseUrl/v1/auth/phone/send-code');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'phoneNumber': phoneNumber,
        if (purpose != null && purpose.isNotEmpty) 'purpose': purpose,
      }),
    );
    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '핀코드 요청에 실패했습니다.'));
    }
    return body ?? <String, dynamic>{};
  }

  Future<Map<String, dynamic>> verifyPhoneCode({required String verificationId, required String code}) async {
    final uri = Uri.parse('$_baseUrl/v1/auth/phone/verify-code');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'verificationId': verificationId, 'code': code}),
    );
    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '핀코드 확인에 실패했습니다.'));
    }
    return body ?? <String, dynamic>{};
  }

  Future<void> sendSwInstallEmail({required String email}) async {
    final uri = Uri.parse('$_baseUrl/v1/email/sw-install');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );

    final body = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '이메일 전송에 실패했습니다.'));
    }
  }

  Future<Map<String, dynamic>> findId({
    required String name,
    required String phoneNumber,
    required String verificationId,
  }) async {
    final uri = Uri.parse('$_baseUrl/v1/auth/find-id');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'phoneNumber': phoneNumber,
        'verificationId': verificationId,
      }),
    );
    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '아이디 찾기에 실패했습니다.'));
    }
    return body ?? <String, dynamic>{};
  }

  Future<Map<String, dynamic>> requestPasswordResetCode({
    required String email,
    required String phoneNumber,
  }) async {
    final uri = Uri.parse('$_baseUrl/v1/auth/password-reset/request-code');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'phoneNumber': phoneNumber,
      }),
    );
    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '인증요청에 실패했습니다.'));
    }
    return body ?? <String, dynamic>{};
  }

  String _extractErrorMessage(Object? body, {required String fallback}) {
    if (body is Map<String, dynamic>) {
      final message = body['message'];
      if (message is List) {
        final parts = message.map((e) => e?.toString()).whereType<String>().map((e) => e.trim()).where((e) => e.isNotEmpty);
        final text = parts.join('\n');
        return text.isEmpty ? fallback : text;
      }
      if (message != null) {
        final text = message.toString().trim();
        if (text.isNotEmpty) {
          return text;
        }
      }
    }
    return fallback;
  }

  Future<void> completePasswordReset({
    required String email,
    required String phoneNumber,
    required String verificationId,
    required String newPassword,
  }) async {
    final uri = Uri.parse('$_baseUrl/v1/auth/password-reset/complete');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'phoneNumber': phoneNumber,
        'verificationId': verificationId,
        'newPassword': newPassword,
      }),
    );
    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      final message = body?['message']?.toString() ?? '비밀번호 재설정에 실패했습니다.';
      throw Exception(message);
    }
  }

  Future<List<SocialProviderConfig>> fetchSocialProviders() async {
    final uri = Uri.parse(kCentralSocialProvidersUrl);
    final response = await _client.get(uri);
    if (response.statusCode >= 400) {
      final body = response.body.isEmpty ? null : jsonDecode(response.body);
      final message = body is Map<String, dynamic> && body['message'] != null
          ? body['message'].toString()
          : '소셜 로그인 설정을 불러오지 못했습니다.';
      throw Exception(message);
    }

    final data = response.body.isEmpty ? <dynamic>[] : jsonDecode(response.body) as List<dynamic>;
    return data
        .whereType<Map<String, dynamic>>()
        .map(SocialProviderConfig.fromJson)
        .toList(growable: false);
  }

  Future<void> registerFcmToken({
    required String token,
    String? platform,
    String? deviceLabel,
  }) async {
    final accessToken = Store.tryGet(StoreKey.centralAccessToken);
    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('중앙 인증 토큰이 없습니다.');
    }

    final uri = Uri.parse('$_baseUrl/v1/fcm/tokens');
    final response = await _client.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({
        'token': token,
        if (platform != null && platform.isNotEmpty) 'platform': platform,
        if (deviceLabel != null && deviceLabel.isNotEmpty) 'deviceLabel': deviceLabel,
      }),
    );

    if (response.statusCode >= 400) {
      final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
      final message = body?['message']?.toString() ?? 'FCM 토큰 등록에 실패했습니다.';
      throw Exception(message);
    }
  }

  Future<Map<String, dynamic>> requestWithdrawCode() async {
    final token = Store.tryGet(StoreKey.centralAccessToken);
    if (token == null || token.isEmpty) {
      throw Exception('중앙 인증 토큰이 없습니다.');
    }

    final uri = Uri.parse('$_baseUrl/v1/auth/withdraw/request-code');
    final response = await _client.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({}),
    );

    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '회원탈퇴 인증요청에 실패했습니다.'));
    }

    return body ?? <String, dynamic>{};
  }

  Future<void> confirmWithdraw({required String verificationId}) async {
    final token = Store.tryGet(StoreKey.centralAccessToken);
    if (token == null || token.isEmpty) {
      throw Exception('중앙 인증 토큰이 없습니다.');
    }

    final uri = Uri.parse('$_baseUrl/v1/auth/withdraw/confirm');
    final response = await _client.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'verificationId': verificationId}),
    );

    final body = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '회원탈퇴에 실패했습니다.'));
    }
  }
}

final centralAuthRepositoryProvider = Provider(
  (ref) => CentralAuthRepository(),
);
