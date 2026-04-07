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

class FindIdPage extends HookConsumerWidget {
  const FindIdPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final selectedCode = useState<CountryCode>(defaultCountryCode(locale));
    final nameController = useTextEditingController();
    final phoneController = useTextEditingController();
    final otpController = useTextEditingController();
    final otpCountdown = useState(0);
    final otpRequested = useState(false);
    final otpVerified = useState(false);
    final phoneLocked = useState(false);
    final verificationId = useState<String?>(null);
    final isSubmitting = useState(false);
    final foundEmail = useState<String?>(null);
    final foundLoginType = useState<String?>(null);
    final foundProviders = useState<List<String>>(<String>[]);
    final timer = useRef<Timer?>(null);

    useListenable(nameController);
    useListenable(phoneController);
    useListenable(otpController);

    Future<void> requestOtp() async {
      if (phoneController.text.trim().isEmpty) {
        ImmichToast.show(context: context, msg: '휴대폰 번호를 입력하세요.', toastType: ToastType.error);
        return;
      }
      final localDigits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final dialCode = selectedCode.value.dialCode;
      final normalizedLocal = dialCode == '+82' && localDigits.startsWith('0') ? localDigits.substring(1) : localDigits;
      final phoneNumber = '$dialCode$normalizedLocal';
      try {
        final result = await ref.read(authProvider.notifier).sendPhoneCode(phoneNumber, purpose: 'find_id');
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
      if (!otpVerified.value || verificationId.value == null) {
        ImmichToast.show(context: context, msg: '휴대폰 인증을 완료해주세요.', toastType: ToastType.error);
        return;
      }
      if (nameController.text.trim().isEmpty) {
        ImmichToast.show(context: context, msg: '이름을 입력하세요.', toastType: ToastType.error);
        return;
      }

      final localDigits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final dialCode = selectedCode.value.dialCode;
      final normalizedLocal = dialCode == '+82' && localDigits.startsWith('0') ? localDigits.substring(1) : localDigits;
      final phoneNumber = '$dialCode$normalizedLocal';

      isSubmitting.value = true;
      try {
        final result = await ref.read(authProvider.notifier).findCentralId(
              name: nameController.text.trim(),
              phoneNumber: phoneNumber,
              verificationId: verificationId.value!,
            );
        foundEmail.value = result['email']?.toString();
        foundLoginType.value = result['loginType']?.toString();
        final providers = result['providers'];
        if (providers is List) {
          foundProviders.value = providers.map((e) => e.toString()).toList(growable: false);
        } else {
          foundProviders.value = <String>[];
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

    final phoneFilled = phoneController.text.trim().isNotEmpty;
    final nameFilled = nameController.text.trim().isNotEmpty;
    final otpFilled = otpController.text.trim().isNotEmpty;
    final canRequestOtp = phoneFilled && !otpVerified.value && otpCountdown.value == 0;
    final canVerifyOtp = otpRequested.value && otpFilled && !otpVerified.value;
    final canSubmit = otpVerified.value && nameFilled && !isSubmitting.value;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: const Text('아이디 찾기', style: TextStyle(color: Colors.black87)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('가입 시 입력한 정보를 확인해주세요.', style: TextStyle(color: Colors.black54)),
              const SizedBox(height: 16),
              if (foundEmail.value != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F7F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x22000000)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('가입된 아이디', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(foundEmail.value!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      if (foundLoginType.value == 'social')
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            foundProviders.value.isNotEmpty
                                ? '소셜로 가입한 계정입니다. (${foundProviders.value.join(', ')})'
                                : '소셜로 가입한 계정입니다.',
                            style: const TextStyle(color: Colors.black54, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                ),
              if (foundEmail.value != null) const SizedBox(height: 16),
              UnderlineInput(
                label: '이름',
                controller: nameController,
                hintText: '이름을 입력해주세요',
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
              const SizedBox(height: 18),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColorPalette.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: canSubmit ? submit : null,
                  child: Text(isSubmitting.value ? '처리 중...' : '아이디 찾기'),
                ),
              ),
              if (foundEmail.value != null) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('로그인으로 돌아가기'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
