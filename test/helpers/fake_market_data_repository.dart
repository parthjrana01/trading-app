import 'dart:async';

import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/entities/feed_config.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/domain/stock_catalog.dart';

/// Hand-driven [MarketDataRepository] for tests: call [tick] to move a price.
class FakeMarketDataRepository implements MarketDataRepository {
  FakeMarketDataRepository({Map<String, Money>? prices}) {
    for (final stock in StockCatalog.all) {
      _quotes[stock.symbol] = Quote.initial(
        symbol: stock.symbol,
        ltp: prices?[stock.symbol] ?? stock.basePrice,
        prevClose: stock.basePrice,
        at: _t0,
      );
    }
  }

  static final DateTime _t0 = DateTime(2026, 12, 19, 10);

  final Map<String, Quote> _quotes = {};
  final StreamController<Map<String, Quote>> _batches =
      StreamController<Map<String, Quote>>.broadcast(sync: true);

  FeedConfig _config = const FeedConfig();
  bool paused = false;
  int persistCount = 0;

  /// Sets a new price and emits it as a one-quote batch.
  Quote tick(String symbol, Money price) {
    final next = _quotes[symbol]!.next(price, _t0);
    _quotes[symbol] = next;
    _batches.add({symbol: next});
    return next;
  }

  /// Sets a price without emitting (simulates a tick not yet delivered).
  void setSilently(String symbol, Money price) {
    _quotes[symbol] = _quotes[symbol]!.next(price, _t0);
  }

  @override
  List<Stock> get stocks => StockCatalog.all;

  @override
  Quote quoteOf(String symbol) =>
      _quotes[symbol] ?? (throw ArgumentError.value(symbol));

  @override
  Map<String, Quote> get snapshot => Map.unmodifiable(_quotes);

  @override
  Stream<Map<String, Quote>> get quoteBatches => _batches.stream;

  @override
  FeedConfig get config => _config;

  @override
  Future<void> start() async {}

  @override
  void pause() => paused = true;

  @override
  void resume() => paused = false;

  @override
  void updateConfig(FeedConfig config) => _config = config;

  @override
  Future<void> resetToBasePrices() async {
    for (final stock in StockCatalog.all) {
      tick(stock.symbol, stock.basePrice);
    }
  }

  @override
  Future<void> persistNow() async => persistCount++;

  @override
  Future<void> dispose() => _batches.close();
}
