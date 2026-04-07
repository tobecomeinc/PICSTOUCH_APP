import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/entities/album.entity.dart';
import 'package:picstouch_mobile/entities/asset.entity.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/extensions/theme_extensions.dart';
import 'package:picstouch_mobile/extensions/translate_extensions.dart';
import 'package:picstouch_mobile/providers/user.provider.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/services/api.service.dart';
import 'package:picstouch_mobile/utils/image_url_builder.dart';
import 'package:picstouch_mobile/widgets/common/immich_thumbnail.dart';
import 'package:openapi/api.dart';

class AlbumThumbnailCard extends ConsumerWidget {
  final Function()? onTap;

  /// Whether or not to show the owner of the album (or "Owned")
  /// in the subtitle of the album
  final bool showOwner;
  final bool showTitle;

  const AlbumThumbnailCard({super.key, required this.album, this.onTap, this.showOwner = false, this.showTitle = true});

  final Album album;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var cardSize = constraints.maxWidth;

        buildEmptyThumbnail() {
          return Container(
            height: cardSize,
            width: cardSize,
            decoration: BoxDecoration(color: context.colorScheme.surfaceContainerHigh),
            child: Center(
              child: Icon(Icons.no_photography, size: cardSize * .15, color: ColorPalette.primary),
            ),
          );
        }

        String? coverAssetId;
        final userId = ref.watch(currentUserProvider)?.id;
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
              image: ImmichThumbnail.imageProvider(assetId: coverAssetId!, userId: userId),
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

        buildAlbumTextRow() {
          // Add the owner name to the subtitle
          String? owner;
          if (showOwner) {
            if (album.ownerId == ref.read(currentUserProvider)?.id) {
              owner = 'owned'.tr();
            } else if (album.ownerName != null) {
              owner = 'shared_by_user'.t(context: context, args: {'user': album.ownerName!});
            }
          }

          return Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'items_count'.t(context: context, args: {'count': album.assetCount}),
                ),
                if (owner != null) const TextSpan(text: ' • '),
                if (owner != null) TextSpan(text: owner),
              ],
              style: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.onSurfaceSecondary),
            ),
            overflow: TextOverflow.fade,
          );
        }

        return GestureDetector(
          onTap: onTap,
          child: Flex(
            direction: Axis.vertical,
            children: [
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: cardSize,
                      height: cardSize,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.all(Radius.circular(20)),
                        child: album.thumbnail.value == null ? buildEmptyThumbnail() : buildAlbumThumbnail(),
                      ),
                    ),
                    if (showTitle) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: SizedBox(
                          width: cardSize,
                          child: Text(
                            album.name,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleSmall?.copyWith(
                              color: context.colorScheme.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      buildAlbumTextRow(),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
