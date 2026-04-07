import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TermsDocumentView extends StatefulWidget {
  const TermsDocumentView({
    super.key,
    required this.pageTitle,
    required this.headline,
    required this.description,
    required this.assetPath,
    required this.icon,
    this.meta,
    this.badgeText,
    this.accentColor = const Color(0xFF4B5563),
    this.fallbackContent,
  });

  final String pageTitle;
  final String headline;
  final String description;
  final String assetPath;
  final IconData icon;
  final String? meta;
  final String? badgeText;
  final Color accentColor;
  final String? fallbackContent;

  @override
  State<TermsDocumentView> createState() => _TermsDocumentViewState();
}

class _TermsDocumentViewState extends State<TermsDocumentView> {
  late final Future<String> _documentFuture;

  @override
  void initState() {
    super.initState();
    _documentFuture = _loadContent();
  }

  Future<String> _loadContent() async {
    if (widget.assetPath.isEmpty) {
      if (widget.fallbackContent != null && widget.fallbackContent!.isNotEmpty) {
        return widget.fallbackContent!;
      }
      throw FlutterError('약관 내용을 찾을 수 없습니다.');
    }
    try {
      return await rootBundle.loadString(widget.assetPath);
    } catch (_) {
      if (widget.fallbackContent != null && widget.fallbackContent!.isNotEmpty) {
        return widget.fallbackContent!;
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF111827),
        title: Text(
          widget.pageTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF111827)),
        ),
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: FutureBuilder<String>(
          future: _documentFuture,
          builder: (context, snapshot) {
            final loading = snapshot.connectionState == ConnectionState.waiting;
            final hasError = snapshot.hasError;
            final content = snapshot.data;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _IntroBlock(
                    headline: widget.headline,
                    description: widget.description,
                    meta: widget.meta,
                    badgeText: widget.badgeText,
                    icon: widget.icon,
                    accentColor: accent,
                  ),
                  const SizedBox(height: 12),
                  _DocumentCard(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: loading
                          ? const _LoadingPlaceholder()
                          : hasError
                          ? const Text(
                              '약관을 불러오지 못했습니다. 잠시 후 다시 시도해주세요.',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F)),
                            )
                          : SelectableText(
                              content ?? '',
                              key: const ValueKey('document-content'),
                              style: const TextStyle(
                                fontFamily: 'Pretendard',
                                fontSize: 14,
                                height: 1.55,
                                color: Color(0xFF1F1F1F),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _IntroBlock extends StatelessWidget {
  const _IntroBlock({
    required this.headline,
    required this.description,
    required this.icon,
    required this.accentColor,
    this.meta,
    this.badgeText,
  });

  final String headline;
  final String description;
  final IconData icon;
  final Color accentColor;
  final String? meta;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[];
    if (badgeText != null) {
      chips.add(
        _MetaChip(
          text: badgeText!,
          icon: Icons.check_circle_rounded,
          textColor: const Color(0xFF111827),
          background: const Color(0xFFF5F6F8),
          borderColor: const Color(0xFFE5E7EB),
        ),
      );
    }
    if (meta != null) {
      chips.add(
        _MetaChip(
          text: meta!,
          icon: Icons.schedule_rounded,
          textColor: const Color(0xFF475467),
          background: const Color(0xFFF8F9FB),
          borderColor: const Color(0xFFE5E7EB),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF2F4F7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Icon(icon, color: accentColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    headline,
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: const TextStyle(
                      color: Color(0xFF4B5563),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (chips.isNotEmpty) ...[const SizedBox(height: 10), Wrap(spacing: 8, runSpacing: 8, children: chips)],
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.text,
    required this.textColor,
    required this.background,
    required this.borderColor,
    this.icon,
  });

  final String text;
  final Color textColor;
  final Color background;
  final Color borderColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: textColor), const SizedBox(width: 6)],
          Text(
            text,
            style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [BoxShadow(color: const Color(0x1A0F172A), blurRadius: 12, offset: const Offset(0, 6))],
      ),
      child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 20), child: child),
    );
  }
}

class _LoadingPlaceholder extends StatelessWidget {
  const _LoadingPlaceholder();

  @override
  Widget build(BuildContext context) {
    const baseColor = Color(0xFFE5E7EB);
    const highlightColor = Color(0xFFDDE1E8);
    final bars = List.generate(
      10,
      (index) => FractionallySizedBox(
        widthFactor: index.isEven ? 1 : 0.82,
        child: Container(
          height: index == 0 ? 16 : 12,
          margin: EdgeInsets.only(bottom: index == 9 ? 0 : 10),
          decoration: BoxDecoration(
            color: index.isEven ? baseColor : highlightColor,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: bars);
  }
}
