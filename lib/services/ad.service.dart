import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:picstouch_mobile/constants/constants.dart';
import 'package:picstouch_mobile/models/ads/ad_response.dto.dart';

class AdService {
  AdService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<AdResponseDto>> fetchAds({AdPlacement? placement, bool allowUnknownPlacement = false}) async {
    final targetPlacement = placement == AdPlacement.unknown ? null : placement;
    final uri = _buildUri(targetPlacement);
    final response = await _client.get(uri, headers: const {'Accept': 'application/json'});
    if (response.statusCode >= 400 && targetPlacement != null) {
      // placement 필터가 거부되는 경우 무조건 전체 조회로 한 번 더 시도
      final fallbackUri = _buildUri(null);
      final fallback = await _client.get(fallbackUri, headers: const {'Accept': 'application/json'});
      if (fallback.statusCode >= 400) {
        throw Exception('광고를 불러오지 못했습니다 (${fallback.statusCode}): ${fallback.body}');
      }
      return _filterByPlacement(_parseAds(fallback.body), targetPlacement, allowUnknownPlacement);
    }

    if (response.statusCode >= 400) {
      throw Exception('광고를 불러오지 못했습니다 (${response.statusCode}): ${response.body}');
    }

    final ads = _parseAds(response.body);
    final filtered = _filterByPlacement(ads, targetPlacement, allowUnknownPlacement);

    if (targetPlacement != null && filtered.isEmpty) {
      // 정상 응답이지만 결과가 비어있는 경우, placement 없이 한 번 더 요청 후 필터링
      final fallback = await _client.get(_buildUri(null), headers: const {'Accept': 'application/json'});
      if (fallback.statusCode < 400) {
        final fallbackAds = _parseAds(fallback.body);
        final fallbackFiltered = _filterByPlacement(fallbackAds, targetPlacement, allowUnknownPlacement);
        if (fallbackFiltered.isNotEmpty) return fallbackFiltered;
      }
    }

    return filtered;
  }

  Uri _buildUri(AdPlacement? placement) {
    return Uri.parse('$kCentralApiBaseUrl/v1/public/ads').replace(
      queryParameters: placement != null ? {'placement': _encodePlacement(placement)} : null,
    );
  }

  List<AdResponseDto> _parseAds(String body) {
    final list = body.isEmpty ? <dynamic>[] : jsonDecode(body) as List<dynamic>;
    return list.map((json) => AdResponseDto.fromJson(json as Map<String, dynamic>)).toList();
  }

  List<AdResponseDto> _filterByPlacement(
    List<AdResponseDto> ads,
    AdPlacement? placement,
    bool allowUnknownPlacement,
  ) {
    if (placement == null) return ads;
    return ads
        .where(
          (ad) => ad.placement == placement || (allowUnknownPlacement && ad.placement == AdPlacement.unknown),
        )
        .toList();
  }

  String _encodePlacement(AdPlacement placement) {
    switch (placement) {
      case AdPlacement.betweenPhotos:
        return 'between-photos';
      case AdPlacement.betweenAlbumDetail:
        return 'between-album-detail';
      case AdPlacement.unknown:
        return '';
    }
  }
}
