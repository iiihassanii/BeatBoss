import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/services/artwork_palette_service.dart';
import '../../../core/utils/platform_helper.dart';
import 'audio_bend.dart';
import 'particle_orb_visualizer.dart';

const _shaderAsset = 'assets/beatboss_shader_host.html';

/// Renders the actual licensed WebGL shaders from a bundled, offline page on
/// iOS. Keeps the app's Flutter gradient on devices without WebGL support.
class ActualShaderBackdrop extends StatefulWidget {
  const ActualShaderBackdrop(
      {super.key,
      required this.scheme,
      this.imageUrl,
      this.audioBend,
      required this.style,
      required this.strength,
      required this.coverColors});

  final ColorScheme scheme;
  final String? imageUrl;
  final ValueListenable<double>? audioBend;
  final VisualizerBackdropStyle style;
  final double strength;
  final bool coverColors;

  @override
  State<ActualShaderBackdrop> createState() => _ActualShaderBackdropState();
}

class _ActualShaderBackdropState extends State<ActualShaderBackdrop> {
  List<Color>? _palette;
  bool _waitingForPalette = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _loadPalette();
  }

  @override
  void didUpdateWidget(ActualShaderBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.coverColors != widget.coverColors) {
      _loadPalette();
    }
  }

  void _loadPalette() {
    final generation = ++_generation;
    final url = widget.imageUrl;
    _palette = null;
    _waitingForPalette = false;
    if (!widget.coverColors || url == null || url.isEmpty) return;

    final service = context.read<ArtworkPaletteService>();
    _palette = service.cachedBackdropFor(url);
    if (_palette != null) return;

    _waitingForPalette = true;
    unawaited(service.backdropFor(url).then((palette) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _palette = palette;
        _waitingForPalette = false;
      });
    }));
  }

  @override
  Widget build(BuildContext context) {
    // Do not boot the shader with the preset colors while the cover palette
    // is still pending. That is a different configuration (and, for some
    // presets, even different geometry).
    if (_waitingForPalette) {
      return const ColoredBox(color: Color(0xFF141417));
    }
    final palette = widget.coverColors ? _palette : null;
    final scheme = !widget.coverColors
        ? widget.scheme
        : palette == null
            ? widget.scheme.copyWith(
                primary: const Color(0xFF444449),
                secondary: const Color(0xFF343439),
                tertiary: const Color(0xFF606066),
                surfaceTint: const Color(0xFF141417),
                primaryContainer: const Color(0xFF141417))
            : widget.scheme.copyWith(
                primary: palette[0],
                secondary: palette[1],
                tertiary: palette[2],
                primaryContainer: palette[3],
                surfaceTint: palette[3]);
    if (!PlatformHelper.isIOS ||
        widget.style == VisualizerBackdropStyle.cover) {
      return AudioBendSurface(
        signal: widget.audioBend,
        child: VisualizerArtworkBackdrop(
          scheme: scheme,
          style: widget.style,
          strength: widget.strength,
          coverColors: palette != null,
          faithfulCover: palette != null,
        ),
      );
    }
    return _OfflineShader(
      scheme: scheme,
      audioBend: widget.audioBend,
      style: widget.style,
      strength: widget.strength,
      coverColors: palette != null,
    );
  }
}

class _OfflineShader extends StatefulWidget {
  const _OfflineShader(
      {required this.scheme,
      required this.audioBend,
      required this.style,
      required this.strength,
      required this.coverColors});
  final ColorScheme scheme;
  final ValueListenable<double>? audioBend;
  final VisualizerBackdropStyle style;
  final double strength;
  final bool coverColors;

  @override
  State<_OfflineShader> createState() => _OfflineShaderState();
}

