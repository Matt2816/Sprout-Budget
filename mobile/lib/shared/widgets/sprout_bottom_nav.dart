import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Tab destinations — matches `.tab-bar` / `.tab-item` in
/// `css_phone-shell.css`.
enum SproutTab {
  dashboard('Dashboard', Icons.home_outlined, Icons.home_rounded),
  activity('Activity', Icons.show_chart_outlined, Icons.show_chart_rounded),
  insights('Insights', Icons.bar_chart_outlined, Icons.bar_chart_rounded),
  connect('Connect', Icons.link_outlined, Icons.link_rounded),
  settings('Settings', Icons.settings_outlined, Icons.settings_rounded);

  const SproutTab(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Five-tab bottom navigation bar — `.tab-bar` in `css_phone-shell.css`.
///
/// Height is pinned explicitly because [Scaffold.bottomNavigationBar] passes
/// loose vertical constraints; without a fixed height, [InkWell] inside each
/// tab item expands to fill the viewport and the bar renders mid-screen.
class SproutBottomNav extends StatelessWidget {
  const SproutBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// `.tab-item` min-height (44) + vertical padding (8 + 6).
  static const double _barHeight = 58;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(top: BorderSide(color: colors.hair)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: _barHeight,
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
            child: Row(
              children: [
                for (var i = 0; i < SproutTab.values.length; i++)
                  Expanded(
                    child: _TabItem(
                      tab: SproutTab.values[i],
                      selected: currentIndex == i,
                      onTap: () => onTap(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final SproutTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final color = selected ? colors.navy : colors.inkSoft;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? tab.activeIcon : tab.icon,
              size: 21,
              color: color,
            ),
            const SizedBox(height: 3),
            Text(
              tab.label,
              style: SproutFonts.body(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: color,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
