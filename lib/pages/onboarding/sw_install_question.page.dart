import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/pages/onboarding/widgets/sw_install_stepper.dart';
import 'package:picstouch_mobile/pages/onboarding/sw_install_direct_code.page.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';

@RoutePage()
class SwInstallQuestionPage extends StatelessWidget {
  const SwInstallQuestionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            final width = constraints.maxWidth;
            final topGap = 24.0;
            final between = 80.0;
            final bottomGap = 12.0;
            final titleSize = width < 380 ? 18.0 : 20.0;

            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: topGap),
                  const SwInstallStepper(currentStep: 0),
                  SizedBox(height: between),
                  Image.asset(
                    'assets/logo/onboarding_half_logo.png',
                    height: 160,
                  ),
                  SizedBox(height: math.max(50.0, height * 0.02)),
                  Text(
                    'PC에 픽스터치 프로그램을 설치 하셨나요?'.tr(),
                    style: getTextStyle(titleSize, FontWeight.w700, color: ColorPalette.textPrimary),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.router.replace(const SwInstallEmailRoute()),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: ColorPalette.border),
                            foregroundColor: ColorPalette.textSecondary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: Text('아니요'.tr(), style: getTextStyle(18, FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.of(
                            context,
                          ).push(MaterialPageRoute(builder: (_) => const SwInstallDirectCodePage())),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            backgroundColor: ColorPalette.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: Text('네'.tr(), style: getTextStyle(18, FontWeight.w600, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: bottomGap + MediaQuery.of(context).viewPadding.bottom),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
