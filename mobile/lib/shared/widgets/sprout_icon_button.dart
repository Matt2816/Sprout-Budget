import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';

/// Square icon action — `.icon-btn` in manage-forms wireframes.
class SproutIconButton extends StatelessWidget {
  const SproutIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: BorderSide(color: colors.hair),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            icon,
            size: 14,
            color: iconColor ?? colors.inkSoft,
          ),
        ),
      ),
    );
  }
}
