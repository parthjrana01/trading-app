import 'dart:async';
import 'dart:math';

import 'package:trading_app/core/async/throttler.dart';
import 'package:trading_app/core/async/tick_batcher.dart';
import 'package:trading_app/core/logging/app_logger.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/features/market/data/datasources/ltp_local_data_source.dart';
import 'package:trading_app/features/market/data/datasources/mock_market_feed.dart';
import 'package:trading_app/features/market/data/datasources/price_simulator.dart';
import 'package:trading_app/features/market/domain/entities/feed_config.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/domain/stock_catalog.dart';

/// Owns the latest quote for every stock and turns raw feed ticks into
/// coalesced [Quote] batches for the UI.
class MarketDataRepositoryImpl implements MarketDataRepository {
  MarketDataRepositoryImpl({
    required this._ltpStore,
    this._clock = const SystemClock(),
    List<Stock> stocks = StockCatalog.all,
    PriceSimulator? simulator,
    Random? random,
    Duration batchWindow = const Duration(milliseconds: 16),
    Duration persistInterval = const Duration(seconds: 2),
  }) : _stocks = List.unmodifiable(stocks),
       _simulator = simulator ?? PriceSimulator(random: random),
       _batcher = TickBatcher<String, Quote>(window: batchWindow),
       _persistThrottler = Throttler(persistInterval) {
    _feed = MockMarketFeed(
      stocks: _stocks,
      simulator: _simulator,
      priceOf: (symbol) => _quotes[symbol]!.ltp,
      random: random,
    );
    final now = _clock.now();
    for (final stock in _stocks) {
      _quotes[stock.symbol] = Quote.initial(
        symbol: stock.symbol,
        ltp: stock.basePrice,
        prevClose: stock.basePrice,
        at: now,
      );
    }
  }

  final LtpLocalDataSource _ltpStore;
  final Clock _clock;
  final List<Stock> _stocks;
  final PriceSimulator _simulator;
  final TickBatcher<String, Quote> _batcher;
  final Throttler _persistThrottler;
  late final MockMarketFeed _feed;

  final Map<String, Quote> _quotes = {};
  StreamSubscription<RawTick>? _tickSubscription;

  FeedConfig _config = const FeedConfig();
  bool _started = false;
  bool _appPaused = false;

  @override
  List<Stock> get stocks => _stocks;

  @override
  Quote quoteOf(String symbol) {
    final quote = _quotes[symbol];
    if (quote == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock');
    }
    return quote;
  }

  @override
  Map<String, Quote> get snapshot => Map.unmodifiable(_quotes);

  @override
  Stream<Map<String, Quote>> get quoteBatches => _batcher.batches;

  @override
  FeedConfig get config => _config;

  /// Whether the feed timers are currently running.
  bool get isTicking => _feed.isRunning;

  @override
  Future<void> start() async {
    if (_started) return;
    final saved = await _ltpStore.load();
    final now = _clock.now();
    for (final stock in _stocks) {
      final price = saved[stock.symbol];
      if (price != null && _isValidPrice(price, stock)) {
        _quotes[stock.symbol] = Quote.initial(
          symbol: stock.symbol,
          ltp: price,
          prevClose: stock.basePrice,
          at: now,
        );
      }
    }
    _tickSubscription = _feed.ticks.listen(_onTick);
    _started = true;
    _syncFeed();
  }

  @override
  void pause() {
    _appPaused = true;
    _syncFeed();
  }

  @override
  void resume() {
    _appPaused = false;
    _syncFeed();
  }

  @override
  void updateConfig(FeedConfig config) {
    final rateChanged =
        config.ticksPerSecondPerStock != _config.ticksPerSecondPerStock;
    _config = config;
    if (rateChanged && _feed.isRunning) {
      _feed.setRate(config.ticksPerSecondPerStock);
    }
    _syncFeed();
  }

  @override
  Future<void> resetToBasePrices() async {
    final now = _clock.now();
    for (final stock in _stocks) {
      final reset = _quotes[stock.symbol]!.next(stock.basePrice, now);
      _quotes[stock.symbol] = reset;
      _batcher.add(stock.symbol, reset);
    }
    _batcher.flush();
    await persistNow();
  }

  @override
  Future<void> persistNow() async {
    _persistThrottler.cancel();
    await _persist();
  }

  @override
  Future<void> dispose() async {
    _persistThrottler.cancel();
    _feed.stop();
    await _tickSubscription?.cancel();
    await _feed.dispose();
    await _batcher.dispose();
  }

  void _onTick(RawTick tick) {
    final current = _quotes[tick.symbol];
    if (current == null) return;
    final next = current.next(tick.price, _clock.now());
    _quotes[tick.symbol] = next;
    _batcher.add(tick.symbol, next);
    _persistThrottler.run(() => unawaited(_persist()));
  }

  /// Runs the feed only when started, in the foreground, and not paused by
  /// the user.
  void _syncFeed() {
    final shouldRun = _started && !_appPaused && !_config.paused;
    if (shouldRun && !_feed.isRunning) {
      _feed.start(ratePerStock: _config.ticksPerSecondPerStock);
    } else if (!shouldRun && _feed.isRunning) {
      _feed.stop();
    }
  }

  Future<void> _persist() async {
    try {
      await _ltpStore.save({
        for (final MapEntry(:key, :value) in _quotes.entries) key: value.ltp,
      });
    } on Object catch (error, stackTrace) {
      AppLogger.warning(
        'Could not save prices',
        name: 'market',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// A saved price is used only if it is on the tick grid and inside the
  /// circuit band; anything else falls back to the base price.
  bool _isValidPrice(Money price, Stock stock) {
    return price.paise % _simulator.tickSizePaise == 0 &&
        price >= _simulator.lowerBound(stock.basePrice) &&
        price <= _simulator.upperBound(stock.basePrice);
  }
}
