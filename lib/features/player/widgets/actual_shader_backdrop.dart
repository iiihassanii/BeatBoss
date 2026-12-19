import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/utils/platform_helper.dart';
import 'particle_orb_visualizer.dart';

const _shaderAsset = 'assets/beatboss_shader_host.html';

/// Renders the actual licensed WebGL shaders from a bundled, offline page on
/// iOS. Keeps the app's Flutter gradient on devices without WebGL support.
class ActualShaderBackdrop extends StatelessWidget {
  const ActualShaderBackdrop(
      {super.key,
      required this.scheme,
      required this.style,
      required this.strength,
      required this.coverColors});

  final ColorScheme scheme;
  final VisualizerBackdropStyle style;
  final double strength;
  final bool coverColors;

  @override
  Widget build(BuildContext context) {
    if (!PlatformHelper.isIOS || style == VisualizerBackdropStyle.cover) {
      return VisualizerArtworkBackdrop(
        scheme: scheme,
        style: style,
        strength: strength,
        coverColors: coverColors,
      );
    }
    return _OfflineShader(
      scheme: scheme,
      style: style,
      strength: strength,
      coverColors: coverColors,
    );
  }
}

class _OfflineShader extends StatefulWidget {
  const _OfflineShader(
      {required this.scheme,
      required this.style,
      required this.strength,
      required this.coverColors});
  final ColorScheme scheme;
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
          if (!_shaderReady) setState(() => _shaderReady = true);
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
  }

  @override
  void didUpdateWidget(_OfflineShader oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_sendState());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    unawaited(_sendState());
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
    final hsl = HSLColor.fromColor(color);
    final amount = widget.strength.clamp(0.0, 1.0);
    final sat = hsl.saturation < 0.08
        ? hsl.saturation
        : hsl.saturation * (0.76 + 0.24 * amount) +
            (1.0 - hsl.saturation) * amount * 0.82;
    final value = hsl.withSaturation(sat.clamp(0.0, 1.0)).toColor().toARGB32();
    return '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Stack(fit: StackFit.expand, children: [
          if (!_shaderReady)
            VisualizerArtworkBackdrop(
              scheme: widget.scheme,
              style: widget.style,
              strength: widget.strength,
              coverColors: widget.coverColors,
            ),
          if (!_failed && _controller != null)
            WebViewWidget(controller: _controller!),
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
