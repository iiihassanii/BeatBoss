import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/liquid_theme.dart';

class AppIconPicker extends StatefulWidget {
  const AppIconPicker({super.key, required this.liquid});

  final bool liquid;
  static const channel = MethodChannel('com.beatboss.app/icons');
  static const _icons = <({String? id, String label})>[
    (id: null, label: 'Classic'),
    (id: 'AppIconDragonfruit', label: 'Pink'),
    (id: 'AppIconGlacier', label: 'Blue'),
    (id: 'AppIconUltraviolet', label: 'Purple'),
    (id: 'AppIconAfterhours', label: 'Black Gradient'),
    (id: 'AppIconCream', label: 'Cream'),
    (id: 'AppIconJade', label: 'Green Teal'),
    (id: 'AppIconOrange', label: 'Orange'),
    (id: 'AppIconCyanBlue', label: 'Cyan Blue'),
    (id: 'AppIconIndigoPink', label: 'Indigo Pink'),
  ];

  @override
  State<AppIconPicker> createState() => _AppIconPickerState();
}

class _AppIconPickerState extends State<AppIconPicker>
    with WidgetsBindingObserver {
  bool? _supported;
  bool _changing = false;
  String? _active;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_changing) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final status =
          await AppIconPicker.channel.invokeMapMethod<String, dynamic>('state');
      if (!mounted) return;
      setState(() {
        _supported = status?['supported'] == true;
        _active = status?['active'] as String?;
      });
    } catch (_) {
      if (mounted) setState(() => _supported = false);
    }
  }

  Future<void> _select(String? id) async {
    if (_changing || _supported != true || _active == id) return;
    setState(() {
      _changing = true;
      _error = null;
    });
    try {
      await AppIconPicker.channel.invokeMethod<void>('set', id);
      await _refresh();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not change the app icon. Try again.');
      }
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
          child: Text(
            'Choose the BeatBoss icon shown on your Home Screen. You can switch back to Classic anytime.',
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35),
          ),
        ),
        if (_supported == null)
          const LinearProgressIndicator()
        else if (_supported == false)
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Text('This installation does not support alternate icons.'),
          ),
        if (_error != null)
          Semantics(
              liveRegion: true,
              child: Text(_error!, style: TextStyle(color: scheme.error))),
        LayoutBuilder(builder: (context, constraints) {
          final cols = constraints.maxWidth >= 600
              ? 5
              : (constraints.maxWidth >= 328 ? 3 : 2);
          final width = (constraints.maxWidth - (cols - 1) * 10) / cols;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final icon in AppIconPicker._icons)
                SizedBox(
                  width: width,
                  child: _tile(context, icon.id, icon.label),
                ),
            ],
          );
        }),
      ],
    );
  }

  Widget _tile(BuildContext context, String? id, String label) {
    final selected = _supported == true && id == _active;
    final canSelect = _supported == true && !_changing && !selected;
    final scheme = Theme.of(context).colorScheme;
    final file = id == null
        ? 'AppIcon.appiconset/Icon-App-1024x1024@1x.png'
        : '$id.appiconset/BeatBoss-${id.substring('AppIcon'.length)}.png';
    final border = BorderRadius.circular(20);
    final card = Semantics(
      selected: selected,
      button: true,
      enabled: canSelect,
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: .13)
            : Colors.transparent,
        borderRadius: border,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canSelect ? () => _select(id) : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset('ios/Runner/Assets.xcassets/$file',
                          width: 62, height: 62, cacheWidth: 186),
                    ),
                    if (selected)
                      Positioned(
                        right: -4,
                        bottom: -3,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                              color: scheme.surface, shape: BoxShape.circle),
                          child: Icon(CupertinoIcons.checkmark_circle_fill,
                              color: scheme.primary, size: 20),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
    return widget.liquid
        ? LiquidGlassTheme.glassSurface(radius: 20, child: card)
        : Material(
            color: scheme.surfaceContainer, borderRadius: border, child: card);
  }
}
