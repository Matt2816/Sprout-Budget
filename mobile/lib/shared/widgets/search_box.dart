import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Search field — matches `.search-box` in `css_components.css`.
class SproutSearchBox extends StatelessWidget {
  const SproutSearchBox({
    super.key,
    this.controller,
    this.hintText = 'Search transactions...',
    this.onChanged,
  });

  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: SproutFonts.body(fontSize: 13, color: colors.ink),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: SproutFonts.body(fontSize: 13, color: colors.inkSoft),
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: colors.inkSoft),
          prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          filled: true,
          fillColor: colors.card,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: colors.hair),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: colors.navy),
          ),
        ),
      ),
    );
  }
}

/// Horizontally scrolling filter chips — `.filter-row` / `.filter-chip`.
class FilterChipRow extends StatelessWidget {
  const FilterChipRow({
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

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            GestureDetector(
              onTap: () => onSelected(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: selectedIndex == i ? colors.navy : colors.card,
                  border: Border.all(
                    color: selectedIndex == i ? colors.navy : colors.hair,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  labels[i],
                  style: SproutFonts.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selectedIndex == i ? colors.card : colors.inkSoft,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
