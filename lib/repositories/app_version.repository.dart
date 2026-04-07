import 'dart:convert';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:picstouch_mobile/constants/constants.dart';
import 'package:picstouch_mobile/models/app_version.model.dart';

class AppVersionRepository {
  AppVersionRepository({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = (baseUrl ?? kCentralApiBaseUrl).replaceFirst(RegExp(r'/$'), '');

  final http.Client _client;
  final String _baseUrl;

  Future<AppVersionInfo?> fetchLatest() async {
    final uri = Uri.parse('$_baseUrl/v1/app-version');
    final response = await _client.get(uri);

    if (response.statusCode >= 400) {
      throw Exception('앱 버전 정보를 불러오지 못했습니다.');
    }

    if (response.body.isEmpty) {
      return null;
    }

    final body = jsonDecode(response.body);
    if (body is Map<String, dynamic>) {
      return AppVersionInfo.fromJson(body);
    }

    return null;
  }
}

final appVersionRepositoryProvider = Provider((ref) => AppVersionRepository());
