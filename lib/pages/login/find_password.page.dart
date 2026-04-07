import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/providers/auth.provider.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';
import 'package:picstouch_mobile/widgets/forms/login/country_code_selector.dart';
import 'package:picstouch_mobile/widgets/forms/login/phone_number_formatter.dart';
import 'package:picstouch_mobile/widgets/forms/login/underline_input.dart';

class FindPasswordPage extends HookConsumerWidget {
  const FindPasswordPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final selectedCode = useState<CountryCode>(defaultCountryCode(locale));
    final emailController = useTextEditingController();
    final phoneController = useTextEditingController();
    final otpController = useTextEditingController();
    final newPasswordController = useTextEditingController();
    final confirmController = useTextEditingController();
    final otpCountdown = useState(0);
    final otpRequested = useState(false);
    final otpVerified = useState(false);
    final phoneLocked = useState(false);
    final verificationId = useState<String?>(null);
    final isSubmitting = useState(false);
    final timer = useRef<Timer?>(null);

    useListenable(emailController);
    useListenable(phoneController);
    useListenable(otpController);
    useListenable(newPasswordController);
    useListenable(confirmController);

    Future<void> requestOtp() async {
      if (emailController.text.trim().isEmpty) {
        ImmichToast.show(context: context, msg: '이메일을 입력하세요.', toastType: ToastType.error);
        return;
      }
      if (phoneController.text.trim().isEmpty) {
        ImmichToast.show(context: context, msg: '휴대폰 번호를 입력하세요.', toastType: ToastType.error);
        return;
      }
      final localDigits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final dialCode = selectedCode.value.dialCode;
      final normalizedLocal = dialCode == '+82' && localDigits.startsWith('0') ? localDigits.substring(1) : localDigits;
      final phoneNumber = '$dialCode$normalizedLocal';
      try {
        final result = await ref.read(authProvider.notifier).requestPasswordResetCode(
              email: emailController.text.trim(),
              phoneNumber: phoneNumber,
            );
        verificationId.value = result['verificationId']?.toString();
        otpRequested.value = true;
        otpVerified.value = false;
        phoneLocked.value = true;
        otpController.text = '';
        newPasswordController.text = '';
        confirmController.text = '';
        otpCountdown.value = 180;
        timer.value?.cancel();
        timer.value = Timer.periodic(const Duration(seconds: 1), (t) {
          if (otpCountdown.value <= 1) {
            t.cancel();
            otpCountdown.value = 0;
            phoneLocked.value = false;
          } else {
            otpCountdown.value -= 1;
          }
        });
      } catch (error) {
        ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
        phoneLocked.value = false;
      }
    }

    Future<void> verifyOtp() async {
      if (verificationId.value == null) {
        ImmichToast.show(context: context, msg: '인증 요청 후 시도해주세요.', toastType: ToastType.error);
        return;
      }
      try {
        await ref.read(authProvider.notifier).verifyPhoneCode(
              verificationId: verificationId.value!,
              code: otpController.text.trim(),
            );
        otpVerified.value = true;
        timer.value?.cancel();
        otpCountdown.value = 0;
        phoneLocked.value = true;
      } catch (error) {
        ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
        otpVerified.value = false;
        phoneLocked.value = false;
      }
    }

    Future<void> submit() async {
      if (isSubmitting.value) return;
      if (!otpVerified.value) {
        ImmichToast.show(context: context, msg: '휴대폰 인증을 완료해주세요.', toastType: ToastType.error);
        return;
      }
      if (newPasswordController.text != confirmController.text) {
        ImmichToast.show(context: context, msg: '비밀번호가 일치하지 않습니다.', toastType: ToastType.error);
        return;
      }
      if (verificationId.value == null) {
        ImmichToast.show(context: context, msg: '인증 요청 후 시도해주세요.', toastType: ToastType.error);
        return;
      }
      isSubmitting.value = true;
      try {
        final localDigits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
        final dialCode = selectedCode.value.dialCode;
        final normalizedLocal = dialCode == '+82' && localDigits.startsWith('0') ? localDigits.substring(1) : localDigits;
        final phoneNumber = '$dialCode$normalizedLocal';

        await ref.read(authProvider.notifier).completePasswordReset(
              email: emailController.text.trim(),
              phoneNumber: phoneNumber,
              verificationId: verificationId.value!,
              newPassword: newPasswordController.text,
            );
        if (context.mounted) {
          ImmichToast.show(context: context, msg: '비밀번호가 변경되었습니다.', toastType: ToastType.success);
          Navigator.of(context).pop();
        }
      } finally {
        isSubmitting.value = false;
      }
    }

