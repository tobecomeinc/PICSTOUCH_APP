import 'dart:async';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/providers/auth.provider.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/pages/login/terms.page.dart';
import 'package:picstouch_mobile/pages/login/privacy.page.dart';
import 'package:picstouch_mobile/pages/login/marketing.page.dart';
import 'package:picstouch_mobile/widgets/forms/login/country_code_selector.dart';
import 'package:picstouch_mobile/widgets/forms/login/phone_number_formatter.dart';
import 'package:picstouch_mobile/widgets/forms/login/underline_input.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';

@RoutePage()
class EmailSignupPage extends HookConsumerWidget {
  const EmailSignupPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final selectedCode = useState<CountryCode>(defaultCountryCode(locale));
    final emailController = useTextEditingController();
    final nameController = useTextEditingController();
    final phoneController = useTextEditingController();
    final otpController = useTextEditingController();
    final passwordController = useTextEditingController();
    final confirmController = useTextEditingController();
    final agreeTerms = useState(false);
    final agreeRequired = useState(false);
    final agreeMarketing = useState(false);
    final isSubmitting = useState(false);
    final otpCountdown = useState<int>(0);
    final otpRequested = useState<bool>(false);
    final otpVerified = useState<bool>(false);
    final phoneLocked = useState<bool>(false);
    final verificationId = useState<String?>(null);
    final otpRequestError = useState<String?>(null);
    final timer = useRef<Timer?>(null);

    useListenable(emailController);
    useListenable(nameController);
    useListenable(phoneController);
    useListenable(otpController);
    useListenable(passwordController);
    useListenable(confirmController);

    final phoneFilled = phoneController.text.trim().isNotEmpty;
    final otpFilled = otpController.text.trim().isNotEmpty;
    final nameFilled = nameController.text.trim().isNotEmpty;
    final emailFilled = emailController.text.trim().isNotEmpty;
    final passwordFilled = passwordController.text.isNotEmpty;
    final confirmFilled = confirmController.text.isNotEmpty;
    final passwordsMatch = passwordController.text == confirmController.text;
    final canRequestOtp = phoneFilled && !otpVerified.value && otpCountdown.value == 0;
    final canVerifyOtp = otpRequested.value && otpFilled && !otpVerified.value;
    final canSubmit =
        otpVerified.value &&
        nameFilled &&
        emailFilled &&
        passwordFilled &&
        confirmFilled &&
        passwordsMatch &&
        agreeTerms.value &&
        agreeRequired.value;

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

