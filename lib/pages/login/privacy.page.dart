import 'package:flutter/material.dart';
import 'package:picstouch_mobile/constants/terms_texts.dart';
import 'package:picstouch_mobile/pages/login/widgets/terms_document_view.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const TermsDocumentView(
      pageTitle: '개인정보 처리방침',
      headline: '투브컴 주식회사 개인정보 처리방침',
      description: '수집 항목, 이용 목적, 보관 기간을 투명하게 안내합니다.',
      assetPath: 'assets/terms/privacy_policy_ko.txt',
      fallbackContent: kPrivacyPolicyKo,
      badgeText: '필수 동의',
      meta: '버전 1.0 · 시행일 2025-12-25',
      icon: Icons.privacy_tip_rounded,
    );
  }
}
