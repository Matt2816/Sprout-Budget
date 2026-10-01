import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';

/// Circular calendar trigger — `.insights-cal-btn` in `screens-insights.html`.
class InsightsCalButton extends StatelessWidget {
  const InsightsCalButton({
    super.key,
    required this.onTap,
    this.small = false,
    this.isActive = false,
  });

  final VoidCallback onTap;
  final bool small;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final size = small ? 32.0 : 34.0;
    final iconSize = small ? 15.0 : 17.0;

    return Material(
      color: isActive ? colors.navy : colors.card,
      shape: CircleBorder(
        side: BorderSide(color: isActive ? colors.navy : colors.hair),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Semantics(
          button: true,
          label: 'Select date range',
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              Icons.calendar_today_outlined,
              size: iconSize,
              color: isActive ? Colors.white : colors.navy,
            ),
          ),
        ),
      ),
    );
  }
}
