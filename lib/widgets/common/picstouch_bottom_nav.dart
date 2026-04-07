import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/theme/picstouch_palette.dart';
import 'package:picstouch_mobile/widgets/common/camera_capture_fab.dart';

class PicstouchBottomNav extends StatelessWidget {
  const PicstouchBottomNav({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.showCameraButton = true,
    this.cameraDiameter = 60,
  });

  final List<NavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool showCameraButton;
  final double cameraDiameter;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final showCamera = showCameraButton;
    final double gapWidth = showCamera ? (cameraDiameter + 40) : 0.0;
    final mid = (destinations.length / 2).ceil();
    const navHeight = 108.0;
    final cameraLift = showCamera ? cameraDiameter * 0.12 : 0.0;
    final totalHeight = navHeight + (showCamera ? (cameraDiameter / 2) + cameraLift : 0);

    final navButtons = <Widget>[];
    for (var i = 0; i < destinations.length; i++) {
      navButtons.add(
        Expanded(
          child: _NavButton(
            destination: destinations[i],
            index: i,
            selectedIndex: selectedIndex,
            onTap: onDestinationSelected,
          ),
        ),
      );
      if (showCamera && i == mid - 1) {
        navButtons.add(SizedBox(width: gapWidth));
      }
    }

    final notchRadius = cameraDiameter / 2 + 22;
    final notchDepth = showCamera ? 32.0 : 0.0;
    final shadowColor = Colors.black.withOpacity(showCamera ? 0.08 : 0.0);
    final borderColor =
        showCamera ? Theme.of(context).colorScheme.outlineVariant.withOpacity(0.24) : Colors.transparent;
    final backgroundColor = Theme.of(context).colorScheme.surface;
    final overlayColor = Colors.transparent;

    return Container(
      height: totalHeight,
      color: Colors.white.withOpacity(0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SizedBox(
              height: navHeight,
              child: CustomPaint(
                painter: _NavBackgroundPainter(
                  color: backgroundColor,
                  shadow: shadowColor,
                  borderColor: borderColor,
                  notchRadius: notchRadius,
                  notchDepth: notchDepth,
                ),
                child: ClipPath(
                  clipper: _NavClipper(notchRadius: notchRadius, notchDepth: notchDepth),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                colorScheme.shadow.withOpacity(showCamera ? 0.08 : 0.05),
                                colorScheme.shadow.withOpacity(0),
                              ],
                              stops: const [0.0, 0.6],
                            ),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                        child: Row(children: navButtons),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (showCamera)
            Positioned(
              bottom: navHeight + cameraLift - (cameraDiameter / 2),
              child: CameraCaptureFab(size: cameraDiameter * 1.2),
            ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.destination, required this.index, required this.selectedIndex, required this.onTap});

  final NavigationDestination destination;
  final int index;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final selected = index == selectedIndex;
    final enabled = destination.enabled ?? true;
    final colorScheme = Theme.of(context).colorScheme;
    final icon = selected ? (destination.selectedIcon ?? destination.icon) : destination.icon;
    final iconColor = selected ? PicstouchPalette.primary : colorScheme.onSurface.withOpacity(enabled ? 0.7 : 0.3);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: enabled ? () => onTap(index) : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconTheme(
            data: IconThemeData(color: iconColor, size: selected ? 26 : 24),
            child: icon,
          ),
          const SizedBox(height: 4),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: selected ? 1 : 0.0,
            child: Text(
              destination.label,
              style: context.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700, color: PicstouchPalette.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavBackgroundPainter extends CustomPainter {
  _NavBackgroundPainter({
    required this.color,
    required this.shadow,
    required this.borderColor,
    required this.notchRadius,
    required this.notchDepth,
  });

  final Color color;
  final Color shadow;
  final Color borderColor;
  final double notchRadius;
  final double notchDepth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final clipPath = _buildPath(size);

    if (shadow.opacity > 0) {
      canvas.drawShadow(clipPath, shadow, 12, false);
    }

    canvas.drawPath(clipPath, paint);

    if (borderColor.opacity > 0) {
      final borderPaint = Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      canvas.drawPath(clipPath, borderPaint);
    }
  }

  Path _buildPath(Size size) {
    final path = Path();
    final radius = 30.0;
    final mid = size.width / 2;
    final notchWidth = notchRadius * 2;
    final notchStart = mid - notchWidth / 2;
    final notchEnd = mid + notchWidth / 2;

    path.moveTo(0, radius);
    path.quadraticBezierTo(0, 0, radius, 0);
    path.lineTo(notchStart - 16, 0);

    if (notchDepth > 0) {
      path.cubicTo(notchStart + 6, 0, notchStart + 6, notchDepth, mid, notchDepth);
      path.cubicTo(notchEnd - 6, notchDepth, notchEnd - 6, 0, notchEnd + 16, 0);
    }

    path.lineTo(size.width - radius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, radius);
    path.lineTo(size.width, size.height - radius);
    path.quadraticBezierTo(size.width, size.height, size.width - radius, size.height);
    path.lineTo(radius, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height - radius);
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _NavBackgroundPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.shadow != shadow ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.notchDepth != notchDepth ||
        oldDelegate.notchRadius != notchRadius;
  }
}

class _NavClipper extends CustomClipper<Path> {
  _NavClipper({required this.notchRadius, required this.notchDepth});

  final double notchRadius;
  final double notchDepth;

  @override
  Path getClip(Size size) {
    final painter = _NavBackgroundPainter(
      color: Colors.white,
      shadow: Colors.transparent,
      borderColor: Colors.transparent,
      notchRadius: notchRadius,
      notchDepth: notchDepth,
    );
    return painter._buildPath(size);
  }

  @override
  bool shouldReclip(covariant _NavClipper oldClipper) {
    return oldClipper.notchRadius != notchRadius || oldClipper.notchDepth != notchDepth;
  }
}
