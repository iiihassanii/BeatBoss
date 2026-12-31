import 'dart:async';

import 'package:beatboss/core/services/transfer_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

/// A transfer whose completion the test controls.
class _Gate {
  final Completer<String> completer = Completer<String>();
  Future<String> get future => completer.future;
  void finish([String value = 'ok']) => completer.complete(value);
  void fail([Object error = 'boom']) => completer.completeError(error);
}

void main() {
  group('priority order', () {
    test('foreground runs before batch, which runs before background', () async {
      final scheduler = TransferScheduler(maxConcurrent: 1);
      final order = <String>[];
      final first = _Gate();
      final started = <String>[];

      // Occupy the single slot so everything else has to queue.
      final holder = scheduler.run(
        id: 'holder',
        priority: TransferPriority.foreground,
        task: () {
          started.add('holder');
          return first.future;
        },
      );

      scheduler.run(
        id: 'background',
        priority: TransferPriority.background,
        task: () async {
          started.add('background');
          order.add('background');
          return 'bg';
        },
      );
      scheduler.run(
        id: 'batch',
        priority: TransferPriority.batch,
        task: () async {
          started.add('batch');
          order.add('batch');
          return 'batch';
        },
      );
      scheduler.run(
        id: 'foreground',
        priority: TransferPriority.foreground,
        task: () async {
          started.add('foreground');
          order.add('foreground');
          return 'fg';
        },
      );

      expect(started, ['holder']);
      expect(scheduler.queuedIds, ['foreground', 'batch', 'background']);

      first.finish();
      await holder;
      await scheduler.idle;

      expect(order, ['foreground', 'batch', 'background']);
    });

    test('the same priority keeps request order', () async {
      final scheduler = TransferScheduler(maxConcurrent: 1);
      final gate = _Gate();
      final holder = scheduler.run(
        id: 'holder',
        priority: TransferPriority.foreground,
        task: () => gate.future,
      );
      for (final id in ['a', 'b', 'c']) {
        scheduler.run(
          id: id,
          priority: TransferPriority.batch,
          task: () async => id,
        );
      }
      expect(scheduler.queuedIds, ['a', 'b', 'c']);
      gate.finish();
      await holder;
      await scheduler.idle;
    });
  });

  group('concurrency', () {
    test('never runs more than the limit at once', () async {
      final scheduler = TransferScheduler(maxConcurrent: 2);
      final gates = {for (final id in ['a', 'b', 'c', 'd']) id: _Gate()};
      var peak = 0;

      for (final entry in gates.entries) {
        scheduler.run(
          id: entry.key,
          priority: TransferPriority.batch,
          task: () {
            if (scheduler.runningCount > peak) peak = scheduler.runningCount;
            return entry.value.future;
          },
        );
      }

      expect(scheduler.runningCount, 2);
      expect(scheduler.queuedCount, 2);

      gates['a']!.finish();
      await Future<void>.delayed(Duration.zero);
      expect(scheduler.runningCount, 2, reason: 'a slot was refilled');

      gates['b']!.finish();
      gates['c']!.finish();
      gates['d']!.finish();
      await scheduler.idle;
      expect(peak, 2);
      expect(scheduler.runningCount, 0);
    });

    test('raising the limit starts waiting work', () async {
      final scheduler = TransferScheduler(maxConcurrent: 1);
      final gates = {for (final id in ['a', 'b']) id: _Gate()};
      for (final entry in gates.entries) {
        scheduler.run(
          id: entry.key,
          priority: TransferPriority.batch,
          task: () => entry.value.future,
        );
      }
      expect(scheduler.queuedCount, 1);
      scheduler.maxConcurrent = 2;
      expect(scheduler.queuedCount, 0);
      gates['a']!.finish();
      gates['b']!.finish();
      await scheduler.idle;
    });
  });

  group('deduplication', () {
    test('asking twice for a queued transfer does not queue it twice', () async {
      final scheduler = TransferScheduler(maxConcurrent: 1);
      final gate = _Gate();
      final holder =
          scheduler.run(id: 'holder', priority: TransferPriority.batch, task: () => gate.future);
      var runs = 0;
      final one = scheduler.run(
        id: 'same',
        priority: TransferPriority.batch,
        task: () async {
          runs++;
          return 'first';
        },
      );
      final two = scheduler.run(
        id: 'same',
        priority: TransferPriority.foreground,
        task: () async {
          runs++;
          return 'second';
        },
      );
      expect(scheduler.queuedCount, 1);
      expect(scheduler.priorityOf('same'), TransferPriority.foreground,
          reason: 'the higher priority takes effect');

      gate.finish();
      await holder;
      expect(await one, 'first');
      expect(await two, 'first');
      expect(runs, 1);
    });

    test('a second caller waits on the running transfer', () async {
      final scheduler = TransferScheduler(maxConcurrent: 1);
      final gate = _Gate();
      final one = scheduler.run(
        id: 'same',
        priority: TransferPriority.foreground,
        task: () => gate.future,
      );
      final two = scheduler.run(
        id: 'same',
        priority: TransferPriority.foreground,
        task: () async => 'second',
      );
      gate.finish('first');
      expect(await one, 'first');
      expect(await two, 'first');
    });
  });

  group('promote and cancel', () {
    test('promote moves a waiting transfer to the front of its class', () async {
      final scheduler = TransferScheduler(maxConcurrent: 1);
      final gate = _Gate();
      final holder =
          scheduler.run(id: 'holder', priority: TransferPriority.batch, task: () => gate.future);
      for (final id in ['a', 'b', 'c']) {
        scheduler.run(id: id, priority: TransferPriority.batch, task: () async => id);
      }
      expect(scheduler.promote('c'), isTrue);
      expect(scheduler.queuedIds, ['c', 'a', 'b']);
      gate.finish();
      await holder;
      await scheduler.idle;
    });

    test('promote refuses a running transfer', () async {
      final scheduler = TransferScheduler(maxConcurrent: 1);
      final gate = _Gate();
      scheduler.run(id: 'running', priority: TransferPriority.batch, task: () => gate.future);
      expect(scheduler.promote('running'), isFalse);
      expect(scheduler.promote('unknown'), isFalse);
      gate.finish();
      await scheduler.idle;
    });

    test('cancelling a waiting transfer completes it with an error', () async {
      final scheduler = TransferScheduler(maxConcurrent: 1);
      final gate = _Gate();
      final holder =
          scheduler.run(id: 'holder', priority: TransferPriority.batch, task: () => gate.future);
      final queued = scheduler.run(
        id: 'queued',
        priority: TransferPriority.batch,
        task: () async => 'never',
      );
      expect(scheduler.cancelQueued('queued'), isTrue);
      await expectLater(queued, throwsA(isA<StateError>()));
      expect(scheduler.cancelQueued('queued'), isFalse);
      gate.finish();
      await holder;
      await scheduler.idle;
    });
  });

  group('retry budget', () {
    test('allows three attempts and stops', () {
      final budget = TransferRetryBudget();
      expect(budget.canRetry('t'), isTrue);
      for (var i = 0; i < 3; i++) {
        budget.started('t');
      }
      expect(budget.attempts('t'), 3);
      expect(budget.remaining('t'), 0);
      expect(budget.canRetry('t'), isFalse);
    });

    test('success resets the budget for a later failure', () {
      final budget = TransferRetryBudget();
      budget.started('t');
      budget.started('t');
      expect(budget.remaining('t'), 1);
      budget.succeeded('t');
      expect(budget.remaining('t'), 3);
    });

    test('budgets are per track', () {
      final budget = TransferRetryBudget();
      budget.started('a');
      budget.started('a');
      budget.started('a');
      expect(budget.canRetry('a'), isFalse);
      expect(budget.canRetry('b'), isTrue);
    });
  });

  group('errors', () {
    test('a failed task reaches the caller and frees its slot', () async {
      final scheduler = TransferScheduler(maxConcurrent: 1);
      final failing = scheduler.run(
        id: 'bad',
        priority: TransferPriority.foreground,
        task: () async => throw StateError('no source'),
      );
      await expectLater(failing, throwsA(isA<StateError>()));
      await Future<void>.delayed(Duration.zero);
      expect(scheduler.runningCount, 0);
      final next = await scheduler.run(
        id: 'good',
        priority: TransferPriority.background,
        task: () async => 'ok',
      );
      expect(next, 'ok');
    });
  });
}