    useEffect(() {
      return () => timer.value?.cancel();
    }, const []);

    final phoneFilled = phoneController.text.trim().isNotEmpty;
    final emailFilled = emailController.text.trim().isNotEmpty;
    final otpFilled = otpController.text.trim().isNotEmpty;
    final passwordFilled = newPasswordController.text.isNotEmpty;
    final confirmFilled = confirmController.text.isNotEmpty;
    final passwordsMatch = newPasswordController.text == confirmController.text;
    final canRequestOtp = phoneFilled && emailFilled && !otpVerified.value && otpCountdown.value == 0;
    final canVerifyOtp = otpRequested.value && otpFilled && !otpVerified.value;
    final canSubmit = otpVerified.value && emailFilled && passwordFilled && confirmFilled && passwordsMatch;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: const Text('비밀번호 찾기', style: TextStyle(color: Colors.black87)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('가입 정보 확인 후 새 비밀번호를 설정하세요.', style: TextStyle(color: Colors.black54)),
              const SizedBox(height: 16),
              UnderlineInput(
                label: '이메일',
                controller: emailController,
                hintText: '가입하신 이메일을 입력해주세요',
              ),
              const SizedBox(height: 16),
              UnderlineInput(
                label: '휴대폰 번호',
                controller: phoneController,
                hintText: '010-0000-0000',
                keyboardType: TextInputType.phone,
                readOnly: phoneLocked.value,
                inputFormatters: const [PhoneNumberFormatter()],
                prefix: SizedBox(
                  width: 88,
                  child: CountryCodeSelector(
                    selected: selectedCode.value,
                    onChanged: (c) => selectedCode.value = c,
                    fontSize: 13,
                    dropdownIconSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: ColorPalette.primary,
                    disabledBackgroundColor: ColorPalette.surfaceMuted,
                    disabledForegroundColor: ColorPalette.textMuted,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: canRequestOtp ? requestOtp : null,
                  child: Text(
                    otpCountdown.value > 0
                        ? '${(otpCountdown.value ~/ 60).toString()}:${(otpCountdown.value % 60).toString().padLeft(2, '0')}'
                        : '인증요청',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                child: otpRequested.value
                    ? Column(
                        children: [
                          const SizedBox(height: 12),
                          UnderlineInput(
                            label: '인증번호',
                            controller: otpController,
                            hintText: '핀코드 6자리',
                            keyboardType: TextInputType.number,
                            readOnly: otpVerified.value,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 48,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: ColorPalette.primary,
                                disabledBackgroundColor: ColorPalette.surfaceMuted,
                                disabledForegroundColor: ColorPalette.textMuted,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: canVerifyOtp ? verifyOtp : null,
                              child: const Text('인증 확인', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ),
                          ),
                          if (otpVerified.value)
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Text('인증이 완료되었습니다.', style: TextStyle(color: Colors.green, fontSize: 12)),
                              ),
                            ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                child: otpVerified.value
                    ? Column(
                        children: [
                          const SizedBox(height: 14),
                          UnderlineInput(
                            label: '새 비밀번호',
                            controller: newPasswordController,
                            hintText: '새 비밀번호를 입력해주세요',
                            obscureText: true,
                          ),
                          const SizedBox(height: 14),
                          UnderlineInput(
                            label: '비밀번호 확인',
                            controller: confirmController,
                            hintText: '다시 한 번 입력해주세요',
                            obscureText: true,
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: ColorPalette.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: (isSubmitting.value || !canSubmit) ? null : submit,
                              child: Text(isSubmitting.value ? '처리 중...' : '비밀번호 재설정'),
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
