import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/constants/enums.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/delete_trash_action_button.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/action_buttons/restore_trash_action_button.widget.dart';

class TrashBottomBar extends ConsumerWidget {
  const TrashBottomBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          height: 64,
          child: Container(
            color: context.themeData.canvasColor,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                DeleteTrashActionButton(source: ActionSource.timeline),
                RestoreTrashActionButton(source: ActionSource.timeline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
