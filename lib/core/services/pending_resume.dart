/// One-shot position for a restored queue, before a native source is open.
/// An explicit queue request invalidates it, even for the same track ID.
class PendingResume {
  String? _id;
  Duration? _position;
  Duration _duration = Duration.zero;

  Duration? get position => _position;
  Duration get duration => _duration;

  void restore(String id, Duration position, Duration duration) {
    _id = id;
    _position = position;
    _duration = duration;
  }

  void select(String id, {required bool hasSource}) {
    if (hasSource || id != _id) clear();
  }

  Duration? take(String id) {
    if (id != _id) return null;
    final value = _position;
    clear();
    return value;
  }

  void clear() {
    _id = null;
    _position = null;
    _duration = Duration.zero;
  }
}
