import 'package:flutter/foundation.dart';

/// Tracks which bottom-nav tab is active so kept-alive shell pages can reload
/// when they become visible again.
///
/// [StatefulShellRoute.indexedStack] keeps every tab mounted, so screens only
/// run [State.initState] once. Listeners call their existing load methods when
/// [select] fires for their index.
class ShellTabController extends ChangeNotifier {
  ShellTabController._();

  static final ShellTabController instance = ShellTabController._();

  int _index = 0;

  int get index => _index;

  /// Sets the index without notifying (initial shell mount).
  void sync(int index) {
    _index = index;
  }

  /// Marks [index] as active and notifies listeners so that tab can refresh.
  /// Always notifies, including re-taps of the current tab.
  void select(int index) {
    _index = index;
    notifyListeners();
  }

  /// Clears selection state when the shell is torn down (e.g. sign-out).
  void reset() {
    _index = 0;
  }
}
