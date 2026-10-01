import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';

/// Tappable date-range row — `.insights-date-range` in `screens-insights.html`.
class InsightsDateRangeButton extends StatelessWidget {
  const InsightsDateRangeButton({
    super.key,
    required this.label,
    required this.onTap,
    this.compact = false,
    this.inline = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool compact;
  /// Sticky-header row — no card chrome, minimal vertical padding.
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(compact ? 9 : 10),
        child: Ink(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: inline ? 0 : (compact ? 12 : 12),
            vertical: inline ? 3 : (compact ? 10 : 10),
          ),
          decoration: compact
              ? BoxDecoration(
                  color: colors.card,
                  border: Border.all(color: colors.hair),
                  borderRadius: BorderRadius.circular(9),
                )
              : null,
          child: Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: inline || compact ? 13 : 16,
                color: colors.inkSoft,
              ),
              SizedBox(width: inline ? 5 : 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SproutFonts.mono(
                    fontSize: inline || compact ? 10.5 : 11.5,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: inline || compact ? 11 : 14,
                color: colors.inkSoft.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
