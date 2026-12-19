import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/data/datasources/price_simulator.dart';

void main() {
  final base = Money.parse('1412.60');

  test('prices stay on the ₹0.05 grid', () {
    final sim = PriceSimulator(random: Random(1));
    var price = base;
    for (var i = 0; i < 5000; i++) {
      price =
          sim.next(current: price, previousClose: base, volatilityBps: 8) ??
          price;
      expect(price.paise % 5, 0);
    }
  });

  test('prices never leave the ±20% circuit band', () {
    // High volatility to hit the bounds quickly.
    final sim = PriceSimulator(random: Random(2));
    final lower = sim.lowerBound(base);
    final upper = sim.upperBound(base);
    var price = base;
    var hitBound = false;
    for (var i = 0; i < 5000; i++) {
      price =
          sim.next(current: price, previousClose: base, volatilityBps: 500) ??
          price;
      expect(price >= lower && price <= upper, isTrue, reason: '$price');
      if (price == lower || price == upper) hitBound = true;
    }
    expect(hitBound, isTrue);
  });

  test('bounds are on the grid and never below one tick', () {
    final sim = PriceSimulator();
    expect(sim.lowerBound(base), Money.parse('1130.10'));
    expect(sim.upperBound(base), Money.parse('1695.10'));
    expect(sim.lowerBound(const Money.paise(5)), const Money.paise(5));
  });

  test('returns null instead of a no-change tick', () {
    final sim = PriceSimulator(random: Random(3));
    for (var i = 0; i < 1000; i++) {
      final next = sim.next(
        current: base,
        previousClose: base,
        volatilityBps: 1,
      );
      if (next != null) expect(next, isNot(base));
    }
  });

  test('is deterministic for a given seed', () {
    List<Money?> run() {
      final sim = PriceSimulator(random: Random(42));
      return [
        for (var i = 0; i < 20; i++)
          sim.next(current: base, previousClose: base, volatilityBps: 8),
      ];
    }

    expect(run(), run());
  });
}
