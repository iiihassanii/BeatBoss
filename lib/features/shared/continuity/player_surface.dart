import 'package:flutter/material.dart';

import '../../player/player_bar.dart';

/// The mini player every pushed surface carries.
///
/// Tabs get the bar from the shell. A route pushed above the shell has to
/// carry it itself, otherwise the journey Home → playlist → mini player →
/// Now Playing breaks at the route boundary. It is the same widget, so the
/// per-theme mini designs, swipe gestures and expanded player stay in step
/// with the tabs. With no track it renders nothing.
const Widget persistentPlayerBar = PlayerBar(avoidBottomInset: true);

/// A pushed surface that keeps the mini player under its content, for pages
/// that would otherwise build their own bare [Scaffold].
class PlayerSurfaceScaffold extends StatelessWidget {
  const PlayerSurfaceScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.backgroundColor,
    this.extendBodyBehindAppBar = false,
    this.floatingActionButton,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Color? backgroundColor;
  final bool extendBodyBehindAppBar;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: appBar,
        backgroundColor: backgroundColor,
        extendBodyBehindAppBar: extendBodyBehindAppBar,
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: persistentPlayerBar,
      );
}
