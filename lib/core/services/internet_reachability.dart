import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

/// Keeps the normal Home shelf until we have evidence that the device is
/// offline. An active Wi-Fi interface is not proof of internet access.
class InternetReachability extends ChangeNotifier with WidgetsBindingObserver {
  InternetReachability({
    required Stream<bool> pathChanges,
    required Future<bool> Function() checkPath,
    required Future<bool> Function() probe,
    Duration interval = const Duration(seconds: 25),
  })  : _pathChanges = pathChanges,
        _checkPath = checkPath,
        _probe = probe,
        _interval = interval {
    if (!kIsWeb) {
      WidgetsBinding.instance.addObserver(this);
      _resume();
    }
  }

  factory InternetReachability.device() {
    final connectivity = Connectivity();
    bool hasPath(List<ConnectivityResult> results) =>
        results.any((item) => item != ConnectivityResult.none);
    return InternetReachability(
      pathChanges: connectivity.onConnectivityChanged.map(hasPath),
      checkPath: () async => hasPath(await connectivity.checkConnectivity()),
      probe: _probeInternet,
    );
  }

  final Stream<bool> _pathChanges;
  final Future<bool> Function() _checkPath;
  final Future<bool> Function() _probe;
  final Duration _interval;
  Timer? _timer;
  StreamSubscription<bool>? _subscription;
  bool _offline = false;
  bool get offline => _offline;
  bool _active = false;
  int _version = 0;

  static Future<bool> _probeInternet() async {
    final client = http.Client();
    Future<bool> check(Uri uri, bool Function(http.Response) accept) async {
      try {
        final request = http.Request('GET', uri)
          ..followRedirects = false
          ..headers['Cache-Control'] = 'no-cache';
        final response = await client
            .send(request)
            .then(http.Response.fromStream)
            .timeout(const Duration(seconds: 4));
        return accept(response);
      } catch (_) {
        return false;
      }
    }

    try {
      // Use two independent, anonymous captive-network endpoints. No account,
      // app data, song metadata, source settings or credentials are sent.
      if (await check(
        Uri.https('captive.apple.com', '/hotspot-detect.html'),
        (response) =>
            response.statusCode == 200 &&
            response.body.contains('<BODY>Success</BODY>'),
      )) {
        return true;
      }
      return await check(
        Uri.https('connectivitycheck.gstatic.com', '/generate_204'),
        (response) => response.statusCode == 204,
      );
    } finally {
      client.close();
    }
  }

  Future<void> _check({bool? reportedPath}) async {
    if (!_active) return;
    final version = ++_version;
    try {
      final path = reportedPath ?? await _checkPath();
      if (!_active || version != _version) return;
      final available = path && await _probe();
      if (!_active || version != _version || _offline == !available) return;
      _offline = !available;
      notifyListeners();
    } catch (_) {
      // Unsupported connectivity APIs do not announce a false offline state.
    }
  }

  void _resume() {
    if (_active) return;
    _active = true;
    _subscription = _pathChanges.listen(
      (hasPath) => unawaited(_check(reportedPath: hasPath)),
      onError: (Object _) {},
    );
    _timer = Timer.periodic(_interval, (_) => unawaited(_check()));
    unawaited(_check());
  }

  void _suspend() {
    _active = false;
    ++_version;
    _timer?.cancel();
    _timer = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _resume();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _suspend();
    }
  }

  @override
  void dispose() {
    if (!kIsWeb) WidgetsBinding.instance.removeObserver(this);
    _suspend();
    super.dispose();
  }
}
