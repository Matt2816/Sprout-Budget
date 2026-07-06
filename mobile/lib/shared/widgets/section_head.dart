import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Section header with optional trailing action — `.section-head` in
/// `css_components.css`.
class SectionHead extends StatelessWidget {
  const SectionHead({
    super.key,
    required this.title,
    this.trailing,
    this.trailingLabel,
    this.onTrailingTap,
    this.marginTop = 16,
  });

  final String title;
  final Widget? trailing;
  final String? trailingLabel;
  final VoidCallback? onTrailingTap;
  final double marginTop;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Padding(
      padding: EdgeInsets.fromLTRB(0, marginTop, 0, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: SproutFonts.body(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: colors.ink,
            ),
          ),
          trailing ??
              (trailingLabel != null
                  ? GestureDetector(
                      onTap: onTrailingTap,
                      child: Text(
                        trailingLabel!,
                        style: SproutFonts.body(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.navy,
                        ),
                      ),
                    )
                  : const SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// Review queue badge — `.review-chip` in `css_components.css`.
class ReviewChip extends StatelessWidget {
  const ReviewChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: colors.goldTint,
        border: Border.all(color: colors.gold),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: SproutFonts.mono(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: colors.navy,
        ),
      ),
    );
  }
}
