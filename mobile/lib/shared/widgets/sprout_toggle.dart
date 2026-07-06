import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';

/// Pill toggle switch — matches `.toggle` / `.toggle.on` in
/// `css_components.css` (42×25 track, 20×20 thumb).
///
/// Pass `null` for [onChanged] to render a non-interactive (display-only)
/// toggle.
class SproutToggle extends StatelessWidget {
  const SproutToggle({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  static const double _width = 42;
  static const double _height = 25;
  static const double _thumbSize = 20;
  static const double _thumbInset = 2.5;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final track = value ? colors.navy : colors.hair;

    return GestureDetector(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        width: _width,
        height: _height,
        decoration: BoxDecoration(
          color: track,
          borderRadius: BorderRadius.circular(20),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _thumbInset),
            child: Container(
              width: _thumbSize,
              height: _thumbSize,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
