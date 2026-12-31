import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/services/navigation_service.dart';
import '../beatboss_motion.dart' show MotionVisibility;

/// Keeps a tab's back handler bound only while that tab is on screen.
///
/// The shell keeps every tab alive and shows one at a time. A detail page
/// opened in Library used to keep answering the system back gesture after the
/// person had moved to Home, so back closed an invisible page instead of
/// leaving the tab. The handler now follows the tab: it binds when the tab is
/// shown, releases when the tab is hidden, and only ever releases a handler it
/// bound itself.
class TabBackScope extends StatefulWidget {
  const TabBackScope({super.key, required this.handler, required this.child});

  /// Null when the tab has nothing to go back to.
  final VoidCallback? handler;
  final Widget child;

  @override
  State<TabBackScope> createState() => _TabBackScopeState();
}

class _TabBackScopeState extends State<TabBackScope> {
  NavigationService? _nav;
  VoidCallback? _bound;
  bool _visible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = MotionVisibility.of(context);
    _nav = _navigation(context);
    _sync();
  }

  /// A tab can be built on its own, for example in a widget test, where the
  /// shell's navigation service is not in the tree. Back handling is optional
  /// there, so a missing service simply means no handler is bound.
  static NavigationService? _navigation(BuildContext context) {
    try {
      return context.read<NavigationService>();
    } catch (_) {
      return null;
    }
  }

  @override
  void didUpdateWidget(TabBackScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final nav = _nav;
    if (nav == null) return;
    final handler = widget.handler;
    if (_visible && handler != null) {
      if (_bound != handler) {
        nav.setBackHandler(handler);
        _bound = handler;
      }
      return;
    }
    _release();
  }

  void _release() {
    final nav = _nav;
    final bound = _bound;
    if (nav == null || bound == null) return;
    _bound = null;
    if (nav.onBack == bound) nav.clearBackHandler();
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
