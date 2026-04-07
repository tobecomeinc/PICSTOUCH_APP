import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';

@RoutePage(name: 'SetupOnboardingRoute')
class SetupOnboardingPage1 extends StatelessWidget {
  const SetupOnboardingPage1({super.key});

  @override
  Widget build(BuildContext context) {
    return _OnboardingScaffold(
      currentStep: 0,
      imageAsset: 'assets/illust/onboarding_illust_1.png',
      titleSegments: const [
        _TitleSegment(text: '내 스마트폰 '),
        _TitleSegment(text: 'Auto Back-Up', highlight: true),
      ],
      descriptionLines: const ['Home PC에 자동백업', '메신저, Down File도 백업'],
      primaryLabel: '다음',
      onPrimary: () => context.router.push(const SetupOnboardingRoute2()),
    );
  }
}

@RoutePage()
class SetupOnboardingPage2 extends StatelessWidget {
  const SetupOnboardingPage2({super.key});

  @override
  Widget build(BuildContext context) {
    return _OnboardingScaffold(
      currentStep: 1,
      imageAsset: 'assets/illust/onboarding_illust_2.png',
      titleSegments: const [
        _TitleSegment(text: '백업! '),
        _TitleSegment(text: 'SAFE', highlight: true),
        _TitleSegment(text: ' 설치? '),
        _TitleSegment(text: 'EASY', highlight: true),
      ],
      descriptionLines: const ['내 사진, 내 집에 안전보관', 'APP Down > PC SW > 인증 OK!'],
      primaryLabel: '다음',
      onPrimary: () => context.router.push(const SetupOnboardingRoute3()),
    );
  }
}

@RoutePage()
class SetupOnboardingPage3 extends StatelessWidget {
  const SetupOnboardingPage3({super.key});

  @override
  Widget build(BuildContext context) {
    return _OnboardingScaffold(
      currentStep: 2,
      imageAsset: 'assets/illust/onboarding_illust_3.png',
      titleSegments: const [
        _TitleSegment(text: '평생', highlight: true),
        _TitleSegment(text: ' 무료'),
      ],
      descriptionLines: const ['픽스터치, 기본 사용료 "0"', 'PC와 Wifi만 있으면 OK!'],
      primaryLabel: '다음',
      onPrimary: () => context.router.push(const SetupOnboardingRoute4()),
    );
  }
}

@RoutePage()
class SetupOnboardingPage4 extends StatelessWidget {
  const SetupOnboardingPage4({super.key});

  @override
  Widget build(BuildContext context) {
    return _OnboardingScaffold(
      currentStep: 3,
      imageAsset: 'assets/illust/onboarding_illust_4.png',
      titleSegments: const [
        _TitleSegment(text: '편리한', highlight: true),
        _TitleSegment(text: ' PICSTOUCH'),
      ],
      descriptionLines: const ['내가 원하는 사진만 골라보는 공유 기능', 'TV로 볼 수 있는 백업 사진(2026)'],
      primaryLabel: '다음',
      onPrimary: () async {
        await Store.put(StoreKey.onboardingCompleted, true);
        if (!context.mounted) return;
        context.router.replace(const SwInstallQuestionRoute());
      },
    );
  }
}

class _OnboardingScaffold extends StatelessWidget {
  const _OnboardingScaffold({
    required this.currentStep,
    required this.imageAsset,
    required this.titleSegments,
    required this.descriptionLines,
    required this.primaryLabel,
    required this.onPrimary,
  });

  final int currentStep;
  final String imageAsset;
  final List<_TitleSegment> titleSegments;
  final List<String> descriptionLines;
  final String primaryLabel;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewPadding.bottom;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            final width = constraints.maxWidth;
            final imageHeight = math.max(200.0, math.min(height * 0.35, 320.0));
            final topSpacing = math.max(24.0, height * 0.05);
            final sectionSpacing = math.max(14.0, height * 0.022);
            final dotSpacing = math.max(18.0, height * 0.028);
            final descriptionSize = width < 360 ? 16.0 : 17.0;
            final titleHighlightSize = width < 360 ? 23.0 : 25.0;
            final titleRegularSize = width < 360 ? 19.0 : 20.0;
            final logoWidth = math.min(200.0, width * 0.3);

            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: topSpacing),
                  Center(child: Image.asset('assets/logo/main-logo.png', width: 160)),
                  SizedBox(height: sectionSpacing),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: imageHeight),
                    child: Image.asset(imageAsset, fit: BoxFit.contain),
                  ),
                  SizedBox(height: sectionSpacing),
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _TitleRich(
                            segments: titleSegments,
                            highlightSize: titleHighlightSize,
                            regularSize: titleRegularSize,
                          ),
                          const SizedBox(height: 8),
                          Column(
                            children: descriptionLines
                                .map(
                                  (line) => Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2),
                                    child: Text(
                                      line,
                                      style: getTextStyle(
                                        descriptionSize,
                                        FontWeight.w500,
                                        color: ColorPalette.textSecondary,
                                        height: 1.4,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          SizedBox(height: dotSpacing),
                          _DotIndicator(currentStep: currentStep, total: 4),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: math.max(12.0, height * 0.02) + bottomInset),
                ],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 16 + bottomInset),
        child: FilledButton(
          onPressed: onPrimary,
          style: FilledButton.styleFrom(
            backgroundColor: ColorPalette.primary,
            foregroundColor: ColorPalette.surface,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(primaryLabel, style: getTextStyle(18, FontWeight.w700)),
        ),
      ),
    );
  }
}

class _DotIndicator extends StatelessWidget {
  const _DotIndicator({required this.currentStep, required this.total});

  final int currentStep;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (index) {
        final isActive = index == currentStep;
        final color = isActive ? ColorPalette.primary : ColorPalette.border;
        const size = 8.0;
        return Container(
          width: size,
          height: size,
          margin: EdgeInsets.symmetric(horizontal: isActive ? 6 : 4),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: ColorPalette.primary.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }
}

class _TitleRich extends StatelessWidget {
  const _TitleRich({required this.segments, required this.highlightSize, required this.regularSize});

  final List<_TitleSegment> segments;
  final double highlightSize;
  final double regularSize;

  @override
  Widget build(BuildContext context) {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        children: segments
            .map(
              (segment) => TextSpan(
                text: segment.text,
                style: getTextStyle(
                  segment.highlight ? highlightSize : regularSize,
                  segment.highlight ? FontWeight.w800 : FontWeight.w700,
                  color: segment.highlight ? ColorPalette.primary : ColorPalette.textPrimary,
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _TitleSegment {
  const _TitleSegment({required this.text, this.highlight = false});

  final String text;
  final bool highlight;
}
