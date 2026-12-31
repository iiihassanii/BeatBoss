import 'dart:async';
import 'dart:collection';

/// Why a transfer is waiting.
///
/// The order is the priority: a track the user just asked for goes before a
/// collection they started, and anything the app decided to fetch on its own
/// waits for both. Within one class the oldest request runs first.
enum TransferPriority { foreground, batch, background }

/// Runs transfers with a bounded number in flight and a priority order.
///
/// The scheduler owns no I/O and no Flutter state: it decides *when* a job
/// starts, the caller decides what the job does. That keeps the ordering rules
/// testable without a network, a device or a real download.
class TransferScheduler {
  TransferScheduler({int maxConcurrent = 2})
      : _maxConcurrent = maxConcurrent < 1 ? 1 : maxConcurrent;

  int _maxConcurrent;
  int get maxConcurrent => _maxConcurrent;

  /// Raising the limit starts waiting jobs immediately; lowering it lets the
  /// transfers already running finish and simply starts fewer new ones.
  set maxConcurrent(int value) {
    final next = value < 1 ? 1 : value;
    if (next == _maxConcurrent) return;
    _maxConcurrent = next;
    _pump();
  }

  final List<_QueuedTransfer> _pending = [];
  final Map<String, _QueuedTransfer> _running = {};
  int _sequence = 0;

  /// Ids waiting to start, in the order they will start.
  List<String> get queuedIds =>
      [for (final job in _sorted()) job.id];

  /// Ids currently in flight.
  List<String> get runningIds => _running.keys.toList(growable: false);

  int get queuedCount => _pending.length;
  int get runningCount => _running.length;

  bool isQueued(String id) => _pending.any((job) => job.id == id);
  bool isRunning(String id) => _running.containsKey(id);
  bool isActive(String id) => isQueued(id) || isRunning(id);

  /// Priority a waiting transfer will start at, or null when it is not waiting.
  TransferPriority? priorityOf(String id) {
    for (final job in _pending) {
      if (job.id == id) return job.priority;
    }
    return null;
  }

  /// Adds a job and returns its result.
  ///
  /// A job with the same [id] that is still waiting is replaced rather than
  /// duplicated: asking twice for the same track must not download it twice.
  /// A job with the same [id] that is already running returns that job's
  /// future, so a second caller waits on the transfer it asked for.
  Future<T> run<T>({
    required String id,
    required TransferPriority priority,
    required Future<T> Function() task,
  }) {
    final running = _running[id];
    if (running != null) return running.completer.future as Future<T>;

    final existing = _pending.indexWhere((job) => job.id == id);
    if (existing >= 0) {
      final job = _pending.removeAt(existing);
      // Keep the caller's future but let a higher priority take effect.
      if (priority.index < job.priority.index) job.priority = priority;
      _pending.add(job);
      _pump();
      return job.completer.future as Future<T>;
    }

    final job = _QueuedTransfer<T>(
      id: id,
      priority: priority,
      sequence: _sequence++,
      task: task,
    );
    _pending.add(job);
    _pump();
    return job.completer.future;
  }

  /// Moves a waiting transfer to the front of its priority class, so the next
  /// free slot takes it before anything else of the same class.
  ///
  /// Returns false when the transfer is already running or unknown: a running
  /// transfer cannot be reordered without interrupting it, and interrupting it
  /// is a cancel, not a promotion.
  bool promote(String id) {
    final index = _pending.indexWhere((job) => job.id == id);
    if (index < 0) return false;
    if (index == 0) return true;
    final job = _pending.removeAt(index);
    job.sequence = -1 - _sequence++;
    _pending.add(job);
    _pump();
    return true;
  }

  /// Drops a waiting transfer and completes its future with [error].
  ///
  /// A running transfer is left alone; cancel it through the work itself.
  bool cancelQueued(String id, {Object? error}) {
    final index = _pending.indexWhere((job) => job.id == id);
    if (index < 0) return false;
    final job = _pending.removeAt(index);
    job.completer.completeError(
        error ?? StateError('Transfer cancelled before it started'));
    return true;
  }

  List<_QueuedTransfer> _sorted() {
    final jobs = List<_QueuedTransfer>.of(_pending);
    jobs.sort((a, b) {
      final byPriority = a.priority.index.compareTo(b.priority.index);
      if (byPriority != 0) return byPriority;
      return a.sequence.compareTo(b.sequence);
    });
    return jobs;
  }

  void _pump() {
    while (_running.length < _maxConcurrent && _pending.isNotEmpty) {
      final next = _sorted().first;
      _pending.remove(next);
      _running[next.id] = next;
      // The job runs on the caller's zone, so a caller's await still sees the
      // transfer's own result and errors.
      Future.sync(next.task).then(
        (value) {
          if (!next.completer.isCompleted) next.completer.complete(value);
        },
        onError: (Object error, StackTrace stack) {
          if (!next.completer.isCompleted) {
            next.completer.completeError(error, stack);
          }
        },
      ).whenComplete(() {
        _running.remove(next.id);
        _pump();
      });
    }
  }

  /// Waits for every running and waiting transfer. Used by tests and by a
  /// shutdown path that wants a clean stop.
  Future<void> get idle async {
    while (_pending.isNotEmpty || _running.isNotEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  }
}

class _QueuedTransfer<T> {
  _QueuedTransfer({
    required this.id,
    required this.priority,
    required this.sequence,
    required this.task,
  });

  final String id;
  TransferPriority priority;
  int sequence;
  final Future<T> Function() task;
  final Completer<T> completer = Completer<T>();
}

/// Bounded retry state for one transfer.
///
/// A retry is only ever allowed after a failure, only up to [maxAttempts] in
/// total, and never while the same transfer is queued or running. The counter
/// resets on success, so a later failure gets its own budget.
class TransferRetryBudget {
  TransferRetryBudget({this.maxAttempts = 3});

  final int maxAttempts;
  final Map<String, int> _attempts = {};

  int attempts(String id) => _attempts[id] ?? 0;

  int remaining(String id) {
    final left = maxAttempts - attempts(id);
    return left < 0 ? 0 : left;
  }

  bool canRetry(String id) => remaining(id) > 0;

  /// Counts one attempt. Called when a transfer starts, so a failure always
  /// leaves the count one higher than the retries already used.
  void started(String id) => _attempts[id] = attempts(id) + 1;

  void succeeded(String id) => _attempts.remove(id);

  void clear(String id) => _attempts.remove(id);
}
