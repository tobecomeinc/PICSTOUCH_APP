import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/pages/login/email_signup.page.dart';
import 'package:picstouch_mobile/pages/login/find_password.page.dart';
import 'package:picstouch_mobile/pages/login/social_quick_signup.page.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/providers/auth.provider.dart';
import 'package:picstouch_mobile/providers/background_sync.provider.dart';
import 'package:picstouch_mobile/providers/gallery_permission.provider.dart';
import 'package:picstouch_mobile/providers/server_info.provider.dart';
import 'package:picstouch_mobile/providers/websocket.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/services/server_discovery.service.dart';
import 'package:picstouch_mobile/services/social_login_flow.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';
import 'package:picstouch_mobile/utils/provider_utils.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';
import 'package:picstouch_mobile/widgets/forms/login/country_code_selector.dart';
import 'package:picstouch_mobile/widgets/forms/login/phone_number_formatter.dart';
import 'package:picstouch_mobile/widgets/forms/login/underline_input.dart';

@RoutePage()
class EmailAuthPage extends HookConsumerWidget {
  const EmailAuthPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final selectedCode = useState<CountryCode>(defaultCountryCode(locale));
    final phoneController = useTextEditingController();
    final passwordController = useTextEditingController();
    final isSubmitting = useState(false);
    final claimedInstanceCode = Store.tryGet(StoreKey.centralInstanceCode);
    final discoveryService = ref.watch(serverDiscoveryServiceProvider);
    final discoveryStatus = useListenable(discoveryService.statusNotifier).value;
    final discoveryMessage = useListenable(discoveryService.messageNotifier).value;

    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(serverDiscoveryServiceProvider).triggerDiscovery();
      });
      return null;
    }, const []);

    void startPostLoginBootstrap() {
      // Ensure repositories/providers pick up the latest access token immediately.
      invalidateAllApiRepositoryProviders(ref);

      // Connect websocket + start initial sync in background so the user doesn't need to restart the app.
      ref.read(websocketProvider.notifier).connect();
      ref.read(serverInfoProvider.notifier).getServerInfo();

      if (Store.isBetaTimelineEnabled) {
        unawaited(ref.read(galleryPermissionNotifier.notifier).requestGalleryPermission());
        final backgroundManager = ref.read(backgroundSyncProvider);
        unawaited(() async {
          await backgroundManager.syncLocal(full: true);
          await backgroundManager.syncRemote();
          await backgroundManager.hashAssets();
          if (Store.get(StoreKey.syncAlbums, false)) {
            await backgroundManager.syncLinkedAlbum();
          }
        }());
      }
    }

    Future<void> handleSubmit() async {
      if (isSubmitting.value) return;
      FocusScope.of(context).unfocus();
      if (phoneController.text.trim().isEmpty) {
        ImmichToast.show(context: context, msg: '휴대폰 번호를 입력하세요.', toastType: ToastType.error);
        return;
      }

      final instanceCode = (claimedInstanceCode ?? '').toString().replaceAll(RegExp(r'\D'), '').trim();
      if (!RegExp(r'^\d{10}$').hasMatch(instanceCode)) {
        ImmichToast.show(context: context, msg: '먼저 인스턴스를 등록하세요.', toastType: ToastType.error);
        context.router.replace(const InstanceCodeRoute());
        return;
      }

      isSubmitting.value = true;

      try {
        final connected = await discoveryService.triggerDiscovery(force: true);
        if (!connected) {
          ImmichToast.show(
            context: context,
            msg: '로컬 픽스터치 서버를 찾을 수 없습니다. 같은 Wi-Fi인지 확인해 주세요.',
            toastType: ToastType.error,
          );
          isSubmitting.value = false;
          return;
        }

        final localDigits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
        final dialCode = selectedCode.value.dialCode;
        final normalizedLocal = dialCode == '+82' && localDigits.startsWith('0')
            ? localDigits.substring(1)
            : localDigits;
        final phoneNumber = '$dialCode$normalizedLocal';

        // Always login to the central API first to obtain a fresh central token.
        // (After a logout, the instanceId/code might remain on the device, but the central token is cleared.)
        try {
          await ref.read(authProvider.notifier).loginCentralOnly(phoneNumber, passwordController.text);
        } catch (error) {
          ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
          isSubmitting.value = false;
          return;
        }

        // Ensure instance membership exists (claim only when needed)
        if ((Store.tryGet(StoreKey.centralInstanceId) ?? '').isEmpty) {
          try {
            await ref.read(authProvider.notifier).claimInstance(instanceCode);
          } catch (error) {
            ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
            isSubmitting.value = false;
            return;
          }
        }

        final loginResponse = await ref.read(authProvider.notifier).loginWithCentralImmichToken();
        if (loginResponse.accessToken.isNotEmpty && context.mounted) {
          startPostLoginBootstrap();
          context.router.root.replaceAll([const TabShellRoute()]);
        }
      } catch (error) {
        ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
      } finally {
        isSubmitting.value = false;
      }
    }

    Future<void> startSocialLogin(String provider) async {
      final flow = ref.read(socialLoginFlowProvider);
      try {
        final connected = await discoveryService.triggerDiscovery(force: true);
        if (!connected) {
          ImmichToast.show(
            context: context,
            msg: '로컬 픽스터치 서버를 찾을 수 없습니다. 같은 Wi-Fi인지 확인해 주세요.',
            toastType: ToastType.error,
          );
          return;
        }

        final authResult = await flow.authorize(provider);
        if (authResult == null) {
          return;
        }
        final response = await ref
            .read(authProvider.notifier)
            .loginWithSocial(provider: provider, authorizationCode: authResult.code, state: authResult.state);
        if (!context.mounted) return;

        final needsProfile = (response.user.phoneNumber == null || response.user.phoneNumber!.isEmpty);
        if (needsProfile) {
          final completed =
              await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => SocialQuickSignupPage(email: response.user.email, name: response.user.name),
                ),
              ) ??
              false;
          if (!completed) {
            return;
          }
        }
        // Ensure instance membership exists (claim only when needed)
        final instanceCode = (Store.tryGet(StoreKey.centralInstanceCode) ?? '')
            .toString()
            .replaceAll(RegExp(r'\D'), '')
            .trim();
        if (!RegExp(r'^\d{10}$').hasMatch(instanceCode)) {
          ImmichToast.show(context: context, msg: '먼저 인스턴스를 등록하세요.', toastType: ToastType.error);
          if (context.mounted) {
            context.router.replace(const InstanceCodeRoute());
          }
          return;
        }
        if ((Store.tryGet(StoreKey.centralInstanceId) ?? '').isEmpty) {
          await ref.read(authProvider.notifier).claimInstance(instanceCode);
        }

        // Auto-recovery: retry local login once to handle cases where central user exists but local user wasn't created yet.
        for (var attempt = 0; attempt < 2; attempt++) {
          final loginResponse = await ref.read(authProvider.notifier).loginWithCentralImmichToken();
          if (loginResponse.accessToken.isNotEmpty && context.mounted) {
            startPostLoginBootstrap();
            context.router.root.replaceAll([const TabShellRoute()]);
            return;
          }
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      } catch (error) {
        ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
      }
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 50),
              const Text(
                'Login',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.black),
              ),
              const SizedBox(height: 4),
              const Text('픽스터치에 오신 것을 환영합니다', style: TextStyle(color: Colors.black54, fontSize: 14)),
              const SizedBox(height: 40),
              UnderlineInput(
                label: '휴대폰 번호',
                controller: phoneController,
                hintText: '010-0000-0000',
                keyboardType: TextInputType.phone,
                inputFormatters: const [PhoneNumberFormatter()],
                prefix: SizedBox(
                  width: 88,
                  child: CountryCodeSelector(
                    selected: selectedCode.value,
                    onChanged: (code) => selectedCode.value = code,
                    fontSize: 13,
                    dropdownIconSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              UnderlineInput(label: '비밀번호', controller: passwordController, obscureText: true),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSubmitting.value ? null : handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColorPalette.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    isSubmitting.value ? '처리 중...' : '로그인',
                    style: getTextStyle(16, FontWeight.w600, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FindPasswordPage())),
                    style: TextButton.styleFrom(foregroundColor: ColorPalette.textMuted),
                    child: const Text('비밀번호 찾기'),
                  ),
                  const Text('·', style: TextStyle(color: Colors.black26)),
                  TextButton(
                    onPressed: () async {
                      final result = await Navigator.of(
                        context,
                      ).push<Map<String, String>>(MaterialPageRoute(builder: (_) => const EmailSignupPage()));
                      if (!context.mounted || result == null) {
                        return;
                      }
                      final phone = result['phoneNumber'];
                      final password = result['password'];
                      final signupSuccess = result['signupSuccess'] == 'true';
                      if (phone != null && phone.isNotEmpty) {
                        phoneController.text = phone;
                      }
                      if (password != null && password.isNotEmpty) {
                        passwordController.text = password;
                      }
                      if (signupSuccess) {
                        ImmichToast.show(
                          context: context,
                          msg: '환영해요! 회원가입이 완료되었습니다. 로그인 화면에서 이어서 진행해 주세요.',
                          toastType: ToastType.success,
                        );
                      }
                    },
                    style: TextButton.styleFrom(foregroundColor: ColorPalette.textMuted),
                    child: const Text('회원가입'),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              const Row(
                children: [
                  Expanded(child: Divider()),
                  SizedBox(width: 20),
                  Text(
                    '다른 방법으로 시작',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  SizedBox(width: 20),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SocialMini(
                    iconAsset: 'assets/icons/naver_icon.svg',
                    color: const Color(0xFF04C758),
                    onTap: () => startSocialLogin('naver'),
                  ),
                  const SizedBox(width: 12),
                  _SocialMini(
                    iconAsset: 'assets/icons/kakao_icon.svg',
                    color: const Color(0xFFFFE500),
                    onTap: () => startSocialLogin('kakao'),
                  ),
                  const SizedBox(width: 12),
                  _SocialMini(
                    iconAsset: 'assets/icons/apple_icon.svg',
                    color: Colors.black,
                    onTap: () => startSocialLogin('apple'),
                  ),
                ],
              ),
              const SizedBox(height: 50),
              if (discoveryMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                    decoration: BoxDecoration(
                      color: discoveryStatus == DiscoveryStatus.connected
                          ? const Color(0x332196F3)
                          : const Color(0x33FB8C00),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            discoveryStatus == DiscoveryStatus.connected ? Icons.cloud_done : Icons.wifi_find,
                            color: discoveryStatus == DiscoveryStatus.connected
                                ? const Color(0xFF2196F3)
                                : const Color(0xFFFB8C00),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(discoveryMessage, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SocialMini extends StatelessWidget {
  const _SocialMini({required this.iconAsset, required this.color, required this.onTap});

  final String iconAsset;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CircleAvatar(
        radius: 18,
        backgroundColor: color,
        child: Container(
          decoration: const BoxDecoration(shape: BoxShape.circle),
          padding: const EdgeInsets.all(4),
          child: SvgPicture.asset(iconAsset, width: 16, height: 16),
        ),
      ),
    );
  }
}

class _StyledField extends StatelessWidget {
  const _StyledField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final IconData? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFFF6A00), width: 1.4),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            suffixIcon: suffixIcon != null ? Icon(suffixIcon, color: Colors.grey[500]) : null,
            hintText: label,
          ),
        ),
      ],
    );
  }
}
