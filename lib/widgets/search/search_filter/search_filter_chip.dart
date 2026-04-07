import 'package:flutter/material.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';

class SearchFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Widget? currentFilter;
  final IconData icon;

  const SearchFilterChip({
    super.key,
    required this.label,
    required this.onTap,
    required this.icon,
    this.currentFilter,
  });

  @override
  Widget build(BuildContext context) {
    final active = currentFilter != null;
    final colorScheme = context.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(26),
      splashColor: colorScheme.primary.withValues(alpha: 0.1),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          color: active ? colorScheme.primary.withValues(alpha: 0.12) : colorScheme.surface,
          border: Border.all(
            color: active ? colorScheme.primary : colorScheme.outlineVariant.withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: active
              ? [
                  BoxShadow(color: colorScheme.primary.withValues(alpha: 0.18), blurRadius: 18, offset: const Offset(0, 6)),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: active ? colorScheme.primary : colorScheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Flexible(
              child: active
                  ? currentFilter!
                  : Text(
                      label,
                      style: context.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
