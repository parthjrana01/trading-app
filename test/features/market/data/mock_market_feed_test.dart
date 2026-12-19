import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/data/datasources/mock_market_feed.dart';
import 'package:trading_app/features/market/data/datasources/price_simulator.dart';
import 'package:trading_app/features/market/domain/stock_catalog.dart';

void main() {
  late Map<String, Money> prices;
  late MockMarketFeed feed;
  late List<RawTick> ticks;

  setUp(() {
    prices = {for (final s in StockCatalog.all) s.symbol: s.basePrice};
    feed = MockMarketFeed(
      stocks: StockCatalog.all,
      simulator: PriceSimulator(random: Random(7)),
      priceOf: (symbol) => prices[symbol]!,
      random: Random(7),
    );
    ticks = [];
    feed.ticks.listen((tick) {
      prices[tick.symbol] = tick.price;
      ticks.add(tick);
    });
  });

  test('emits about rate × stocks ticks per second', () {
    fakeAsync((async) {
      feed.start(ratePerStock: 1);
      async.elapse(const Duration(seconds: 60));
      // 10 stocks × 1/s × 60 s = 600, minus a few zero-change steps.
      expect(ticks.length, inInclusiveRange(480, 660));
      expect(ticks.map((t) => t.symbol).toSet(), hasLength(10));
      feed.stop();
    });
  });

  test('stress rate produces 50+ ticks per second overall', () {
    fakeAsync((async) {
      feed.start(ratePerStock: 10);
      async.elapse(const Duration(seconds: 10));
      expect(ticks.length / 10, greaterThan(50));
      feed.stop();
    });
  });

  test('stop halts ticks and setRate restarts at the new rate', () {
    fakeAsync((async) {
      feed.start(ratePerStock: 1);
      async.elapse(const Duration(seconds: 5));
      feed.stop();
      final countAtStop = ticks.length;
      async.elapse(const Duration(seconds: 30));
      expect(ticks.length, countAtStop);
      expect(feed.isRunning, isFalse);

      feed.start(ratePerStock: 1);
      feed.setRate(5);
      expect(feed.ratePerStock, 5);
      async.elapse(const Duration(seconds: 10));
      expect(ticks.length - countAtStop, greaterThan(300));
      feed.stop();
    });
  });

  test('ticks always change the price', () {
    fakeAsync((async) {
      final last = Map.of(prices);
      feed.ticks.listen((tick) {
        expect(tick.price, isNot(last[tick.symbol]));
        last[tick.symbol] = tick.price;
      });
      feed.start(ratePerStock: 5);
      async.elapse(const Duration(seconds: 10));
      feed.stop();
    });
  });
}
