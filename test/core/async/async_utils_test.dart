import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/async/throttler.dart';
import 'package:trading_app/core/async/tick_batcher.dart';

void main() {
  group('TickBatcher', () {
    test('coalesces updates into one batch per window, latest value wins', () {
      fakeAsync((async) {
        final batcher = TickBatcher<String, int>();
        final batches = <Map<String, int>>[];
        batcher.batches.listen(batches.add);

        batcher
          ..add('A', 1)
          ..add('B', 1)
          ..add('A', 2);
        async.elapse(const Duration(milliseconds: 15));
        expect(batches, isEmpty);

        async.elapse(const Duration(milliseconds: 1));
        expect(batches, [
          {'A': 2, 'B': 1},
        ]);

        batcher.add('C', 3);
        async.elapse(const Duration(milliseconds: 16));
        expect(batches.last, {'C': 3});
        expect(batches, hasLength(2));
      });
    });

    test('100 updates/second produce at most ~60 batches/second', () {
      fakeAsync((async) {
        final batcher = TickBatcher<int, int>();
        var count = 0;
        batcher.batches.listen((_) => count++);
        for (var i = 0; i < 100; i++) {
          batcher.add(i % 10, i);
          async.elapse(const Duration(milliseconds: 10));
        }
        async.flushTimers();
        expect(count, lessThanOrEqualTo(63));
        expect(count, greaterThan(0));
      });
    });

    test('flush emits immediately and dispose stops output', () async {
      final batcher = TickBatcher<String, int>();
      final batches = <Map<String, int>>[];
      batcher.batches.listen(batches.add);
      batcher
        ..add('A', 1)
        ..flush();
      await Future<void>.delayed(Duration.zero);
      expect(batches, [
        {'A': 1},
      ]);
      await batcher.dispose();
      batcher.add('B', 2);
      expect(batches, hasLength(1));
    });
  });

  group('Throttler', () {
    test('runs first call immediately and collapses the rest', () {
      fakeAsync((async) {
        final throttler = Throttler(const Duration(seconds: 2));
        final calls = <int>[];
        throttler.run(() => calls.add(1));
        expect(calls, [1]);

        throttler
          ..run(() => calls.add(2))
          ..run(() => calls.add(3));
        expect(calls, [1]);

        async.elapse(const Duration(seconds: 2));
        expect(calls, [1, 3]);

        async.elapse(const Duration(seconds: 2));
        expect(calls, [1, 3]);
      });
    });

    test('flush runs the pending action right away', () {
      fakeAsync((async) {
        final throttler = Throttler(const Duration(seconds: 2));
        final calls = <int>[];
        throttler
          ..run(() => calls.add(1))
          ..run(() => calls.add(2))
          ..flush();
        expect(calls, [1, 2]);
        expect(throttler.isCoolingDown, isFalse);
      });
    });
  });

  group('SerialLock', () {
    test('runs actions one at a time in order', () async {
      final lock = SerialLock();
      final log = <String>[];

      Future<void> task(String name, int ms) => lock.synchronized(() async {
        log.add('start $name');
        await Future<void>.delayed(Duration(milliseconds: ms));
        log.add('end $name');
      });

      await Future.wait([task('a', 20), task('b', 1)]);
      expect(log, ['start a', 'end a', 'start b', 'end b']);
    });

    test('keeps working after an action throws', () async {
      final lock = SerialLock();
      await expectLater(
        lock.synchronized<void>(() async => throw StateError('boom')),
        throwsStateError,
      );
      expect(await lock.synchronized(() async => 42), 42);
    });
  });
}
