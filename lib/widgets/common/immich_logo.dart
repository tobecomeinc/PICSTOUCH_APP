import 'package:flutter/material.dart';

class ImmichLogo extends StatelessWidget {
  final double size;
  final dynamic heroTag;

  const ImmichLogo({super.key, this.size = 100, this.heroTag});

  @override
  Widget build(BuildContext context) {
    final logo = Image.asset('assets/logo/main-logo.png', width: size, height: size, fit: BoxFit.contain);

    final hasAncestorHero = context.findAncestorWidgetOfExactType<Hero>() != null;
    if (heroTag != null && !hasAncestorHero) {
      return Hero(tag: heroTag!, child: logo);
    }

    return logo;
  }
}
