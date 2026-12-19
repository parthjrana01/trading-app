import 'dart:math';

import 'package:trading_app/core/money/money.dart';

/// Generates realistic next prices with a random walk.
///
/// Each step moves the price by a normally distributed amount
/// (`price × volatility × N(0, 1)`), snapped to the ₹0.05 tick size and kept
/// within the circuit limit around the previous close. The random number is
/// only used to pick a whole number of ticks; the price itself is always
/// exact integer paise.
class PriceSimulator {
  PriceSimulator({
    Random? random,
    this.tickSizePaise = 5,
    this.circuitLimitBps = 2000,
  }) : _random = random ?? Random();

  final Random _random;

  /// NSE equity tick size: ₹0.05.
  final int tickSizePaise;

  /// Max move from previous close in basis points (2000 = ±20%).
  final int circuitLimitBps;

  /// Returns the next price, or `null` if this step produces no change.
  ///
  /// [volatilityBps] is the standard deviation of one step in basis points
  /// (8 = 0.08% of the price).
  Money? next({
    required Money current,
    required Money previousClose,
    required int volatilityBps,
  }) {
    final sigmaPaise = current.paise * volatilityBps / 10000;
    final ticks = (sigmaPaise * _gaussian() / tickSizePaise).round();
    if (ticks == 0) return null;

    final candidate = current.paise + ticks * tickSizePaise;
    final bounded = candidate.clamp(
      lowerBound(previousClose).paise,
      upperBound(previousClose).paise,
    );
    if (bounded == current.paise) return null;
    return Money.paise(bounded);
  }

  /// Lowest allowed price: `previousClose × (1 − limit)`, rounded up to the
  /// tick grid, never below one tick.
  Money lowerBound(Money previousClose) {
    final raw =
        previousClose.paise - previousClose.paise * circuitLimitBps ~/ 10000;
    final onGrid = _ceilToTick(raw);
    return Money.paise(max(onGrid, tickSizePaise));
  }

  /// Highest allowed price: `previousClose × (1 + limit)`, rounded down to
  /// the tick grid.
  Money upperBound(Money previousClose) {
    final raw =
        previousClose.paise + previousClose.paise * circuitLimitBps ~/ 10000;
    return Money.paise(raw - raw % tickSizePaise);
  }

  int _ceilToTick(int paise) {
    final remainder = paise % tickSizePaise;
    return remainder == 0 ? paise : paise + tickSizePaise - remainder;
  }

  /// Standard normal sample (Box–Muller).
  double _gaussian() {
    final u1 = 1 - _random.nextDouble(); // (0, 1], avoids log(0)
    final u2 = _random.nextDouble();
    return sqrt(-2 * log(u1)) * cos(2 * pi * u2);
  }
}
