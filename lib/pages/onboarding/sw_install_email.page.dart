import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/pages/onboarding/widgets/sw_install_stepper.dart';
import 'package:picstouch_mobile/repositories/central_auth.repository.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';

@RoutePage()
class SwInstallEmailPage extends HookConsumerWidget {
  const SwInstallEmailPage({super.key});

  bool _isValidEmail(String email) {
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return regex.hasMatch(email);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController();
    final isSending = useState(false);
    final isSent = useState(false);
    final textTheme = Theme.of(context).textTheme;

    Future<void> handleSend() async {
      final email = controller.text.trim();
      if (!_isValidEmail(email)) {
        ImmichToast.show(context: context, msg: '올바른 이메일을 입력해주세요.', toastType: ToastType.error);
        return;
      }
      if (isSending.value) return;
      isSending.value = true;
      try {
        await ref.read(centralAuthRepositoryProvider).sendSwInstallEmail(email: email);
        if (!context.mounted) return;
        ImmichToast.show(context: context, msg: '이메일을 전송했어요.', toastType: ToastType.success);
        isSent.value = true;
      } catch (error) {
        if (!context.mounted) return;
        final message = error.toString().replaceFirst('Exception: ', '').trim();
        ImmichToast.show(
          context: context,
          msg: message.isEmpty ? '이메일 전송에 실패했습니다.' : message,
          toastType: ToastType.error,
        );
      } finally {
        isSending.value = false;
      }
    }

    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: ColorPalette.textPrimary),
          onPressed: () {
            final router = context.router;
            if (router.canPop()) {
              router.maybePop();
            } else {
              router.replace(const SwInstallQuestionRoute());
            }
          },
        ),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
            final height = constraints.maxHeight;
            final width = constraints.maxWidth;
            final topGap = math.max(20.0, height * 0.03);
            final blockGap = math.max(40.0, height * 0.024);
            final formGap = math.max(12.0, height * 0.02);
            final titleSize = width < 380 ? 18.0 : 20.0;
            final iconHeight = math.max(100.0, math.min(height * 0.2, 130.0));

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SwInstallStepper(currentStep: 1),
                          SizedBox(height: blockGap),
                          Center(child: SvgPicture.asset('assets/icons/mail_icon.svg', height: iconHeight)),
                          SizedBox(height: math.max(18.0, height * 0.02)),
                          Text(
                            'PC용 픽스터치 SW를 전송받을\nE-mail을 입력해주세요',
                            style: getTextStyle(titleSize, FontWeight.w700, color: ColorPalette.textPrimary),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: blockGap),
                          TextField(
                            controller: controller,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              hintText: '이메일을 입력해주세요.',
                              filled: true,
                              fillColor: Colors.white,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: ColorPalette.border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: ColorPalette.primary, width: 1.2),
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                          ),
                          SizedBox(height: formGap),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: isSending.value ? null : handleSend,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                backgroundColor: isSent.value
                                    ? ColorPalette.surfaceMuted
                                    : ColorPalette.primary,
                                foregroundColor: isSent.value
                                    ? ColorPalette.textPrimary
                                    : ColorPalette.surface,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text(
                                isSending.value
                                    ? '전송 중...'
                                    : isSent.value
                                    ? '이메일 재전송'
                                    : '이메일 보내기',
                                style: getTextStyle(18, FontWeight.w700),
                              ),
                            ),
                          ),
                          if (isSent.value) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () => context.router.replace(const InstanceCodeRoute()),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  backgroundColor: ColorPalette.primary,
                                  foregroundColor: ColorPalette.surface,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: Text('다음', style: getTextStyle(18, FontWeight.w700)),
                              ),
                            ),
                          ],
                          SizedBox(height: formGap),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: ColorPalette.surfaceMuted,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: ColorPalette.border),
                            ),
                            child: Text(
                              '[이메일로 전송 받은 소프트웨어 설치 방법]\n1. PC에 프로그램 설치\n2. 핀코드 발급 대기\n3. 모바일 APP에 핀코드 입력',
                              style: getTextStyle(
                                textTheme.bodyLarge?.fontSize ?? 16,
                                FontWeight.w600,
                                height: 1.5,
                                color: ColorPalette.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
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
    ),
    );
  }
}
