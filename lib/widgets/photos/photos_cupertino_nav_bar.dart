import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/theme/picstouch_palette.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';

enum PhotosViewMode { years, months, days, all }

class PhotosCupertinoNavBar extends StatelessWidget {
  const PhotosCupertinoNavBar({super.key, required this.mode, required this.onModeChanged, required this.height});

  final PhotosViewMode mode;
  final ValueChanged<PhotosViewMode> onModeChanged;
  final double height;

  static const _labels = {
    PhotosViewMode.years: '연도',
    PhotosViewMode.months: '월',
    PhotosViewMode.days: '일',
    PhotosViewMode.all: '전체',
  };

  @override
  Widget build(BuildContext context) {
    print('[PhotosCupertinoNavBar] building');
    return Container(
      height: height,
      decoration: PicstouchPalette.heroCard(radius: 32, blur: 36),
      child: Padding(
        padding: EdgeInsets.only(top: context.padding.top + 12, left: 20, right: 20, bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('사진', style: getTextStyle(32, FontWeight.w700, letterSpacing: -0.5, color: PicstouchPalette.surface)),
                      const SizedBox(height: 4),
                      Text(
                        '모든 디바이스의 추억을 한 곳에 모았어요',
                        style: getTextStyle(16, FontWeight.w500, color: PicstouchPalette.surface, opacity: 0.9),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SegmentedControl(mode: mode, onModeChanged: onModeChanged),
          ],
        ),
      ),
    );
  }
}

class _SegmentedControl extends StatelessWidget {
  const _SegmentedControl({required this.mode, required this.onModeChanged});

  final PhotosViewMode mode;
  final ValueChanged<PhotosViewMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PicstouchPalette.surface.withOpacity(0.2),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: PicstouchPalette.border.withOpacity(0.15)),
      ),
      child: Row(
        children: PhotosCupertinoNavBar._labels.entries
            .map(
              (entry) => Expanded(
                child: _SegmentButton(
                  label: entry.value,
                  selected: entry.key == mode,
                  onTap: () => onModeChanged(entry.key),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? PicstouchPalette.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: selected ? PicstouchPalette.primary : PicstouchPalette.surface,
            ),
          ),
        ),
      ),
    );
  }
}
