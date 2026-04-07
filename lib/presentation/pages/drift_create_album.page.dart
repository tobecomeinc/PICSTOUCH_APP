import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/asset/base_asset.model.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/extensions/translate_extensions.dart';
import 'package:picstouch_mobile/presentation/widgets/images/thumbnail.widget.dart';
import 'package:picstouch_mobile/providers/infrastructure/album.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/current_album.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/utils/connection_error.utils.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';

@RoutePage()
class DriftCreateAlbumPage extends ConsumerStatefulWidget {
  const DriftCreateAlbumPage({super.key});

  @override
  ConsumerState<DriftCreateAlbumPage> createState() => _DriftCreateAlbumPageState();
}

class _DriftCreateAlbumPageState extends ConsumerState<DriftCreateAlbumPage> {
  final TextEditingController albumTitleController = TextEditingController();
  final TextEditingController albumDescriptionController = TextEditingController();
  final FocusNode albumTitleTextFieldFocusNode = FocusNode();
  final FocusNode albumDescriptionTextFieldFocusNode = FocusNode();
  bool isAlbumTitleTextFieldFocus = false;
  Set<BaseAsset> selectedAssets = {};

  @override
  void initState() {
    super.initState();
    albumTitleController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    albumTitleController.dispose();
    albumDescriptionController.dispose();
    albumTitleTextFieldFocusNode.dispose();
    albumDescriptionTextFieldFocusNode.dispose();
    super.dispose();
  }

  bool get _canCreateAlbum => albumTitleController.text.isNotEmpty;

  String _getEffectiveTitle() {
    return albumTitleController.text.isNotEmpty
        ? albumTitleController.text
        : 'create_album_page_untitled'.t(context: context);
  }

  void onBackgroundTapped() {
    albumTitleTextFieldFocusNode.unfocus();
    albumDescriptionTextFieldFocusNode.unfocus();
    setState(() {
      isAlbumTitleTextFieldFocus = false;
    });

    if (albumTitleController.text.isEmpty) {
      final untitledText = 'create_album_page_untitled'.t();
      albumTitleController.text = untitledText;
    }
  }

  Future<void> onSelectPhotos() async {
    final assets = await context.pushRoute<Set<BaseAsset>>(
      DriftAssetSelectionTimelineRoute(lockedSelectionAssets: selectedAssets),
    );

    if (assets == null || assets.isEmpty) {
      return;
    }

    setState(() {
      selectedAssets = selectedAssets.union(assets);
    });
  }

