import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Wrap row of selectable chips — `.chip-select-row` / `.chip-option` in
/// `screens-manage-forms.html`.
class SproutChipSelect<T> extends StatelessWidget {
  const SproutChipSelect({
    super.key,
    required this.options,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
  });

  final List<T> options;
  final T selected;
  final String Function(T option) labelBuilder;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          GestureDetector(
            onTap: () => onSelected(option),
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: option == selected ? colors.navy : colors.paper,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: option == selected ? colors.navy : colors.hair,
                ),
              ),
              child: Text(
                labelBuilder(option),
                style: SproutFonts.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: option == selected ? Colors.white : colors.inkSoft,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
