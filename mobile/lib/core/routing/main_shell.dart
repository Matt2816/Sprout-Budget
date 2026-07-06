import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/sprout_colors.dart';
import '../../shared/widgets/sprout_bottom_nav.dart';

/// Hosts the five-tab shell — bottom nav matches `.tab-bar` in the design
/// board; individual tab bodies are provided by [StatefulNavigationShell].
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<SproutColors>();

    return Scaffold(
      backgroundColor: colors?.paper,
      body: SizedBox.expand(child: navigationShell),
      bottomNavigationBar: SproutBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