      timer.value?.cancel();
      try {
        final localDigits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
        final dialCode = selectedCode.value.dialCode;
        final normalizedLocal = dialCode == '+82' && localDigits.startsWith('0')
            ? localDigits.substring(1)
            : localDigits;
        final result = await ref
            .read(authProvider.notifier)
            .sendPhoneCode('$dialCode$normalizedLocal', purpose: 'signup');

        verificationId.value = result['verificationId']?.toString();
        final expiresAt = result['expiresAt'] != null ? DateTime.tryParse(result['expiresAt'].toString()) : null;
        otpRequested.value = true;
        otpVerified.value = false;
        phoneLocked.value = true;
        otpController.clear();

        final secondsLeft = expiresAt != null ? expiresAt.difference(DateTime.now()).inSeconds : 0;
        otpCountdown.value = secondsLeft > 0 ? secondsLeft : 180;
      } catch (error) {
        otpRequestError.value = errorMessage(error);
        otpCountdown.value = 0;
        otpRequested.value = false;
        otpVerified.value = false;
        phoneLocked.value = false;
        verificationId.value = null;
        return;
      }
      timer.value = Timer.periodic(const Duration(seconds: 1), (t) {
        if (otpCountdown.value <= 1) {
          t.cancel();
          otpCountdown.value = 0;
          phoneLocked.value = false;
        } else {
          otpCountdown.value -= 1;
        }
      });
    }

    Future<void> handleSubmit() async {
      if (isSubmitting.value) return;
      if (!agreeRequired.value || !agreeTerms.value) {
        ImmichToast.show(context: context, msg: '필수 약관에 동의해주세요.', toastType: ToastType.error);
        return;
      }
      if (passwordController.text != confirmController.text) {
        ImmichToast.show(context: context, msg: '비밀번호가 일치하지 않습니다.', toastType: ToastType.error);
        return;
      }
      isSubmitting.value = true;
      try {
        final instanceCode = (Store.tryGet(StoreKey.centralInstanceCode) ?? '').toString().replaceAll(RegExp(r'\D'), '').trim();
        if (!RegExp(r'^\d{10}$').hasMatch(instanceCode)) {
          ImmichToast.show(context: context, msg: '먼저 인스턴스 코드를 입력하세요.', toastType: ToastType.error);
          if (context.mounted) {
            context.router.replace(const InstanceCodeRoute());
          }
          return;
        }

        // 회원가입은 "새 멤버 추가"이므로, 이 시점에 정원 초과를 먼저 막는다.
        await ref.read(authProvider.notifier).verifyInstanceCode(instanceCode);

        if (!otpVerified.value || verificationId.value == null) {
          throw Exception('휴대폰 인증을 완료해주세요.');
        }

        final localDigits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
        final dialCode = selectedCode.value.dialCode;
        final normalizedLocal = dialCode == '+82' && localDigits.startsWith('0')
            ? localDigits.substring(1)
            : localDigits;
        await ref
            .read(authProvider.notifier)
            .signupCentral(
              email: emailController.text.trim(),
              name: nameController.text.trim(),
              password: passwordController.text,
              phoneNumber: '$dialCode$normalizedLocal',
              verificationId: verificationId.value!,
            );
        if (context.mounted) {
          Navigator.of(context).pop(<String, String>{
            'phoneNumber': phoneController.text.trim(),
            'password': passwordController.text,
            'signupSuccess': 'true',
          });
        }
      } catch (error) {
        ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
      } finally {
        isSubmitting.value = false;
      }
    }

    useEffect(() => timer.value?.cancel, const []);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('회원가입', style: TextStyle(color: Colors.black87)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              UnderlineInput(
                label: '휴대폰 번호 (휴대폰 번호가 아이디로 사용됩니다.)',
                controller: phoneController,
                hintText: '010-0000-0000',
                keyboardType: TextInputType.phone,
                readOnly: phoneLocked.value,
                inputFormatters: const [PhoneNumberFormatter()],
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
                curve: Curves.easeInOut,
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
                            width: double.infinity,
                            height: 48,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: ColorPalette.primary,
                                disabledBackgroundColor: ColorPalette.surfaceMuted,
                                disabledForegroundColor: ColorPalette.textMuted,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: canVerifyOtp
                                  ? () async {
                                      if (verificationId.value == null) {
                                        ImmichToast.show(
                                          context: context,
                                          msg: '인증 요청 후 시도해주세요.',
                                          toastType: ToastType.error,
                                        );
                                        return;
                                      }
                                      try {
                                        await ref
                                            .read(authProvider.notifier)
                                            .verifyPhoneCode(
                                              verificationId: verificationId.value!,
                                              code: otpController.text.trim(),
                                            );
                                        otpVerified.value = true;
                                        timer.value?.cancel();
                                        otpCountdown.value = 0;
                                        phoneLocked.value = true;
                                      } catch (error) {
                                        ImmichToast.show(
                                          context: context,
                                          msg: error.toString(),
                                          toastType: ToastType.error,
                                        );
                                        phoneLocked.value = false;
                                      }
                                    }
                                  : null,
                              child: const Text('인증 확인', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 20),
              UnderlineInput(label: '이름', controller: nameController, hintText: '이름을 입력해주세요'),
              const SizedBox(height: 16),
              UnderlineInput(
                label: '이메일',
                controller: emailController,
                hintText: 'help@picstouch.com',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              UnderlineInput(
                label: '비밀번호',
                controller: passwordController,
                hintText: '대소문자 + 숫자 조합 8~16자',
                obscureText: true,
              ),
              const SizedBox(height: 16),
              UnderlineInput(
                label: '비밀번호 확인',
                controller: confirmController,
                hintText: '비밀번호를 한번 더 입력해 주세요',
                obscureText: true,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    _AgreeTile(
                      title: '이용약관 동의 (필수)',
                      value: agreeTerms.value,
                      onChanged: (v) => agreeTerms.value = v ?? false,
                      trailing: TextButton(
                        onPressed: () =>
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TermsPage())),
                        style: TextButton.styleFrom(foregroundColor: ColorPalette.primary),
                        child: const Text('약관보기'),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _AgreeTile(
                      title: '개인정보 수집 및 이용 동의 (필수)',
                      value: agreeRequired.value,
                      onChanged: (v) => agreeRequired.value = v ?? false,
                      trailing: TextButton(
                        onPressed: () =>
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyPage())),
                        style: TextButton.styleFrom(foregroundColor: ColorPalette.primary),
                        child: const Text('약관보기'),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _AgreeTile(
                      title: '마케팅 정보 수신 동의 (선택)',
                      value: agreeMarketing.value,
                      onChanged: (v) => agreeMarketing.value = v ?? false,
                      trailing: TextButton(
                        onPressed: () =>
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MarketingPage())),
                        style: TextButton.styleFrom(foregroundColor: ColorPalette.primary),
                        child: const Text('약관보기'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: (isSubmitting.value || !canSubmit) ? null : handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColorPalette.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    isSubmitting.value ? '가입 중...' : '회원가입',
                    style: getTextStyle(16, FontWeight.w600, color: Colors.white, height: 1),
                  ),
                ),
              ),
              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgreeTile extends StatelessWidget {
  const _AgreeTile({required this.title, required this.value, required this.onChanged, this.trailing});

  final String title;
  final bool value;
  final ValueChanged<bool?> onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Transform.scale(
            scale: 0.8,
            child: Checkbox(
              value: value,
              onChanged: onChanged,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              activeColor: ColorPalette.primary,
              visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(!value),
              child: Container(
                padding: EdgeInsets.zero,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.0),
                      ),
                    ),
                    if (trailing != null) trailing!,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
