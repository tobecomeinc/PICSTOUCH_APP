import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/asset/base_asset.model.dart';
import 'package:picstouch_mobile/domain/models/exif.model.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/extensions/translate_extensions.dart';
import 'package:picstouch_mobile/providers/infrastructure/asset_viewer/current_asset.provider.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:url_launcher/url_launcher.dart';

class SheetLocationDetails extends ConsumerStatefulWidget {
  const SheetLocationDetails({super.key});

  @override
  ConsumerState createState() => _SheetLocationDetailsState();
}

class _SheetLocationDetailsState extends ConsumerState<SheetLocationDetails> {
  BaseAsset? asset;
  ExifInfo? exifInfo;

  String? _getLocationName(ExifInfo? exifInfo) {
    if (exifInfo == null) {
      return null;
    }

    final cityName = exifInfo.city;
    final stateName = exifInfo.state;

    if (cityName != null && stateName != null) {
      return "$cityName, $stateName";
    }
    return null;
  }

  void _onExifChanged(AsyncValue<ExifInfo?>? previous, AsyncValue<ExifInfo?> current) {
    asset = ref.read(currentAssetNotifier);
    setState(() {
      exifInfo = current.valueOrNull;
    });
  }

  @override
  void initState() {
    super.initState();
    ref.listenManual(currentAssetExifProvider, _onExifChanged, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    final hasCoordinates = exifInfo?.hasCoordinates ?? false;

    // Guard no lat/lng
    if (!hasCoordinates || (asset != null && asset is LocalAsset && asset!.hasRemote)) {
      return const SizedBox.shrink();
    }

    final remoteId = asset is LocalAsset ? (asset as LocalAsset).remoteId : (asset as RemoteAsset).id;
    final locationName = _getLocationName(exifInfo);
    final coordinates = "${exifInfo!.latitude!.toStringAsFixed(4)}, ${exifInfo!.longitude!.toStringAsFixed(4)}";

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 16.0, horizontal: context.isMobile ? 16.0 : 56.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              "exif_bottom_sheet_location".t(context: context),
              style: context.textTheme.labelMedium?.copyWith(
                color: context.textTheme.labelMedium?.color?.withAlpha(200),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (locationName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Text(locationName, style: context.textTheme.labelLarge),
            ),
          Text(
            coordinates,
            style: context.textTheme.labelMedium?.copyWith(color: context.textTheme.labelMedium?.color?.withAlpha(150)),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              final lat = exifInfo!.latitude!;
              final lng = exifInfo!.longitude!;
              final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
              launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            style: FilledButton.styleFrom(
              backgroundColor: ColorPalette.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.map_outlined),
            label: const Text('위치 자세히 보기'),
          ),
        ],
      ),
    );
  }
}
