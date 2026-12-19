import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/data/datasources/price_simulator.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';

/// A new trade price for one stock, as produced by the feed.
class RawTick extends Equatable {
  const RawTick(this.symbol, this.price);

  final String symbol;
  final Money price;

  @override
  List<Object?> get props => [symbol, price];
}

/// Mock market-data feed: emits price ticks continuously.
///
/// Each stock has its own timer that fires on average [ratePerStock] times a
/// second, with ±50% jitter so stocks don't all tick on the same frame.
/// Current prices are read through [priceOf], so the repository stays the
/// single owner of price state.
class MockMarketFeed {
  MockMarketFeed({
    required this._stocks,
    required this._simulator,
    required this._priceOf,
    this._volatilityBps = defaultVolatilityBps,
    Random? random,
  }) : _random = random ?? Random();

  /// Per-step standard deviation, in basis points, per symbol.
  static const Map<String, int> defaultVolatilityBps = {
    'AXISBANK': 9,
    'BHARTIARTL': 7,
    'HDFCBANK': 6,
    'ICICIBANK': 8,
    'INFY': 9,
    'ITC': 6,
    'LT': 8,
    'RELIANCE': 7,
    'SBIN': 10,
    'TCS': 6,
  };

  static const int _fallbackVolatilityBps = 8;

  final List<Stock> _stocks;
  final PriceSimulator _simulator;
  final Money Function(String symbol) _priceOf;
  final Map<String, int> _volatilityBps;
  final Random _random;

  final StreamController<RawTick> _ticks = StreamController<RawTick>.broadcast(
    sync: true,
  );
  final Map<String, Timer> _timers = {};

  double _ratePerStock = 1;

  Stream<RawTick> get ticks => _ticks.stream;

  bool get isRunning => _timers.isNotEmpty;

  double get ratePerStock => _ratePerStock;

  /// Starts (or restarts) emitting at [ratePerStock] ticks/second per stock.
  void start({required double ratePerStock}) {
    assert(ratePerStock > 0, 'rate must be positive');
    _ratePerStock = ratePerStock;
    stop();
    for (final stock in _stocks) {
      _schedule(stock);
    }
  }

  /// Changes the rate. Takes effect immediately if running.
  void setRate(double ratePerStock) {
    _ratePerStock = ratePerStock;
    if (isRunning) start(ratePerStock: ratePerStock);
  }

  void stop() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
  }

  Future<void> dispose() async {
    stop();
    await _ticks.close();
  }

  void _schedule(Stock stock) {
    final meanMicros = Duration.microsecondsPerSecond / _ratePerStock;
    final jittered = meanMicros * (0.5 + _random.nextDouble());
    _timers[stock.symbol] = Timer(
      Duration(microseconds: jittered.round()),
      () => _tick(stock),
    );
  }

  void _tick(Stock stock) {
    if (_ticks.isClosed) return;
    final next = _simulator.next(
      current: _priceOf(stock.symbol),
      previousClose: stock.basePrice,
      volatilityBps: _volatilityBps[stock.symbol] ?? _fallbackVolatilityBps,
    );
    if (next != null) _ticks.add(RawTick(stock.symbol, next));
    _schedule(stock);
  }
}
