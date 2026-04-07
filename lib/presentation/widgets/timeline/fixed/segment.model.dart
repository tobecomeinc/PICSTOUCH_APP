import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/asset/base_asset.model.dart';
import 'package:picstouch_mobile/domain/services/timeline.service.dart';
import 'package:picstouch_mobile/presentation/widgets/asset_viewer/asset_viewer.page.dart';
import 'package:picstouch_mobile/presentation/widgets/images/thumbnail_tile.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/timeline/fixed/row.dart';
import 'package:picstouch_mobile/presentation/widgets/timeline/header.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/timeline/segment.model.dart';
import 'package:picstouch_mobile/presentation/widgets/timeline/segment_builder.dart';
import 'package:picstouch_mobile/presentation/widgets/timeline/timeline.state.dart';
import 'package:picstouch_mobile/presentation/widgets/timeline/timeline_drag_region.dart';
import 'package:picstouch_mobile/providers/asset_viewer/is_motion_video_playing.provider.dart';
import 'package:picstouch_mobile/providers/haptic_feedback.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/timeline.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/readonly_mode.provider.dart';
import 'package:picstouch_mobile/providers/ads/ads.provider.dart';
import 'package:picstouch_mobile/providers/timeline/multiselect.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/models/ads/ad_response.dto.dart';
import 'package:picstouch_mobile/services/ad.service.dart';
import 'package:picstouch_mobile/constants/constants.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:url_launcher/url_launcher_string.dart';

class FixedSegment extends Segment {
  final double tileHeight;
  final int columnCount;
  final double mainAxisExtend;

  const FixedSegment({
    required super.firstIndex,
    required super.lastIndex,
    required super.startOffset,
    required super.endOffset,
    required super.firstAssetIndex,
    required super.bucket,
    required this.tileHeight,
    required this.columnCount,
    required super.headerExtent,
    required super.spacing,
    required super.header,
  }) : assert(tileHeight != 0),
       mainAxisExtend = tileHeight + spacing;

  @override
  double indexToLayoutOffset(int index) {
    final relativeIndex = index - gridIndex;
    return relativeIndex < 0 ? startOffset : gridOffset + (mainAxisExtend * relativeIndex);
  }

  @override
  int getMinChildIndexForScrollOffset(double scrollOffset) {
    final adjustedOffset = scrollOffset - gridOffset;
    if (!adjustedOffset.isFinite || adjustedOffset < 0) return firstIndex;
    return gridIndex + (adjustedOffset / mainAxisExtend).floor();
  }

  @override
  int getMaxChildIndexForScrollOffset(double scrollOffset) {
    final adjustedOffset = scrollOffset - gridOffset;
    if (!adjustedOffset.isFinite || adjustedOffset < 0) return firstIndex;
    return gridIndex + (adjustedOffset / mainAxisExtend).ceil() - 1;
  }

  @override
  Widget builder(BuildContext context, int index) {
    final rowIndexInSegment = index - (firstIndex + 1);
    final assetIndex = rowIndexInSegment * columnCount;
    final assetCount = bucket.assetCount;
    final numberOfAssets = math.min(columnCount, assetCount - assetIndex);

    if (index == firstIndex) {
      return TimelineHeader(bucket: bucket, header: header, height: headerExtent, assetOffset: firstAssetIndex);
    }

    return _FixedSegmentRow(
      assetIndex: firstAssetIndex + assetIndex,
      assetCount: numberOfAssets,
      tileHeight: tileHeight,
      spacing: spacing,
    );
  }
}

class _FixedSegmentRow extends ConsumerWidget {
  final int assetIndex;
  final int assetCount;
  final double tileHeight;
  final double spacing;

  const _FixedSegmentRow({
    required this.assetIndex,
    required this.assetCount,
    required this.tileHeight,
    required this.spacing,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isScrubbing = ref.watch(timelineStateProvider.select((s) => s.isScrubbing));
    final timelineService = ref.read(timelineServiceProvider);

    if (isScrubbing) {
      return _buildPlaceholder(context);
    }
    if (timelineService.hasRange(assetIndex, assetCount)) {
      return _buildAssetRow(context, ref, timelineService.getAssets(assetIndex, assetCount), timelineService);
    }

    return FutureBuilder<List<BaseAsset>>(
      future: timelineService.loadAssets(assetIndex, assetCount),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _buildPlaceholder(context);
        }
        return _buildAssetRow(context, ref, snapshot.requireData, timelineService);
      },
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    return SegmentBuilder.buildPlaceholder(context, assetCount, size: Size.square(tileHeight), spacing: spacing);
  }

  Widget _buildAssetRow(BuildContext context, WidgetRef ref, List<BaseAsset> assets, TimelineService timelineService) {
    final ads = ref.watch(adsProvider).valueOrNull ?? const <AdResponseDto>[];
    return FixedTimelineRow(
      dimension: tileHeight,
      spacing: spacing,
      textDirection: Directionality.of(context),
      children: [
        for (int i = 0; i < assets.length; i++)
          TimelineAssetIndexWrapper(
            assetIndex: assetIndex + i,
            segmentIndex: 0, // For simplicity, using 0 for now
            child: _buildTile(context, assets[i], ads, timelineService, assetIndex + i),
          ),
      ],
    );
  }

