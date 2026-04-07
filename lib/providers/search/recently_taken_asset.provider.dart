import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/entities/asset.entity.dart';
import 'package:picstouch_mobile/services/asset.service.dart';

final recentlyTakenAssetProvider = FutureProvider<List<Asset>>((ref) async {
  final assetService = ref.read(assetServiceProvider);

  return assetService.getRecentlyTakenAssets();
});
