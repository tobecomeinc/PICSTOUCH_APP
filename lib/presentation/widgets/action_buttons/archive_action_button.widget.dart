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

class ArchiveActionButton extends ConsumerWidget {
  final ActionSource source;

  const ArchiveActionButton({super.key, required this.source});

  void _onTap(BuildContext context, WidgetRef ref) async {
    if (!context.mounted) {
      return;
    }

    final result = await ref.read(actionProvider.notifier).archive(source);
    ref.read(multiSelectProvider.notifier).reset();

    if (source == ActionSource.viewer) {
      EventStream.shared.emit(const ViewerReloadAssetEvent());
    }

    final successMessage = 'archive_action_prompt'.t(context: context, args: {'count': result.count.toString()});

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
      iconData: Icons.archive_outlined,
      label: "to_archive".t(context: context),
      onPressed: () => _onTap(context, ref),
    );
  }
}