  Widget _buildTile(
    BuildContext context,
    BaseAsset asset,
    List<AdResponseDto> ads,
    TimelineService timelineService,
    int globalIndex,
  ) {
    final ad = _pickAdForIndex(ads, globalIndex);
    if (ad != null) {
      return _AdTile(ad: ad, tileSize: tileHeight);
    }

    return _AssetTileWidget(
      key: ValueKey(Object.hash(asset.heroTag, globalIndex, timelineService.hashCode)),
      asset: asset,
      assetIndex: globalIndex,
    );
  }

  AdResponseDto? _pickAdForIndex(List<AdResponseDto> ads, int globalIndex) {
    if (ads.isEmpty) return null;
    const interval = 10;
    if ((globalIndex + 1) % interval != 0) return null;
    final adIndex = (globalIndex ~/ interval) % ads.length;
    return ads[adIndex];
  }
}

class _AssetTileWidget extends ConsumerWidget {
  final BaseAsset asset;
  final int assetIndex;

  const _AssetTileWidget({super.key, required this.asset, required this.assetIndex});

  Future _handleOnTap(BuildContext ctx, WidgetRef ref, int assetIndex, BaseAsset asset, int? heroOffset) async {
    final multiSelectState = ref.read(multiSelectProvider);

    if (multiSelectState.forceEnable || multiSelectState.isEnabled) {
      ref.read(multiSelectProvider.notifier).toggleAssetSelection(asset);
    } else {
      await ref.read(timelineServiceProvider).loadAssets(assetIndex, 1);
      ref.read(isPlayingMotionVideoProvider.notifier).playing = false;
      AssetViewer.setAsset(ref, asset);
      ctx.pushRoute(
        AssetViewerRoute(
          initialIndex: assetIndex,
          timelineService: ref.read(timelineServiceProvider),
          heroOffset: heroOffset,
        ),
      );
    }
  }

  void _handleOnLongPress(WidgetRef ref, BaseAsset asset) {
    final multiSelectState = ref.read(multiSelectProvider);
    if (multiSelectState.isEnabled || multiSelectState.forceEnable) {
      return;
    }

    ref.read(hapticFeedbackProvider.notifier).heavyImpact();
    ref.read(multiSelectProvider.notifier).toggleAssetSelection(asset);
  }

  bool _getLockSelectionStatus(WidgetRef ref) {
    final lockSelectionAssets = ref.read(multiSelectProvider.select((state) => state.lockedSelectionAssets));

    if (lockSelectionAssets.isEmpty) {
      return false;
    }

    return lockSelectionAssets.contains(asset);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heroOffset = TabsRouterScope.of(context)?.controller.activeIndex ?? 0;

    final lockSelection = _getLockSelectionStatus(ref);
    final showStorageIndicator = ref.watch(timelineArgsProvider.select((args) => args.showStorageIndicator));
    final isReadonlyModeEnabled = ref.watch(readonlyModeProvider);

    return RepaintBoundary(
      child: GestureDetector(
        onTap: () => lockSelection ? null : _handleOnTap(context, ref, assetIndex, asset, heroOffset),
        onLongPress: () => lockSelection || isReadonlyModeEnabled ? null : _handleOnLongPress(ref, asset),
        child: ThumbnailTile(
          asset,
          lockSelection: lockSelection,
          showStorageIndicator: showStorageIndicator,
          heroOffset: heroOffset,
        ),
      ),
    );
  }
}

class _AdTile extends StatelessWidget {
  final AdResponseDto ad;
  final double tileSize;

  const _AdTile({required this.ad, required this.tileSize});

  String _resolveImageUrl() {
    final url = ad.imageUrl;
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;

    final base = Uri.parse(kCentralApiBaseUrl);
    final origin = Uri(scheme: base.scheme, host: base.host, port: base.hasPort ? base.port : null).toString();
    return '$origin$url';
  }

  void _openLink(BuildContext context) async {
    final link = ad.ctaLink;
    if (link == null || link.isEmpty) return;
    final uri = link.startsWith('http') ? link : 'https://$link';
    await launchUrlString(uri, mode: LaunchMode.externalApplication);
  }

  void _showAdDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: _AdImage(url: _resolveImageUrl()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ad.brand, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.grey[700])),
                    const SizedBox(height: 2),
                    Text(
                      ad.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: FilledButton(
                  onPressed: () => _openLink(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: ColorPalette.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('광고 바로가기', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showAdDialog(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _AdImage(url: _resolveImageUrl()),
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.campaign_rounded, color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text('광고', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white)),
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

class _AdImage extends StatelessWidget {
  final String url;

  const _AdImage({required this.url});

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return Container(color: Colors.grey[200]);
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(color: Colors.grey[200]),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: Colors.grey[200],
          alignment: Alignment.center,
          child: const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
        );
      },
    );
  }
}
