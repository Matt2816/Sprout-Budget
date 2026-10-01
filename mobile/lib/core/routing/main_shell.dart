import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/sprout_colors.dart';
import '../../shared/widgets/sprout_bottom_nav.dart';
import 'shell_tab_controller.dart';

/// Hosts the five-tab shell — bottom nav matches `.tab-bar` in the design
/// board; individual tab bodies are provided by [StatefulNavigationShell].
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  @override
  void initState() {
    super.initState();
    ShellTabController.instance.sync(widget.navigationShell.currentIndex);
  }

  @override
  void dispose() {
    ShellTabController.instance.reset();
    super.dispose();
  }

  @override
  void didUpdateWidget(MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = widget.navigationShell.currentIndex;
    // Programmatic tab changes (e.g. context.go('/activity')) — skip if
    // onTap already selected this index to avoid a double refresh.
    if (index != ShellTabController.instance.index) {
      ShellTabController.instance.select(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<SproutColors>();
    final navigationShell = widget.navigationShell;

    return Scaffold(
      backgroundColor: colors?.paper,
      body: SizedBox.expand(child: navigationShell),
      bottomNavigationBar: SproutBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
          ShellTabController.instance.select(index);
        },
      ),
    );
  }
}
