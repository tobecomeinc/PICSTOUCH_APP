import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/constants/enums.dart';
import 'package:picstouch_mobile/extensions/translate_extensions.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/base_action_button.widget.dart';
import 'package:picstouch_mobile/providers/infrastructure/action.provider.dart';

class ShareLinkActionButton extends ConsumerWidget {
  final ActionSource source;

  const ShareLinkActionButton({super.key, required this.source});

  _onTap(BuildContext context, WidgetRef ref) async {
    if (!context.mounted) {
      return;
    }

    await ref.read(actionProvider.notifier).shareLink(source, context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const SizedBox.shrink();
  }
}
