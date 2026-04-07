import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/models/ads/ad_response.dto.dart';
import 'package:picstouch_mobile/services/ad.service.dart';

final adServiceProvider = Provider<AdService>((ref) => AdService());

final adsByPlacementProvider = FutureProvider.family<List<AdResponseDto>, AdPlacement?>((ref, placement) async {
  final service = ref.read(adServiceProvider);
  try {
    // placement별 요청을 분리하되, 서버가 placement를 unknown으로 돌려줄 수 있으므로 placement 요청 시 unknown도 허용
    final allowUnknown = placement != null;
    final ads = await service.fetchAds(placement: placement, allowUnknownPlacement: allowUnknown);
    // Debug log for ad fetch
    // ignore: avoid_print
    print('[adsProvider:$placement] fetched ${ads.length} ads');
    for (final ad in ads) {
      // ignore: avoid_print
      print(' - ad: ${ad.id} / ${ad.name} placement=${ad.placement} image=${ad.imageUrl}');
    }
    return ads;
  } catch (error) {
    // ignore: avoid_print
    print('[adsProvider:$placement] failed to fetch ads: $error');
    return [];
  }
});

// 타임라인 전용 광고 (between_photos)
final adsProvider =
    FutureProvider<List<AdResponseDto>>((ref) async => await ref.watch(adsByPlacementProvider(AdPlacement.betweenPhotos).future));
