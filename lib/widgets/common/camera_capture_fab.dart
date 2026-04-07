import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:picstouch_mobile/constants/colors.dart';
import 'package:picstouch_mobile/models/upload/share_intent_attachment.model.dart';
import 'package:picstouch_mobile/providers/asset_viewer/share_intent_upload.provider.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';

class CameraCaptureFab extends HookConsumerWidget {
  const CameraCaptureFab({super.key, this.size = 60});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isProcessing = useState(false);

    Future<void> captureAndUpload() async {
      if (isProcessing.value) return;
      isProcessing.value = true;
      try {
        final picker = ImagePicker();
        final XFile? photo = await picker.pickImage(
          source: ImageSource.camera,
          preferredCameraDevice: CameraDevice.rear,
          imageQuality: 95,
        );
        if (photo == null) {
          return;
        }
        await ref
            .read(shareIntentUploadProvider.notifier)
            .upload(File(photo.path), type: ShareIntentAttachmentType.image);
        if (context.mounted) {
          ImmichToast.show(context: context, msg: '촬영한 사진을 업로드합니다', toastType: ToastType.success);
        }
      } catch (_) {
        if (context.mounted) {
          ImmichToast.show(context: context, msg: '카메라를 사용할 수 없습니다', toastType: ToastType.error);
        }
      } finally {
        isProcessing.value = false;
      }
    }

    return GestureDetector(
      onTap: captureAndUpload,
      child: AnimatedScale(
        scale: isProcessing.value ? 0.92 : 1,
        duration: const Duration(milliseconds: 200),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [picstouchPrimary, picstouchSecondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 20,
                spreadRadius: 1,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              isProcessing.value ? Icons.timelapse : Icons.camera_alt_rounded,
              color: Colors.white,
              size: size * 0.38,
            ),
          ),
        ),
      ),
    );
  }
}
