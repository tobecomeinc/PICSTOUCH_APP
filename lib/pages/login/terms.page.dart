import 'package:flutter/material.dart';
import 'package:picstouch_mobile/constants/terms_texts.dart';
import 'package:picstouch_mobile/pages/login/widgets/terms_document_view.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const TermsDocumentView(
      pageTitle: '이용약관',
      headline: '픽스터치 서비스 이용약관',
      description: '백업, 공유, 홈 케어까지 담은 PICSTOUCH 이용 조건을 확인하세요.',
      assetPath: 'assets/terms/service_terms_ko.txt',
      fallbackContent: kServiceTermsKo,
      badgeText: '필수 동의',
      meta: '시행일 2025.12.25',
      icon: Icons.handshake_rounded,
    );
  }
}
