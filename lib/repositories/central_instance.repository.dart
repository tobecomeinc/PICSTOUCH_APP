import 'dart:convert';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:picstouch_mobile/constants/constants.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';

class CentralInstanceRepository {
  CentralInstanceRepository({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = (baseUrl ?? kCentralApiBaseUrl).replaceFirst(RegExp(r'/$'), '');

  final http.Client _client;
  final String _baseUrl;

  Future<Map<String, dynamic>> claimInstance(String code) async {
    final uri = Uri.parse('$_baseUrl/v1/instances/claim');
    final token = Store.tryGet(StoreKey.centralAccessToken);
    final headers = {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    final response = await _client.post(
      uri,
      headers: headers,
      body: jsonEncode({'code': code}),
    );

    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '인스턴스 등록에 실패했습니다.'));
    }

    return body ?? <String, dynamic>{};
  }

  Future<Map<String, dynamic>> verifyInstance(String code) async {
    final uri = Uri.parse('$_baseUrl/v1/instances/verify');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'code': code}),
    );

    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '코드 검증에 실패했습니다.'));
    }

    return body ?? <String, dynamic>{};
  }

  Future<Map<String, dynamic>> verifyInstanceExists(String code) async {
    final uri = Uri.parse('$_baseUrl/v1/instances/exists');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'code': code}),
    );

    final body = response.body.isEmpty ? null : jsonDecode(response.body) as Map<String, dynamic>?;
    if (response.statusCode >= 400) {
      throw Exception(_extractErrorMessage(body, fallback: '코드 확인에 실패했습니다.'));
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
}

final centralInstanceRepositoryProvider = Provider((ref) => CentralInstanceRepository());
