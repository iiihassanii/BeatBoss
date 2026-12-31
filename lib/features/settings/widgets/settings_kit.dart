import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// The shared look for the settings surfaces: uppercase section labels,
/// grouped rounded cards, coloured icon tiles, and rows that show their current
/// value before a chevron.
///
/// These are presentation only. Every option, page and stored value stays where
/// it already is; a page swaps its hand-built rows for these widgets one group
/// at a time, and the theme supplies the colours, radius and type so the kit
/// follows each of the thirteen identities.
class SettingsSectionHeader extends StatelessWidget {
  const SettingsSectionHeader(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 22, 8, 8),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: scheme.onSurface.withValues(alpha: .55),
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

/// One rounded card holding a run of rows, with a hairline between them.
class SettingsGroupCard extends StatelessWidget {
  const SettingsGroupCard({super.key, required this.children, this.padding});

  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(Divider(
          height: 1,
          thickness: 1,
          indent: 16,
          endIndent: 16,
          color: (dark ? Colors.white : Colors.black).withValues(alpha: .07),
        ));
      }
      rows.add(children[i]);
    }
    return Padding(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: AppTheme.cardBackground(dark),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Column(mainAxisSize: MainAxisSize.min, children: rows),
      ),
    );
  }
}

/// The coloured rounded square that identifies a row at a glance. The glyph is
/// decorative: the row's own label is what a screen reader announces.
class SettingsIconTile extends StatelessWidget {
  const SettingsIconTile(this.icon, {super.key, required this.color, this.size = 30});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(size * .28),
        ),
        child: Icon(icon, size: size * .6, color: Colors.white),
      ),
    );
  }
}

/// A settings row: optional icon tile, label, optional current value, chevron.
///
/// [value] is the setting's current state in words, so the hub answers "what is
/// it set to" without opening the page. [onTap] is required for a row that
/// navigates; a row with no [onTap] is a plain label and announces itself as
/// text, not as a button.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.label,
    this.value,
    this.icon,
    this.iconColor,
    this.onTap,
    this.trailing,
    this.subtitle,
    this.stretchValue = false,
  });

  final String label;
  final String? value;
  final IconData? icon;
  final Color? iconColor;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? subtitle;

  /// Keeps the value on the row's trailing edge even when it is short. A row
  /// with a chevron reads fine without it, because the chevron anchors the
  /// edge; a plain label/value row does not.
  final bool stretchValue;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: .6);
    final row = Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          if (icon != null) ...[
            SettingsIconTile(icon!, color: iconColor ?? scheme.primary),
            const SizedBox(width: 12),
          ],
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!,
                      style: TextStyle(fontSize: 12.5, color: muted)),
                ],
              ],
            ),
          ),
          if (value != null && value!.isNotEmpty) ...[
            const SizedBox(width: 10),
            if (stretchValue)
              Expanded(
                flex: 2,
                child: Text(
                  value!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 14, color: muted),
                ),
              )
            else
              Flexible(
                flex: 2,
                child: Text(
                  value!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 14, color: muted),
                ),
              ),
          ],
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ] else if (onTap != null) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 22, color: muted),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: value == null || value!.isEmpty ? label : '$label, $value',
      excludeSemantics: true,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

/// A row that carries a switch, laid out like [SettingsRow] so a toggle sits on
/// the same baseline as the rows around it.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    this.iconColor,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return SettingsRow(
      label: label,
      subtitle: subtitle,
      icon: icon,
      iconColor: iconColor,
      trailing: Switch(value: value, onChanged: onChanged),
      onTap: onChanged == null ? null : () => onChanged!(!value),
    );
  }
}

/// A slider inside a settings card: the label and its current reading share a
/// line, and the control sits underneath at the same inset as the other rows so
/// a page reads as one column rather than mixed list styles.
class SettingsSliderRow extends StatelessWidget {
  const SettingsSliderRow({
    super.key,
    required this.label,
    required this.reading,
    required this.child,
    this.icon,
    this.iconColor,
  });

  final String label;
  final String reading;
  final Widget child;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: .6);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                SettingsIconTile(icon!, color: iconColor ?? scheme.primary),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 15.5, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 10),
              Text(reading, style: TextStyle(fontSize: 14, color: muted)),
            ],
          ),
          const SizedBox(height: 2),
          child,
        ],
      ),
    );
  }
}
