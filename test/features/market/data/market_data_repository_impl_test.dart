import 'dart:convert';
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/features/market/data/datasources/ltp_local_data_source.dart';
import 'package:trading_app/features/market/data/repositories/feed_settings_repository_impl.dart';
import 'package:trading_app/features/market/data/repositories/market_data_repository_impl.dart';
import 'package:trading_app/features/market/domain/entities/feed_config.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/stock_catalog.dart';

void main() {
  late InMemoryKeyValueStore store;

  MarketDataRepositoryImpl build() => MarketDataRepositoryImpl(
    ltpStore: LtpLocalDataSource(store),
    clock: FixedClock(DateTime(2026, 12, 19, 10)),
    random: Random(11),
  );

  String ltpDoc(Map<String, int> prices, {int version = 1}) =>
      jsonEncode({'schemaVersion': version, 'ltp': prices});

  setUp(() => store = InMemoryKeyValueStore());

  group('start', () {
    test('restores valid persisted prices, keeps previous close', () {
      fakeAsync((async) {
        store.values[LtpLocalDataSource.storageKey] = ltpDoc({'TCS': 320115});
        final repo = build()..start();
        async.flushMicrotasks();

        final tcs = repo.quoteOf('TCS');
        expect(tcs.ltp, Money.parse('3201.15'));
        expect(tcs.prevClose, Money.parse('3215.80'));
        expect(repo.quoteOf('INFY').ltp, Money.parse('1568.45'));
        repo.pause();
      });
    });

    test('ignores off-grid or out-of-band prices', () {
      fakeAsync((async) {
        store.values[LtpLocalDataSource.storageKey] = ltpDoc({
          'TCS': 320113, // not a multiple of 5 paise
          'INFY': 999999995, // far outside the circuit band
        });
        final repo = build()..start();
        async.flushMicrotasks();
        expect(repo.quoteOf('TCS').ltp, Money.parse('3215.80'));
        expect(repo.quoteOf('INFY').ltp, Money.parse('1568.45'));
        repo.pause();
      });
    });

    test('corrupt or old-schema data falls back to base prices', () {
      for (final raw in [
        '{not json',
        ltpDoc({'TCS': 320115}, version: 99),
      ]) {
        fakeAsync((async) {
          store.values[LtpLocalDataSource.storageKey] = raw;
          final repo = build()..start();
          async.flushMicrotasks();
          expect(repo.quoteOf('TCS').ltp, Money.parse('3215.80'));
          repo.pause();
        });
      }
    });

    test('quoteOf throws for unknown symbols', () {
      expect(() => build().quoteOf('NOPE'), throwsArgumentError);
    });
  });

  group('ticks', () {
    test('update the snapshot and arrive as coalesced batches', () {
      fakeAsync((async) {
        final repo = build();
        final batches = <Map<String, Quote>>[];
        repo.quoteBatches.listen(batches.add);
        repo
          ..updateConfig(const FeedConfig(ticksPerSecondPerStock: 10))
          ..start();
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 1));

        final totalQuotes = batches.fold<int>(0, (n, b) => n + b.length);
        expect(batches.length, lessThanOrEqualTo(63));
        expect(totalQuotes, greaterThan(batches.length));
        for (final batch in batches) {
          for (final quote in batch.values) {
            expect(quote.sequence, greaterThan(0));
          }
        }
        // Latest batch values match the synchronous snapshot.
        async.elapse(const Duration(milliseconds: 20));
        repo.pause();
        async.elapse(const Duration(milliseconds: 20));
        final latest = <String, Quote>{};
        for (final batch in batches) {
          latest.addAll(batch);
        }
        for (final MapEntry(:key, :value) in latest.entries) {
          expect(repo.quoteOf(key), value);
        }
      });
    });
  });

  group('lifecycle', () {
    test('pause stops ticks, resume restarts them', () {
      fakeAsync((async) {
        final repo = build()..start();
        async.flushMicrotasks();
        expect(repo.isTicking, isTrue);

        repo.pause();
        expect(repo.isTicking, isFalse);
        final frozen = repo.snapshot;
        async.elapse(const Duration(seconds: 5));
        expect(repo.snapshot, frozen);

        repo.resume();
        expect(repo.isTicking, isTrue);
        repo.pause();
      });
    });

    test('user pause in config wins over app resume', () {
      fakeAsync((async) {
        final repo = build()..start();
        async.flushMicrotasks();
        repo
          ..updateConfig(const FeedConfig(paused: true))
          ..pause()
          ..resume();
        expect(repo.isTicking, isFalse);
        repo.updateConfig(const FeedConfig());
        expect(repo.isTicking, isTrue);
        repo.pause();
      });
    });
  });

  group('persistence', () {
    test('saves prices while ticking (throttled) and on persistNow', () {
      fakeAsync((async) {
        final repo = build()..start();
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 10));
        // ~10 s of ticks with a 2 s throttle → a handful of writes, not hundreds.
        expect(store.writeCount, inInclusiveRange(3, 7));

        repo.pause();
        repo.persistNow();
        async.flushMicrotasks();
        final saved = jsonDecode(
          store.values[LtpLocalDataSource.storageKey]!,
        ) as Map<String, Object?>;
        final ltp = saved['ltp']! as Map<String, Object?>;
        expect(ltp['TCS'], repo.quoteOf('TCS').ltp.paise);
      });
    });

    test('a failing write does not break the feed', () {
      fakeAsync((async) {
        store.failWritesWith = StateError('disk full');
        final repo = build()..start();
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 5));
        expect(repo.isTicking, isTrue);
        repo.pause();
      });
    });

    test('resetToBasePrices sets every price back to previous close', () {
      fakeAsync((async) {
        final repo = build()..start();
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 5));
        repo
          ..pause()
          ..resetToBasePrices();
        async.flushMicrotasks();
        for (final stock in StockCatalog.all) {
          expect(repo.quoteOf(stock.symbol).ltp, stock.basePrice);
        }
      });
    });
  });

  group('FeedSettingsRepositoryImpl', () {
    test('round-trips config and falls back on bad data', () async {
      final repo = FeedSettingsRepositoryImpl(store);
      expect(await repo.load(), const FeedConfig());

      await repo.save(
        const FeedConfig(ticksPerSecondPerStock: 5, paused: true),
      );
      expect(
        await repo.load(),
        const FeedConfig(ticksPerSecondPerStock: 5, paused: true),
      );

      store.values[FeedSettingsRepositoryImpl.storageKey] = '[]';
      expect(await repo.load(), const FeedConfig());
    });
  });
}
