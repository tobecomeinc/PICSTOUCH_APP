import 'package:flutter/material.dart';
import 'package:picstouch_mobile/widgets/common/immich_logo.dart';

class ImmichTitleText extends StatelessWidget {
  final double fontSize;
  final Color? color;

  const ImmichTitleText({super.key, this.fontSize = 48, this.color});

  @override
  Widget build(BuildContext context) {
    return ImmichLogo(size: fontSize * 2.2);
  }
}
