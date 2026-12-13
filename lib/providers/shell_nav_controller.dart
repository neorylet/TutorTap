import 'package:flutter/foundation.dart';

/// Lets a pushed screen ask the visible shell to switch tabs.
///
/// The shells are the root route's content (see AuthGate), so there is no
/// named route that selects a tab. A screen calls [go] before popping back
/// to the root; the shell picks the request up via [take] on its next build.
class ShellNavController extends ChangeNotifier {
  int? _pendingTab;
  bool _disposed = false;

  /// Requests that the shell show [tab]. The shell clamps it to its page count.
  void go(int tab) {
    _pendingTab = tab;
    _notify();
  }

  /// Returns the pending tab request and clears it, or null when none.
  int? take() {
    final int? tab = _pendingTab;
    _pendingTab = null;
    return tab;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
