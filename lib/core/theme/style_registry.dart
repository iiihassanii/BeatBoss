import 'app_theme.dart';

/// A surface a visual identity must provide before Settings offers it.
///
/// Registration and readiness are two different things. An [AppUiStyle] case
/// can exist while its identity is still being built: the case keeps every
/// switch in the app total and keeps stored profiles decodable, but the picker
/// only lets someone choose an identity whose required surfaces all exist, so a
/// half-built style can never become the active theme by accident.
enum StyleSurface {
  /// Colour roles, typography and shape for the identity itself.
  tokens,

  /// Home composition for the identity, not a recoloured shared tree.
  home,

  /// Expanded Now Playing surface with real transport and seek.
  player,

  /// Docked mini player and its entry into the expanded player.
  dock,
}

/// Which identities are finished enough to be chosen, and what each one is
/// still missing. Keep this in step with the workstream that owns the identity:
/// when its token file, Home view, player and dock land, remove its entry here.
abstract final class StyleRegistry {
  /// Identities still in progress. A style absent from this map is ready.
  static const Map<AppUiStyle, Set<StyleSurface>> inProgress = {};

  static Set<StyleSurface> missingSurfaces(AppUiStyle style) =>
      inProgress[style] ?? const {};

  /// True when every surface the picker depends on exists.
  static bool isSelectable(AppUiStyle style) => missingSurfaces(style).isEmpty;

  /// Identities the picker may apply, in registry order.
  static List<AppUiStyle> get selectable => [
        for (final style in AppUiStyle.values)
          if (isSelectable(style)) style
      ];

  /// The next selectable identity after [style], wrapping around. Used by the
  /// preview auto-cycle so it never lands on an unfinished identity.
  static AppUiStyle nextSelectable(AppUiStyle style) {
    final ready = selectable;
    if (ready.isEmpty) return style;
    final index = ready.indexOf(style);
    return ready[(index + 1) % ready.length];
  }
}
