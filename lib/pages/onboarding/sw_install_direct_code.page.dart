import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/pages/onboarding/widgets/qr_scan_page.dart';
import 'package:picstouch_mobile/pages/onboarding/widgets/sw_install_stepper.dart';
import 'package:picstouch_mobile/providers/auth.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';

@RoutePage()
class SwInstallDirectCodePage extends HookConsumerWidget {
  const SwInstallDirectCodePage({super.key, this.hideStepper = false});

  final bool hideStepper;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialCode = Store.tryGet(StoreKey.centralInstanceCode) ?? '';
    final controller = useTextEditingController(text: initialCode);
    final isSubmitting = useState(false);
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    Future<void> handleSubmit() async {
      if (isSubmitting.value) return;
      final code = controller.text.trim();
      if (!RegExp(r'^\d{10}$').hasMatch(code)) {
        ImmichToast.show(context: context, msg: '10자리 숫자 코드를 입력하세요.', toastType: ToastType.error);
        return;
      }
      isSubmitting.value = true;
      try {
        await ref.read(authProvider.notifier).verifyInstanceCodeExists(code);
        await Store.put(StoreKey.centralInstanceVerified, false);
        await Store.put(StoreKey.centralInstanceCode, code);
        await Store.put(StoreKey.centralInstanceVerified, true);
        await Store.delete(StoreKey.centralInstanceId);
        if (!context.mounted) return;
        context.router.replace(const SwInstallSuccessRoute());
      } catch (error) {
        ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
      } finally {
        isSubmitting.value = false;
      }
    }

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
              final blockGap = math.max(30.0, height * 0.026);
              final cardGap = math.max(12.0, height * 0.02);
              final titleSize = width < 380 ? 18.0 : 20.0;
              final iconHeight = math.max(110.0, math.min(height * 0.2, 110.0));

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
                            if (!hideStepper) ...[const SwInstallStepper(currentStep: 1), SizedBox(height: blockGap)],
                            Center(child: SvgPicture.asset('assets/icons/guard_icon.svg', height: iconHeight)),
                            SizedBox(height: math.max(18.0, height * 0.02)),
                            Text(
                              'PC SW설치 시 제공받은 인증 QR 촬영 또는\n핀코드를 입력해주세요',
                              style: getTextStyle(titleSize, FontWeight.w700, color: ColorPalette.textPrimary),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: blockGap),
                            GestureDetector(
                              onTap: () async {
                                final scanned = await Navigator.of(
                                  context,
                                ).push<String>(MaterialPageRoute(builder: (_) => const QrScanPage()));
                                if (scanned != null && scanned.isNotEmpty) {
                                  controller.text = scanned;
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                                decoration: BoxDecoration(
                                  color: ColorPalette.surfaceMuted,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.asset('assets/icons/color_camera_icon.png', width: 48),
                                    Text(
                                      'QR 촬영',
                                      style: getTextStyle(16, FontWeight.w600, color: ColorPalette.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: cardGap),
                            Text(
                              'OR',
                              style: getTextStyle(14, FontWeight.w600, color: ColorPalette.textSecondary),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: cardGap),
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                              decoration: BoxDecoration(
                                color: ColorPalette.surfaceMuted,
                                border: Border.all(color: ColorPalette.border),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    '핀코드 입력',
                                    style: getTextStyle(16, FontWeight.w600, color: ColorPalette.textMuted),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: controller,
                                    maxLength: 10,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    decoration: InputDecoration(
                                      hintText: '핀코드를 입력해주세요.',
                                      filled: true,
                                      fillColor: Colors.white,
                                      counterText: '',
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
                                ],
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
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottomInset),
        child: FilledButton(
          onPressed: isSubmitting.value ? null : handleSubmit,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            backgroundColor: ColorPalette.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(isSubmitting.value ? '확인 중...' : '다음', style: getTextStyle(18, FontWeight.w700)),
        ),
      ),
    );
  }
}
