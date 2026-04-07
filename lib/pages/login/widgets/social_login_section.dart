import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:picstouch_mobile/pages/login/social_code_sheet.dart';

typedef SocialLoginHandler = Future<void> Function(String provider, String authorizationCode, {String? state});

class SocialLoginSection extends StatelessWidget {
  const SocialLoginSection({
    super.key,
    required this.onSocialLogin,
    required this.onEmailSignup,
  });

  final SocialLoginHandler onSocialLogin;
  final VoidCallback onEmailSignup;

  Future<void> _handleSocial(BuildContext context, String provider) async {
    final result = await showModalBottomSheet<(String, String?)?>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SocialCodeSheet(provider: provider),
    );
    if (result == null) return;
    final (code, state) = result;
    if (code.isEmpty) return;
    await onSocialLogin(provider, code, state: state?.isEmpty == true ? null : state);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('소셜 로그인', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _handleSocial(context, 'kakao'),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFEE500), foregroundColor: Colors.black),
                icon: const Icon(Icons.chat_bubble, color: Colors.black),
                label: const Text('카카오로 시작', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _handleSocial(context, 'naver'),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF03C75A), foregroundColor: Colors.white),
                icon: const Icon(Icons.north_east, color: Colors.white),
                label: const Text('네이버로 시작', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: () => _handleSocial(context, 'apple'),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
          icon: SvgPicture.asset('assets/icons/apple_icon.svg', width: 18, height: 18),
          label: const Text('Apple로 시작', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: onEmailSignup, child: const Text('이메일로 회원가입')),
      ],
    );
  }
}
