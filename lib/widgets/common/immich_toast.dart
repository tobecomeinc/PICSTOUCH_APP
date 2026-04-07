import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';

enum ToastType { info, success, error }

class ImmichToast {
  static show({
    required BuildContext context,
    required String msg,
    ToastType toastType = ToastType.info,
    ToastGravity gravity = ToastGravity.BOTTOM,
    int durationInSecond = 3,
  }) {
    final fToast = FToast();
    fToast.init(context);

    Color getBgColor(ToastType type, BuildContext context) => switch (type) {
      ToastType.info => context.primaryColor,
      ToastType.success => const Color(0xFF2E8B57),
      ToastType.error => const Color(0xFFDA2D4F),
    };

    Icon getIcon(ToastType type) => switch (type) {
      ToastType.info => const Icon(Icons.info_outline_rounded, color: Colors.white),
      ToastType.success => const Icon(Icons.check_circle_rounded, color: Colors.white),
      ToastType.error => const Icon(Icons.error_outline_rounded, color: Colors.white),
    };

    final background = getBgColor(toastType, context);

    fToast.showToast(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18.0),
          gradient: LinearGradient(
            colors: [background.withOpacity(0.95), background.withOpacity(0.85)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [BoxShadow(color: background.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 10))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            getIcon(toastType),
            const SizedBox(width: 10.0),
            Flexible(
              child: Text(
                msg,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14, height: 1.3),
              ),
            ),
          ],
        ),
      ),
      positionedToastBuilder: (context, child, gravity) {
        return Positioned(
          top: gravity == ToastGravity.TOP ? 110 : null,
          bottom: gravity == ToastGravity.BOTTOM ? 110 : null,
          left: 16,
          right: 16,
          child: child,
        );
      },
      gravity: gravity,
      toastDuration: Duration(seconds: durationInSecond),
    );
  }
}
