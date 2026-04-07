import 'package:flutter/material.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';

class SwInstallStepper extends StatelessWidget {
  const SwInstallStepper({super.key, required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    const labels = ['step1', 'step2', 'step3'];

    return SizedBox(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 200,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: List.generate(labels.length * 2 - 1, (i) {
                if (i.isOdd) {
                  final index = (i - 1) ~/ 2;
                  final done = currentStep > index;
                  return Expanded(
                    child: Container(
                      width: 32,
                      height: 2,
                      color: done ? ColorPalette.primary : ColorPalette.border,
                    ),
                  );
                }

                final index = i ~/ 2;
                final state = index < currentStep
                    ? _StepState.completed
                    : index == currentStep
                    ? _StepState.current
                    : _StepState.upcoming;
                return _StepCircle(state: state, index: index);
              }),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 220,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(labels.length, (index) {
                final state = index < currentStep
                    ? _StepState.completed
                    : index == currentStep
                    ? _StepState.current
                    : _StepState.upcoming;
                final color = state == _StepState.upcoming ? ColorPalette.neutral : ColorPalette.primary;
                return SizedBox(
                  width: 45,
                  child: Text(
                    labels[index],
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

enum _StepState { completed, current, upcoming }

class _StepCircle extends StatelessWidget {
  const _StepCircle({required this.state, required this.index});

  final _StepState state;
  final int index;

  @override
  Widget build(BuildContext context) {
    const size = 27.0;
    switch (state) {
      case _StepState.completed:
        return Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(color: ColorPalette.primary, shape: BoxShape.circle),
          child: const Icon(Icons.check, size: 14, color: Colors.white),
        );
      case _StepState.current:
        return Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(color: ColorPalette.primary, shape: BoxShape.circle),
          child: Center(
            child: Container(
              width: 11,
              height: 11,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            ),
          ),
        );
      case _StepState.upcoming:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE3E3E3), width: 2),
          ),
          child: Center(
            child: Container(
              width: 11,
              height: 11,
              decoration: const BoxDecoration(color: Color(0xFFE3E3E3), shape: BoxShape.circle),
            ),
          ),
        );
    }
  }
}
