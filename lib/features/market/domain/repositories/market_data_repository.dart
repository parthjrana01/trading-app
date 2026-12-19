import 'package:trading_app/features/market/domain/entities/feed_config.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';

/// The single source of price data for the whole app.
abstract interface class MarketDataRepository {
  /// All tradable stocks, in display order.
  List<Stock> get stocks;

  /// The latest quote for [symbol], synchronously. Screens opened late use
  /// this, so they never show stale prices. Throws [ArgumentError] for an
  /// unknown symbol.
  Quote quoteOf(String symbol);

  /// The latest quote for every stock.
  Map<String, Quote> get snapshot;

  /// Changed quotes, coalesced so at most one batch arrives per frame window.
  Stream<Map<String, Quote>> get quoteBatches;

  /// Current feed settings.
  FeedConfig get config;

  /// Loads persisted prices and starts the feed.
  Future<void> start();

  /// Stops ticks (e.g. app in background). Prices keep their last value.
  void pause();

  /// Resumes ticks, unless the user paused the feed in settings.
  void resume();

  /// Applies new feed settings (rate, user pause).
  void updateConfig(FeedConfig config);

  /// Sets every price back to its previous close.
  Future<void> resetToBasePrices();

  /// Saves the latest prices now (called when the app goes to background).
  Future<void> persistNow();

  Future<void> dispose();
}
