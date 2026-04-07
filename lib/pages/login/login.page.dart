import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart' as picstouch_store;
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/pages/onboarding/sw_install_direct_code.page.dart';
import 'package:picstouch_mobile/providers/auth.provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:picstouch_mobile/pages/login/social_quick_signup.page.dart';
import 'package:picstouch_mobile/services/server_discovery.service.dart';
import 'package:picstouch_mobile/services/social_login_flow.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';
import 'package:picstouch_mobile/utils/provider_utils.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';

import '../../routing/router.dart';

final _loginHandlerProvider = Provider<_OAuthLoginHandler>((ref) => _OAuthLoginHandler());

@RoutePage()
class LoginPage extends HookConsumerWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(serverDiscoveryServiceProvider).triggerDiscovery();
      });
      return null;
    }, const []);

    final discoveryService = ref.watch(serverDiscoveryServiceProvider);
    final discoveryStatus = useListenable(discoveryService.statusNotifier).value;
    final discoveryMessage = useListenable(discoveryService.messageNotifier).value;
    final isSocialSubmitting = useState(false);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
                  Text(
                    '편리하고 빠른 방법으로\n시작해 보세요!',
                    style: getTextStyle(25, FontWeight.w700, color: Colors.black, height: 1.2),
                    textAlign: TextAlign.left,
                  ),
                  const SizedBox(height: 16),
                  RichText(
                    text: TextSpan(
                      text: '1분 ',
                      style: getTextStyle(15, FontWeight.w500, color: ColorPalette.primary),
                      children: [
                        TextSpan(
                          text: '이면 충분해요!',
                          style: getTextStyle(15, FontWeight.w500, color: ColorPalette.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 50),
                  _SocialButton(
                    label: '휴대폰 번호로 계속하기',
                    color: ColorPalette.primary,
                    textColor: Colors.white,
                    onTap: () => ref.read(_loginHandlerProvider).call(context),
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      const Expanded(child: Divider(height: 1, color: Color(0xFFEBEBEF))),
                      const SizedBox(width: 15),
                      Text(
                        '또는',
                        style: getTextStyle(12, FontWeight.w400, color: const Color(0xFF8B91A4)),
                        textAlign: TextAlign.left,
                      ),
                      const SizedBox(width: 15),
                      const Expanded(child: Divider(height: 1, color: Color(0xFFEBEBEF))),
                    ],
                  ),
                  const SizedBox(height: 30),
                  _SocialButton(
                    label: '네이버로 계속하기',
                    color: const Color(0xFF03C75A),
                    textColor: Colors.white,
                    iconAsset: 'assets/icons/naver_icon.svg',
                    isLoading: isSocialSubmitting.value,
                    onTap: isSocialSubmitting.value
                        ? null
                        : () => _handleSocial(context, ref, discoveryService, isSocialSubmitting, 'naver'),
                  ),
                  const SizedBox(height: 12),
                  _SocialButton(
                    label: '카카오로 계속하기',
                    color: const Color(0xFFFEE500),
                    textColor: Colors.black87,
                    iconAsset: 'assets/icons/kakao_icon.svg',
                    isLoading: isSocialSubmitting.value,
                    onTap: isSocialSubmitting.value
                        ? null
                        : () => _handleSocial(context, ref, discoveryService, isSocialSubmitting, 'kakao'),
                  ),
                  const SizedBox(height: 12),
                  _SocialButton(
                    label: 'Apple로 계속하기',
                    color: Colors.black,
                    textColor: Colors.white,
                    iconAsset: 'assets/icons/apple_icon.svg',
                    isLoading: isSocialSubmitting.value,
                    onTap: isSocialSubmitting.value
                        ? null
                        : () => _handleSocial(context, ref, discoveryService, isSocialSubmitting, 'apple'),
                  ),
                  const SizedBox(height: 32),
                  const Spacer(),
                  if (discoveryMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                        decoration: BoxDecoration(
                          color: discoveryStatus == DiscoveryStatus.connected
                              ? const Color(0x334CAF50)
                              : const Color(0x33FB8C00),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: discoveryStatus == DiscoveryStatus.connected
                                ? const Color(0xFF4CAF50).withOpacity(0.4)
                                : const Color(0xFFFB8C00).withOpacity(0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              discoveryStatus == DiscoveryStatus.connected ? Icons.check_circle : Icons.wifi_tethering,
                              color: discoveryStatus == DiscoveryStatus.connected
                                  ? const Color(0xFF4CAF50)
                                  : const Color(0xFFFB8C00),
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                discoveryMessage,
                                style: const TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (discoveryStatus == DiscoveryStatus.connected)
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: FilledButton(
                                  onPressed: () => _openInstanceCodeFlow(context),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: ColorPalette.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  child: const Text(
                                    '서버 변경',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSocial(
    BuildContext context,
    WidgetRef ref,
    ServerDiscoveryService discoveryService,
    ValueNotifier<bool> isSubmitting,
    String provider,
  ) async {
    if (isSubmitting.value) return;
    isSubmitting.value = true;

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
        ImmichToast.show(context: context, msg: '소셜 로그인이 취소되었습니다. 다시 시도해 주세요.', toastType: ToastType.error);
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
      final instanceReady = await _ensureInstanceMembership(context, ref);
      if (!instanceReady) {
        return;
      }

      // Auto-recovery: retry local login once to handle cases where central user exists but local user wasn't created yet.
      for (var attempt = 0; attempt < 2; attempt++) {
        final loginResponse = await ref.read(authProvider.notifier).loginWithCentralImmichToken();
        if (loginResponse.accessToken.isNotEmpty && context.mounted) {
          invalidateAllApiRepositoryProviders(ref);
          context.router.replace(const TabShellRoute());
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    } catch (error) {
      ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
    } finally {
      isSubmitting.value = false;
    }
  }

  void _openInstanceCodeFlow(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SwInstallDirectCodePage(hideStepper: true)));
  }

  Future<bool> _ensureInstanceMembership(BuildContext context, WidgetRef ref) async {
    final instanceId = picstouch_store.Store.tryGet(StoreKey.centralInstanceId);
    if (instanceId != null && instanceId.isNotEmpty) {
      return true;
    }

    final code = picstouch_store.Store.tryGet(StoreKey.centralInstanceCode);
    if (code == null || code.isEmpty) {
      ImmichToast.show(context: context, msg: '먼저 인스턴스를 등록한 뒤 다시 시도하세요.', toastType: ToastType.error);
      if (context.mounted) {
        context.router.push(const InstanceCodeRoute());
      }
      return false;
    }

    try {
      await ref.read(authProvider.notifier).claimInstance(code);
      return true;
    } catch (error) {
      ImmichToast.show(context: context, msg: error.toString(), toastType: ToastType.error);
      return false;
    }
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.label,
    required this.color,
    required this.textColor,
    required this.onTap,
    this.isLoading = false,
    this.iconAsset,
  });

  final String label;
  final Color color;
  final Color textColor;
  final VoidCallback? onTap;
  final bool isLoading;
  final String? iconAsset;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 2,
        ),
        onPressed: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (!isLoading && iconAsset != null)
              Positioned(left: 20, child: SvgPicture.asset(iconAsset!, width: 18, height: 18)),
            Center(
              child: isLoading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(textColor),
                      ),
                    )
                  : Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

class _OAuthLoginHandler {
  _OAuthLoginHandler();

  Future<void> call(BuildContext context) async {
    context.router.push(const EmailAuthRoute());
  }
}
