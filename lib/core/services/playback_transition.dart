import 'dart:math' as math;

/// Use the same provider headers for compatible ordinary media requests,
/// whether playing directly or pre-opening the next track. libmpv encodes
/// these in a delimiter-separated property.
Map<String, String> playbackMediaHeaders(Map<String, String>? provider) {
  final result = <String, String>{'User-Agent': 'BeatBoss/1.0 (Flutter)'};
  if (provider != null) {
    for (final entry in provider.entries) {
      if (!RegExp(r'^[A-Za-z0-9!#$%&\x27*+.^_`|~-]+$').hasMatch(entry.key))
        continue;
      final value = entry.value.replaceAll(RegExp(r'[\r\n,\x00]'), '');
      if (entry.key.toLowerCase() == 'user-agent') {
        if (value.trim().isNotEmpty) result['User-Agent'] = value;
      } else {
        result[entry.key] = value;
      }
    }
  }
  return result;
}

({double outgoing, double incoming}) crossfadeGains(double progress,
    {required bool smartMix}) {
  final t = progress.clamp(0.0, 1.0);
  if (t == 0) return (outgoing: 1, incoming: 0);
  if (t == 1) return (outgoing: 0, incoming: 1);
  final eased = smartMix ? t * t * (3 - 2 * t) : t;
  return (
    outgoing: math.cos(eased * math.pi / 2),
    incoming: math.sin(eased * math.pi / 2)
  );
}