  Future<void> createAlbum() async {
    onBackgroundTapped();

    final title = _getEffectiveTitle().trim();
    if (title.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('create_album_title_required'.t()), backgroundColor: context.colorScheme.error),
        );
      }
      return;
    }

    try {
      final album = await ref
          .watch(remoteAlbumProvider.notifier)
          .createAlbum(
            title: title,
            description: albumDescriptionController.text.trim(),
            assetIds: selectedAssets.map((asset) {
              final remoteAsset = asset as RemoteAsset;
              return remoteAsset.id;
            }).toList(),
          );

      if (album != null) {
        ref.read(currentRemoteAlbumProvider.notifier).setAlbum(album);
        context.replaceRoute(RemoteAlbumRoute(album: album));
      }
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      final message = resolvePicstouchManagerErrorMessage(error) ?? 'errors.failed_to_create_album'.t(context: context);
      ImmichToast.show(context: context, msg: message, toastType: ToastType.error);
    }
  }

  Widget _buildSelectedGrid() {
    if (selectedAssets.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE7EAF2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 14, offset: const Offset(0, 10))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('앨범 표지 미리보기', style: context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              '사진을 추가하면 이곳에서 미리 볼 수 있어요.',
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7EAF2)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 14, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('앨범 표지 미리보기', style: context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemCount: selectedAssets.length,
            itemBuilder: (context, index) {
              final asset = selectedAssets.elementAt(index);
              return GestureDetector(
                onTap: onBackgroundTapped,
                child: Thumbnail.fromAsset(asset: asset),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.white,
        leading: IconButton(onPressed: () => context.maybePop(), icon: const Icon(Icons.close_rounded)),
        title: const Text('create_album').t(),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFF2F2F2)),
        ),
        actions: [
          TextButton(
            onPressed: _canCreateAlbum ? createAlbum : null,
            child: Text(
              'create'.t(),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: _canCreateAlbum ? context.primaryColor : context.themeData.disabledColor,
              ),
            ),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: onBackgroundTapped,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('앨범 제목', style: context.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              _AlbumTitleTextField(
                focusNode: albumTitleTextFieldFocusNode,
                textController: albumTitleController,
                isFocus: isAlbumTitleTextFieldFocus,
                onFocusChanged: (focus) {
                  setState(() {
                    isAlbumTitleTextFieldFocus = focus;
                  });
                },
              ),
              const SizedBox(height: 16),
              Text('앨범 설명', style: context.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              _AlbumViewerEditableDescription(
                textController: albumDescriptionController,
                focusNode: albumDescriptionTextFieldFocusNode,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onSelectPhotos,
                icon: const Icon(Icons.photo_library_rounded),
                label: Text('사진 선택'),
                style: FilledButton.styleFrom(
                  backgroundColor: ColorPalette.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              _buildSelectedGrid(),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlbumTitleTextField extends StatefulWidget {
  const _AlbumTitleTextField({
    required this.focusNode,
    required this.textController,
    required this.isFocus,
    required this.onFocusChanged,
  });

  final FocusNode focusNode;
  final TextEditingController textController;
  final bool isFocus;
  final ValueChanged<bool> onFocusChanged;

  @override
  State<_AlbumTitleTextField> createState() => _AlbumTitleTextFieldState();
}

class _AlbumTitleTextFieldState extends State<_AlbumTitleTextField> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    widget.onFocusChanged(widget.focusNode.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      focusNode: widget.focusNode,
      style: TextStyle(fontSize: 15.0, color: context.colorScheme.onSurface, fontWeight: FontWeight.w700),
      controller: widget.textController,
      onTap: () {
        if (widget.textController.text == 'create_album_page_untitled'.t(context: context)) {
          widget.textController.clear();
        }
      },
      decoration: InputDecoration(
        suffixIcon: widget.textController.text.isNotEmpty && widget.isFocus
            ? IconButton(
                onPressed: () {
                  widget.textController.clear();
                },
                icon: Icon(Icons.cancel_rounded, color: ColorPalette.primary),
                splashRadius: 10.0,
              )
            : null,
        enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: ColorPalette.primary)),
        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: ColorPalette.primary, width: 1.4)),
        hintText: 'add_a_title'.t(),
        hintStyle: context.themeData.inputDecorationTheme.hintStyle?.copyWith(
          fontSize: 15.0,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
        focusColor: Colors.grey[300],
        fillColor: Colors.white,
        filled: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      ),
    );
  }
}

class _AlbumViewerEditableDescription extends StatefulWidget {
  const _AlbumViewerEditableDescription({required this.textController, required this.focusNode});

  final TextEditingController textController;
  final FocusNode focusNode;

  @override
  State<_AlbumViewerEditableDescription> createState() => _AlbumViewerEditableDescriptionState();
}

class _AlbumViewerEditableDescriptionState extends State<_AlbumViewerEditableDescription> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusModeChange);
    widget.textController.addListener(_onTextChange);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusModeChange);
    widget.textController.removeListener(_onTextChange);
    super.dispose();
  }

  void _onFocusModeChange() {
    setState(() {
      if (!widget.focusNode.hasFocus && widget.textController.text.isEmpty) {
        widget.textController.clear();
      }
    });
  }

  void _onTextChange() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: TextField(
        focusNode: widget.focusNode,
        style: context.textTheme.bodyLarge,
        maxLines: 3,
        minLines: 1,
        controller: widget.textController,
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 12.0),
          suffixIcon: widget.focusNode.hasFocus && widget.textController.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    widget.textController.clear();
                  },
                  icon: Icon(Icons.cancel_rounded, color: ColorPalette.primary),
                  splashRadius: 10.0,
                )
              : null,
          enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: ColorPalette.primary)),
          focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: ColorPalette.primary, width: 1.4)),
          hintStyle: context.themeData.inputDecorationTheme.hintStyle?.copyWith(
            fontSize: 16.0,
            color: context.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
          focusColor: Colors.grey[300],
          fillColor: Colors.white,
          filled: true,
          hintText: 'add_a_description'.t(),
        ),
      ),
    );
  }
}
