import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:picstouch_mobile/entities/album.entity.dart';
import 'package:picstouch_mobile/entities/asset.entity.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/extensions/translate_extensions.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/services/api.service.dart';
import 'package:picstouch_mobile/utils/image_url_builder.dart';
import 'package:picstouch_mobile/widgets/common/immich_thumbnail.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:openapi/api.dart';

class AlbumThumbnailListTile extends StatelessWidget {
  const AlbumThumbnailListTile({super.key, required this.album, this.onTap});

  final Album album;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    var cardSize = 68.0;

    buildEmptyThumbnail() {
      return Container(
        decoration: BoxDecoration(color: context.isDarkTheme ? Colors.grey[800] : Colors.grey[200]),
        child: SizedBox(
          height: cardSize,
          width: cardSize,
          child: const Center(child: Icon(Icons.no_photography)),
        ),
      );
    }

    String? coverAssetId;
    final coverAsset = album.thumbnail.value;
    if (coverAsset != null) {
      coverAssetId = coverAsset.remoteId;
    } else if (album.remoteThumbnailAssetId != null) {
      coverAssetId = album.remoteThumbnailAssetId;
    } else if (album.remoteAssets.isNotEmpty) {
      coverAssetId = album.remoteAssets.first.remoteId;
    } else if (album.assets.isNotEmpty) {
      coverAssetId = album.assets.first.remoteId;
    }

    buildAlbumThumbnail() {
      if (coverAsset != null) {
        return ImmichThumbnail(asset: coverAsset, width: cardSize, height: cardSize);
      }
      if (coverAssetId != null) {
        return Image(
          image: ImmichThumbnail.imageProvider(assetId: coverAssetId!),
          width: cardSize,
          height: cardSize,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => buildEmptyThumbnail(),
        );
      }
      final fallbackUrl = getAlbumThumbnailUrl(album, type: AssetMediaSize.thumbnail);
      if (fallbackUrl.isNotEmpty) {
        return CachedNetworkImage(
          width: cardSize,
          height: cardSize,
          fit: BoxFit.cover,
          imageUrl: fallbackUrl,
          httpHeaders: ApiService.getRequestHeaders(),
          cacheKey: getAlbumThumbNailCacheKey(album, type: AssetMediaSize.thumbnail),
          errorWidget: (_, __, ___) => buildEmptyThumbnail(),
        );
      }
      return buildEmptyThumbnail();
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap:
          onTap ??
          () {
            context.pushRoute(AlbumViewerRoute(albumId: album.id));
          },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              child: coverAssetId == null && coverAsset == null ? buildEmptyThumbnail() : buildAlbumThumbnail(),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      album.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'items_count'.t(context: context, args: {'count': album.assetCount}),
                          style: const TextStyle(fontSize: 12),
                        ),
                        if (album.shared) ...[
                          const Text(' • ', style: TextStyle(fontSize: 12)),
                          Text('shared'.tr(), style: const TextStyle(fontSize: 12)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
