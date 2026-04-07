import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';

@RoutePage()
class SwInstallSuccessPage extends StatelessWidget {
  const SwInstallSuccessPage({super.key});

  void _goToLogin(BuildContext context) {
    context.router.replaceAll([const LoginRoute()]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            final width = constraints.maxWidth;
            final topGap = math.max(24.0, height * 0.04);
            final contentGap = math.max(18.0, height * 0.03);
            final bottomGap = math.max(12.0, height * 0.02);
            final buttonPadding = math.max(14.0, height * 0.018);
            final titleSize = width < 360 ? 22.0 : 24.0;
            final subtitleSize = width < 360 ? 16.0 : 17.0;
            final iconHeight = math.max(110.0, math.min(height * 0.26, 110.0));
            final logoWidth = math.min(110.0, width * 0.3);

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: topGap),
                  Center(child: Image.asset('assets/logo/main-logo.png', width: logoWidth)),
                  Expanded(
                    child: Center(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Center(
                            child: SvgPicture.asset('assets/icons/onboarding_success_icon.svg', height: iconHeight),
                          ),
                          SizedBox(height: contentGap),
                          Text(
                            '픽스터치 설치 성공',
                            style: getTextStyle(titleSize, FontWeight.w700, color: ColorPalette.textPrimary),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '회원가입 하고 행복한 픽스터치 하세요!',
                            style: getTextStyle(subtitleSize, FontWeight.w500, color: ColorPalette.textSecondary),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 30),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () => _goToLogin(context),
                              style: FilledButton.styleFrom(
                                padding: EdgeInsets.symmetric(vertical: buttonPadding),
                                backgroundColor: ColorPalette.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text(
                                '가입하고 픽스터치 시작하기',
                                style: getTextStyle(18, FontWeight.w700, color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(height: 100)
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
