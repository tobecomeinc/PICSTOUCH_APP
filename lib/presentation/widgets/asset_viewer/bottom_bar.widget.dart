import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/constants/enums.dart';
import 'package:picstouch_mobile/domain/models/asset/base_asset.model.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/archive_action_button.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/delete_action_button.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/delete_local_action_button.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/edit_image_action_button.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/share_action_button.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/unarchive_action_button.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/upload_action_button.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/asset_viewer/asset_viewer.state.dart';
import 'package:picstouch_mobile/models/ads/ad_response.dto.dart';
import 'package:picstouch_mobile/providers/ads/ads.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/asset_viewer/current_asset.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/readonly_mode.provider.dart';
import 'package:picstouch_mobile/providers/routes.provider.dart';
import 'package:picstouch_mobile/providers/user.provider.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/widgets/asset_viewer/video_controls.dart';
import 'package:picstouch_mobile/constants/constants.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../../theme/text_styles.dart';

class ViewerBottomBar extends ConsumerWidget {
  const ViewerBottomBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(assetViewerProvider.select((s) => s.currentIndex));
    final adList = ref.watch(adsByPlacementProvider(AdPlacement.betweenAlbumDetail)).valueOrNull ?? const <AdResponseDto>[];
    final ad = _pickAdForIndex(adList, currentIndex);

    if (ad != null) {
      return Container(
        color: Colors.black.withAlpha(140),
        padding: EdgeInsets.only(bottom: context.padding.bottom + 12, top: 12, left: 16, right: 16),
        child: _AdViewerBar(ad: ad),
      );
    }

    final asset = ref.watch(currentAssetNotifier);
    if (asset == null) {
      return const SizedBox.shrink();
    }

    final isReadonlyModeEnabled = ref.watch(readonlyModeProvider);
    final user = ref.watch(currentUserProvider);
    final isOwner = asset is RemoteAsset && asset.ownerId == user?.id;
    final isSheetOpen = ref.watch(assetViewerProvider.select((s) => s.showingBottomSheet));
    int opacity = ref.watch(assetViewerProvider.select((state) => state.backgroundOpacity));
    final showControls = ref.watch(assetViewerProvider.select((s) => s.showingControls));
    final isInLockedView = ref.watch(inLockedViewProvider);
    final isArchived = asset is RemoteAsset && asset.visibility == AssetVisibility.archive;

    if (!showControls) {
      opacity = 0;
    }

    final actions = <Widget>[
      const ShareActionButton(source: ActionSource.viewer),
      if (asset.isLocalOnly) const UploadActionButton(source: ActionSource.viewer),
      // if (asset.type == AssetType.image) const EditImageActionButton(),
      if (isOwner) ...[
        if (asset.hasRemote && isOwner && isArchived)
          const UnArchiveActionButton(source: ActionSource.viewer)
        else
          const ArchiveActionButton(source: ActionSource.viewer),
        asset.isLocalOnly
            ? const DeleteLocalActionButton(source: ActionSource.viewer)
            : const DeleteActionButton(source: ActionSource.viewer, showConfirmation: true),
      ],
    ];

    return IgnorePointer(
      ignoring: opacity < 255,
      child: AnimatedOpacity(
        opacity: opacity / 255,
        duration: Durations.short2,
        child: AnimatedSwitcher(
          duration: Durations.short4,
          child: isSheetOpen
              ? const SizedBox.shrink()
              : Theme(
                  data: context.themeData.copyWith(
                    iconTheme: const IconThemeData(size: 22, color: Colors.white),
                    textTheme: context.themeData.textTheme.copyWith(
                      labelLarge: context.themeData.textTheme.labelLarge?.copyWith(color: Colors.white),
                    ),
                  ),
                  child: Container(
                    color: Colors.black.withAlpha(140),
                    padding: EdgeInsets.only(bottom: context.padding.bottom, top: 12, left: 12, right: 12),
                    child: ad != null
                        ? _AdViewerBar(ad: ad)
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (asset.isVideo) const VideoControls(),
                              if (!isInLockedView && !isReadonlyModeEnabled)
                                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: actions),
                            ],
                          ),
                  ),
                ),
        ),
      ),
    );
  }

  AdResponseDto? _pickAdForIndex(List<AdResponseDto> ads, int index) {
    if (ads.isEmpty || index < 0) return null;
    const interval = 6; // after every 5 assets, we insert an ad slot
    if ((index + 1) % interval != 0) return null;
    final adIndex = (index ~/ interval) % ads.length;
    return ads[adIndex];
  }
}

class _AdViewerBar extends StatelessWidget {
  const _AdViewerBar({required this.ad});

  final AdResponseDto ad;

  String _resolveImageUrl() {
    final url = ad.imageUrl;
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    final base = Uri.parse(kCentralApiBaseUrl);
    final origin = Uri(scheme: base.scheme, host: base.host, port: base.hasPort ? base.port : null).toString();
    return '$origin$url';
  }

  void _openLink() {
    final link = ad.ctaLink;
    if (link == null || link.isEmpty) return;
    final uri = link.startsWith('http') ? link : 'https://$link';
    launchUrlString(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          ad.brand,
          style: context.textTheme.labelSmall?.copyWith(color: Colors.white70),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          ad.name,
          style: context.textTheme.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _openLink,
          style: FilledButton.styleFrom(
            backgroundColor: ColorPalette.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text('광고 바로가기', style: getTextStyle(16,FontWeight.w700, color: Colors.white)),
        ),
        SizedBox(height: context.padding.bottom > 0 ? 8 : 0),
      ],
    );
  }
}
