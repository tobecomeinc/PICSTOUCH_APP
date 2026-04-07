import 'package:flutter/material.dart';
import 'package:picstouch_mobile/constants/terms_texts.dart';
import 'package:picstouch_mobile/pages/login/widgets/terms_document_view.dart';

class MarketingPage extends StatelessWidget {
  const MarketingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const TermsDocumentView(
      pageTitle: '마케팅 정보 수신 안내',
      headline: '마케팅 정보 수신 동의서 (선택)',
      description: '혜택과 소식을 받아보고 싶다면 수신 방법과 철회 안내를 확인하세요.',
      assetPath: 'assets/terms/marketing_consent_ko.txt',
      fallbackContent: kMarketingConsentKo,
      badgeText: '선택 동의',
      meta: '수신 및 철회 안내 포함',
      icon: Icons.campaign_rounded,
    );
  }
}