class _OfflineShaderState extends State<_OfflineShader>
    with WidgetsBindingObserver {
  WebViewController? _controller;
  Timer? _timeout;
  bool _pageReady = false;
  bool _shaderReady = false;
  bool _failed = false;
  bool _routeVisible = true;
  bool _reduced = false;
  bool _foreground = true;
  String? _lastPayload;
  final Stopwatch _motionClock = Stopwatch()..start();
  int _lastBendMs = -100;
  int? _lastBend;
  bool _sendingBend = false;

  Future<void> _sendBend() async {
    if (!_shaderReady || _failed || _sendingBend || !mounted) return;
    final raw = _routeVisible && _foreground && !_reduced
        ? (widget.audioBend?.value ?? 0.0)
        : 0.0;
    final bend = (raw.clamp(0.0, 1.0) * 64).round();
    final time = _motionClock.elapsedMilliseconds;
    if (bend == _lastBend || (bend != 0 && time - _lastBendMs < 54)) return;
    _lastBend = bend;
    _lastBendMs = time;
    _sendingBend = true;
    try {
      await _controller!
          .runJavaScript('window.BeatBossShader.bend(${bend / 64});');
    } catch (_) {
      _fallback();
    } finally {
      _sendingBend = false;
      if (mounted && (widget.audioBend?.value ?? 0) == 0 && bend != 0) {
        unawaited(_sendBend());
      }
    }
  }

  void _onBend() => unawaited(_sendBend());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.audioBend?.addListener(_onBend);
    _foreground = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setBackgroundColor(Colors.transparent);
      await controller.setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) {
          final uri = Uri.tryParse(request.url);
          return uri != null &&
                  uri.scheme == 'file' &&
                  uri.path.endsWith('/$_shaderAsset')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent;
        },
        onPageFinished: (_) {
          if (!mounted || _failed) return;
          _pageReady = true;
          unawaited(_sendState());
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame != false) _fallback();
        },
      ));
      await controller.addJavaScriptChannel('ShaderStatus',
          onMessageReceived: (event) {
        if (!mounted || _failed) return;
        if (event.message == 'ready') {
          _timeout?.cancel();
          if (!_shaderReady) {
            setState(() => _shaderReady = true);
            _onBend();
          }
        } else if (event.message == 'unsupported') {
          _fallback();
        }
      });
      if (!mounted) return;
      setState(() => _controller = controller);
      _timeout = Timer(const Duration(seconds: 8), _fallback);
      await controller.loadFlutterAsset(_shaderAsset);
    } catch (_) {
      _fallback();
    }
  }

  void _fallback() {
    if (!mounted || _failed) return;
    _timeout?.cancel();
    setState(() {
      _failed = true;
      _shaderReady = false;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeVisible = ModalRoute.isCurrentOf(context) ?? true;
    _reduced = MediaQuery.disableAnimationsOf(context);
    unawaited(_sendState());
    _onBend();
  }

  @override
  void didUpdateWidget(_OfflineShader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioBend != widget.audioBend) {
      oldWidget.audioBend?.removeListener(_onBend);
      widget.audioBend?.addListener(_onBend);
      _onBend();
    }
    unawaited(_sendState());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    unawaited(_sendState());
    _onBend();
  }

  Future<void> _sendState() async {
    if (!mounted || !_pageReady || _failed) return;
    final id = switch (widget.style) {
      VisualizerBackdropStyle.mesh => 'mesh-gradient',
      VisualizerBackdropStyle.grain => 'grain-gradient',
      VisualizerBackdropStyle.grainSunset => 'grain-sunset',
      VisualizerBackdropStyle.grainPastel => 'grain-pastel',
      VisualizerBackdropStyle.meshAurora => 'mesh-aurora',
      VisualizerBackdropStyle.meshCitrus => 'mesh-citrus',
      VisualizerBackdropStyle.orbit => 'dot-orbit',
      VisualizerBackdropStyle.grid => 'dot-grid',
      VisualizerBackdropStyle.smoke => 'smoke-ring',
      VisualizerBackdropStyle.radial => 'static-radial-gradient',
      VisualizerBackdropStyle.neuro => 'neuro-noise',
      VisualizerBackdropStyle.rays => 'god-rays',
      VisualizerBackdropStyle.pulse => 'pulsing-border',
      VisualizerBackdropStyle.panels => 'color-panels',
      VisualizerBackdropStyle.staticMesh => 'static-mesh-gradient',
      VisualizerBackdropStyle.staticMeshDusk => 'static-mesh-dusk',
      VisualizerBackdropStyle.radialEmber => 'radial-ember',
      VisualizerBackdropStyle.simplex => 'simplex-noise',
      VisualizerBackdropStyle.perlin => 'perlin-noise',
      _ => widget.style.name,
    };
    final payload = jsonEncode({
      'id': id,
      'playing': _routeVisible && _foreground && !_reduced,
      'colors': widget.coverColors
          ? [
              _coverHex(widget.scheme.primary),
              _coverHex(widget.scheme.secondary),
              _coverHex(widget.scheme.tertiary),
              _coverHex(widget.scheme.primaryContainer),
            ]
          : null,
    });
    if (_lastPayload == payload) return;
    _lastPayload = payload;
    try {
      await _controller!
          .runJavaScript('window.BeatBossShader.update($payload);');
    } catch (_) {
      _fallback();
    }
  }

  String _coverHex(Color color) {
    final strength = widget.strength.clamp(0.0, 1.0);
    final hsl = HSLColor.fromColor(color);
    final value = hsl
        .withLightness(hsl.lightness * (0.66 + 0.34 * strength))
        .toColor()
        .toARGB32();
    return '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.audioBend?.removeListener(_onBend);
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Stack(fit: StackFit.expand, children: [
          if (_failed)
            AudioBendSurface(
              signal: widget.audioBend,
              child: VisualizerArtworkBackdrop(
                scheme: widget.scheme,
                style: widget.style,
                strength: widget.strength,
                coverColors: widget.coverColors,
                faithfulCover: widget.coverColors,
              ),
            ),
          if (!_failed && _controller != null)
            WebViewWidget(controller: _controller!),
          // Keep a quiet loading surface until the configured canvas has
          // drawn, instead of briefly displaying a different renderer.
          if (!_failed && !_shaderReady)
            ColoredBox(
              color: widget.coverColors
                  ? widget.scheme.primaryContainer
                  : const Color(0xFF141417),
            ),
          if (_shaderReady)
            const DecoratedBox(
                decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x80090A0F),
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xB0090A0F)
                ],
                stops: [0, 0.18, 0.71, 1],
              ),
            )),
        ]),
      );
}
