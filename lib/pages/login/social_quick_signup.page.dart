import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/providers/auth.provider.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';
import 'package:picstouch_mobile/widgets/forms/login/country_code_selector.dart';
import 'package:picstouch_mobile/widgets/forms/login/phone_number_formatter.dart';
import 'package:picstouch_mobile/widgets/forms/login/underline_input.dart';

@RoutePage()
class SocialQuickSignupPage extends HookConsumerWidget {
  const SocialQuickSignupPage({super.key, required this.email, required this.name});

  final String email;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final selectedCode = useState<CountryCode>(defaultCountryCode(locale));
    final nameController = useTextEditingController(text: name);
    final phoneController = useTextEditingController();
    final otpController = useTextEditingController();
    final isSubmitting = useState(false);
    final otpRequested = useState(false);
    final otpVerified = useState(false);
    final phoneLocked = useState(false);
    final verificationId = useState<String?>(null);
    final otpCountdown = useState(0);
    final timer = useRef<Timer?>(null);
    final otpRequestError = useState<String?>(null);

    String errorMessage(Object error) {
      final text = error.toString();
      return text.startsWith('Exception: ') ? text.substring('Exception: '.length) : text;
    }

    Future<void> requestOtp() async {
      otpRequestError.value = null;
      if (phoneController.text.trim().isEmpty) {
        otpRequestError.value = '휴대폰 번호를 입력하세요.';
        return;
      }

      final localDigits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final dialCode = selectedCode.value.dialCode;
      final normalizedLocal = dialCode == '+82' && localDigits.startsWith('0') ? localDigits.substring(1) : localDigits;
      final phoneNumber = '$dialCode$normalizedLocal';
      try {
        final result = await ref.read(authProvider.notifier).sendPhoneCode(phoneNumber, purpose: 'signup');
        verificationId.value = result['verificationId']?.toString();
        otpRequested.value = true;
        otpVerified.value = false;
        phoneLocked.value = true;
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
        otpRequestError.value = errorMessage(error);
        otpRequested.value = false;
        otpVerified.value = false;
        phoneLocked.value = false;
        otpCountdown.value = 0;
        verificationId.value = null;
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

    Future<void> handleSubmit() async {
      if (isSubmitting.value) return;
      if (!otpVerified.value) {
        ImmichToast.show(context: context, msg: '휴대폰 인증을 완료해주세요.', toastType: ToastType.error);
        return;
      }

      isSubmitting.value = true;
      try {
        final localDigits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
        final dialCode = selectedCode.value.dialCode;
        final normalizedLocal = dialCode == '+82' && localDigits.startsWith('0') ? localDigits.substring(1) : localDigits;
        await ref.read(authProvider.notifier).completeCentralProfile(
              phoneNumber: '$dialCode$normalizedLocal',
              name: nameController.text.trim().isEmpty ? null : nameController.text.trim(),
            );
        ImmichToast.show(context: context, msg: '프로필이 저장되었습니다.', toastType: ToastType.success);
        if (context.mounted) {
          Navigator.of(context).pop(true);
        }
      } catch (error) {
        ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
      } finally {
        isSubmitting.value = false;
      }
    }

    useEffect(() {
      return () => timer.value?.cancel();
    }, const []);

    useListenable(nameController);
    useListenable(phoneController);
    useListenable(otpController);

    final phoneFilled = phoneController.text.trim().isNotEmpty;
    final nameFilled = nameController.text.trim().isNotEmpty;
    final otpFilled = otpController.text.trim().isNotEmpty;
    final canRequestOtp = phoneFilled && !otpVerified.value && otpCountdown.value == 0;
    final canVerifyOtp = otpRequested.value && otpFilled && !otpVerified.value;
    final canSubmit = otpVerified.value && phoneFilled && nameFilled;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('간편 회원가입'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              const Text(
                '간편 회원가입',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.black),
              ),
              const SizedBox(height: 4),
              const Text('소셜 계정으로 받은 정보를 확인하고\n휴대폰 인증을 완료해주세요.', style: TextStyle(color: Colors.black54, fontSize: 14)),
              const SizedBox(height: 28),
              UnderlineInput(
                label: '이메일',
                controller: TextEditingController(text: email),
                readOnly: true,
                hintText: '이메일',
              ),
              const SizedBox(height: 14),
              UnderlineInput(
                label: '이름',
                controller: nameController,
                hintText: '이름을 입력해주세요',
              ),
              const SizedBox(height: 14),
              UnderlineInput(
                label: '휴대폰 번호',
                controller: phoneController,
                keyboardType: TextInputType.phone,
                readOnly: phoneLocked.value,
                inputFormatters: const [PhoneNumberFormatter()],
                hintText: '010-0000-0000',
                prefix: SizedBox(
                  width: 90,
                  child: CountryCodeSelector(
                    selected: selectedCode.value,
                    onChanged: (code) => selectedCode.value = code,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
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
              if (otpRequestError.value != null && otpRequestError.value!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      otpRequestError.value!,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.w600),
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
                            keyboardType: TextInputType.number,
                            hintText: '핀코드 6자리 입력',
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
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: (isSubmitting.value || !canSubmit) ? null : handleSubmit,
                  style: FilledButton.styleFrom(
                    backgroundColor: ColorPalette.primary,
                    disabledBackgroundColor: ColorPalette.surfaceMuted,
                    disabledForegroundColor: ColorPalette.textMuted,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(isSubmitting.value ? '처리 중...' : '회원가입', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
