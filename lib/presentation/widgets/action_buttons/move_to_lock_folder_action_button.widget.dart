import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/constants/enums.dart';
import 'package:picstouch_mobile/domain/utils/event_stream.dart';
import 'package:picstouch_mobile/extensions/translate_extensions.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/base_action_button.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/asset_viewer/asset_viewer.state.dart';
import 'package:picstouch_mobile/providers/infrastructure/action.provider.dart';
import 'package:picstouch_mobile/providers/timeline/multiselect.provider.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';

class MoveToLockFolderActionButton extends ConsumerWidget {
  final ActionSource source;

  const MoveToLockFolderActionButton({super.key, required this.source});

  void _onTap(BuildContext context, WidgetRef ref) async {
    if (!context.mounted) {
      return;
    }

    final result = await ref.read(actionProvider.notifier).moveToLockFolder(source);
    ref.read(multiSelectProvider.notifier).reset();

    if (source == ActionSource.viewer) {
      EventStream.shared.emit(const ViewerReloadAssetEvent());
    }

    final successMessage = 'move_to_lock_folder_action_prompt'.t(
      context: context,
      args: {'count': result.count.toString()},
    );

    if (context.mounted) {
      final errorMessage = result.error ?? 'scaffold_body_error_occurred'.t(context: context);
      ImmichToast.show(
        context: context,
        msg: result.success ? successMessage : errorMessage,
        gravity: ToastGravity.BOTTOM,
        toastType: result.success ? ToastType.success : ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BaseActionButton(
      maxWidth: 115.0,
      iconData: Icons.lock_outline_rounded,
      label: "move_to_locked_folder".t(context: context),
      onPressed: () => _onTap(context, ref),
    );
  }
}
