import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/entities/asset.entity.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/models/albums/asset_selection_page_result.model.dart';
import 'package:picstouch_mobile/providers/album/album.provider.dart';
import 'package:picstouch_mobile/providers/album/album_title.provider.dart';
import 'package:picstouch_mobile/providers/album/album_viewer.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/widgets/album/album_title_text_field.dart';
import 'package:picstouch_mobile/widgets/album/album_viewer_editable_description.dart';
import 'package:picstouch_mobile/widgets/album/shared_album_thumbnail_image.dart';

@RoutePage()
// ignore: must_be_immutable
class CreateAlbumPage extends HookConsumerWidget {
  final List<Asset>? assets;

  const CreateAlbumPage({super.key, this.assets});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albumTitleController = useTextEditingController.fromValue(TextEditingValue.empty);
    final albumTitleTextFieldFocusNode = useFocusNode();
    final albumDescriptionTextFieldFocusNode = useFocusNode();
    final isAlbumTitleTextFieldFocus = useState(false);
    final isAlbumTitleEmpty = useState(true);
    final selectedAssets = useState<Set<Asset>>(assets != null ? Set.from(assets!) : const {});

    void onBackgroundTapped() {
      albumTitleTextFieldFocusNode.unfocus();
      albumDescriptionTextFieldFocusNode.unfocus();
      isAlbumTitleTextFieldFocus.value = false;

      if (albumTitleController.text.isEmpty) {
        albumTitleController.text = 'create_album_page_untitled'.tr();
        isAlbumTitleEmpty.value = false;
        ref.watch(albumTitleProvider.notifier).setAlbumTitle('create_album_page_untitled'.tr());
      }
    }

    onSelectPhotosButtonPressed() async {
      AssetSelectionPageResult? selectedAsset = await context.pushRoute<AssetSelectionPageResult?>(
        AlbumAssetSelectionRoute(existingAssets: selectedAssets.value, canDeselect: true),
      );
      if (selectedAsset == null) {
        selectedAssets.value = const {};
      } else {
        selectedAssets.value = selectedAsset.selectedAssets;
      }
    }

    buildTitleInputField() {
      return Padding(
        padding: const EdgeInsets.only(right: 10, left: 10),
        child: AlbumTitleTextField(
          isAlbumTitleEmpty: isAlbumTitleEmpty,
          albumTitleTextFieldFocusNode: albumTitleTextFieldFocusNode,
          albumTitleController: albumTitleController,
          isAlbumTitleTextFieldFocus: isAlbumTitleTextFieldFocus,
        ),
      );
    }

    buildDescriptionInputField() {
      return Padding(
        padding: const EdgeInsets.only(right: 10, left: 10),
        child: AlbumViewerEditableDescription(
          albumDescription: '',
          descriptionFocusNode: albumDescriptionTextFieldFocusNode,
        ),
      );
    }

    Future<void> createAlbum() async {
      onBackgroundTapped();
      var newAlbum = await ref
          .watch(albumProvider.notifier)
          .createAlbum(ref.read(albumTitleProvider), selectedAssets.value);

      if (newAlbum != null) {
        ref.read(albumProvider.notifier).refreshRemoteAlbums();
        selectedAssets.value = {};
        ref.read(albumTitleProvider.notifier).clearAlbumTitle();
        ref.read(albumViewerProvider.notifier).disableEditAlbum();
        context.replaceRoute(AlbumViewerRoute(albumId: newAlbum.id));
      }
    }

    Widget buildHeroCard() {
      final assetCount = selectedAssets.value.length;
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              context.primaryColor,
              context.primaryColor.withOpacity(0.85),
              context.colorScheme.secondary.withOpacity(0.85),
            ],
          ),
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(color: context.primaryColor.withOpacity(0.35), blurRadius: 32, offset: const Offset(0, 24)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('create_album'.tr(), style: context.textTheme.headlineSmall?.copyWith(color: Colors.white)),
            const SizedBox(height: 6),
            Text(
              assetCount == 0 ? '앨범에 담을 사진을 선택해 주세요.' : '선택된 사진 $assetCount장',
              style: context.textTheme.bodyLarge?.copyWith(color: Colors.white.withOpacity(0.9)),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: context.primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
              ),
              onPressed: onSelectPhotosButtonPressed,
              icon: const Icon(Icons.photo_library_rounded),
              label: Text('create_shared_album_page_share_select_photos'.tr()),
            ),
          ],
        ),
      );
    }

    Widget buildInfoCard() {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 32, offset: const Offset(0, 20))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('앨범 정보', style: context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            buildTitleInputField(),
            const SizedBox(height: 12),
            buildDescriptionInputField(),
          ],
        ),
      );
    }

    Widget buildSelectedGrid() {
      if (selectedAssets.value.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: context.colorScheme.outlineVariant.withOpacity(0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('앨범 표지 미리보기', style: context.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                '사진을 추가하면 이곳에 자동으로 표시됩니다.',
                style: context.textTheme.bodySmall?.copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        );
      }

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 28, offset: const Offset(0, 18))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('선택된 사진', style: context.textTheme.titleMedium),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: selectedAssets.value.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
              ),
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: onBackgroundTapped,
                  child: SharedAlbumThumbnailImage(asset: selectedAssets.value.elementAt(index)),
                );
              },
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () {
            selectedAssets.value = {};
            context.maybePop();
          },
          icon: const Icon(Icons.close_rounded),
        ),
        title: const Text('create_album').tr(),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFF2F2F2)),
        ),
        actions: [
          TextButton(
            onPressed: albumTitleController.text.isNotEmpty ? createAlbum : null,
            child: Text(
              'create'.tr(),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: albumTitleController.text.isNotEmpty ? context.primaryColor : context.themeData.disabledColor,
              ),
            ),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: onBackgroundTapped,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              buildHeroCard(),
              const SizedBox(height: 24),
              buildInfoCard(),
              const SizedBox(height: 24),
              buildSelectedGrid(),
            ],
          ),
        ),
      ),
    );
  }
}
