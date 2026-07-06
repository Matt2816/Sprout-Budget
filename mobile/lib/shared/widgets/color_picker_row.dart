import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import 'sprout_palette_color.dart';

/// Circular color swatches — `.color-picker-row` in `screens-manage-forms.html`.
class SproutColorPicker extends StatelessWidget {
  const SproutColorPicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.colors = SproutPaletteColor.values,
  });

  final SproutPaletteColor selected;
  final ValueChanged<SproutPaletteColor> onSelected;
  final List<SproutPaletteColor> colors;

  @override
  Widget build(BuildContext context) {
    final themeColors = context.sproutColors;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final swatch in colors)
          GestureDetector(
            onTap: () => onSelected(swatch),
            child: _ColorSwatch(
              color: swatch.resolve(themeColors),
              selected: swatch == selected,
              ringColor: themeColors.ink,
              innerRingColor: themeColors.card,
            ),
          ),
      ],
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.selected,
    required this.ringColor,
    required this.innerRingColor,
  });

  final Color color;
  final bool selected;
  final Color ringColor;
  final Color innerRingColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(
          color: selected ? ringColor : Colors.transparent,
          width: 2,
        ),
      ),
      child: selected
          ? Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: innerRingColor, width: 2),
              ),
            )
          : null,
    );
  }
}
