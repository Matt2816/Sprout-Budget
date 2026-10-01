import 'package:flutter/widgets.dart';

import '../auth/auth_controller.dart';
import 'shell_tab_controller.dart';

/// Reloads a shell tab when it is selected again via the bottom nav.
///
/// Use with [StatefulShellRoute.indexedStack] pages that load in [initState]
/// and would otherwise show stale data when switching tabs.
mixin ShellTabRefreshMixin<T extends StatefulWidget> on State<T> {
  /// Branch index matching [SproutTab] order (0 = Dashboard, …).
  int get shellTabIndex;

  /// Invoked when this tab becomes the selected shell tab.
  void onShellTabVisible();

  @override
  void initState() {
    super.initState();
    ShellTabController.instance.addListener(_onShellTabChanged);
  }

  @override
  void dispose() {
    ShellTabController.instance.removeListener(_onShellTabChanged);
    super.dispose();
  }

  void _onShellTabChanged() {
    if (!mounted) return;
    if (ShellTabController.instance.index != shellTabIndex) return;
    // Match AppRouter: when auth is enforced, do not hit the API after sign-out
    // (or during redirect teardown) — avoids extra 401 → refresh → signOut races.
    final auth = AuthController.instance;
    if (auth.authEnforced && !auth.isAuthenticated) return;
    onShellTabVisible();
  }
}
