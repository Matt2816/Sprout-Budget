import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Two-option segmented control — `.segmented` / `.segment` in
/// `css_components.css`.
class SproutSegmentedControl extends StatelessWidget {
  const SproutSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  constraints: const BoxConstraints(minHeight: 38),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selectedIndex == i ? colors.card : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: selectedIndex == i
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    labels[i],
                    style: SproutFonts.body(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: selectedIndex == i ? colors.ink : colors.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
