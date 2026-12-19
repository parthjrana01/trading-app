import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/id/id_generator.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/features/market/data/datasources/ltp_local_data_source.dart';
import 'package:trading_app/features/market/data/repositories/feed_settings_repository_impl.dart';
import 'package:trading_app/features/market/data/repositories/market_data_repository_impl.dart';
import 'package:trading_app/features/market/domain/repositories/feed_settings_repository.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/portfolio/data/repositories/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/usecases/add_funds.dart';
import 'package:trading_app/features/portfolio/domain/usecases/place_order.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_actions.dart';

/// Composition root: the only place that knows concrete implementations.
///
/// [create] builds every repository, loads persisted state and starts the
/// market feed, so the first frame already shows restored data.
class AppDependencies {
  AppDependencies._({
    required this.clock,
    required this.marketData,
    required this.feedSettings,
    required this.watchlistActions,
    required this.portfolio,
    required this.placeOrder,
    required this.addFunds,
  });

  static Future<AppDependencies> create({
    KeyValueStore? store,
    Clock clock = const SystemClock(),
  }) async {
    final keyValueStore = store ?? SharedPreferencesKeyValueStore();

    final feedSettings = FeedSettingsRepositoryImpl(keyValueStore);
    final marketData = MarketDataRepositoryImpl(
      ltpStore: LtpLocalDataSource(keyValueStore),
      clock: clock,
    );

    final ids = TimeBasedIdGenerator(clock: clock);
    final watchlists = WatchlistRepositoryImpl(keyValueStore);
    final portfolio = PortfolioRepositoryImpl(keyValueStore);
    // Orders and deposits both rewrite the portfolio: one lock for both.
    final portfolioLock = SerialLock();

    marketData.updateConfig(await feedSettings.load());
    await Future.wait([
      marketData.start(),
      watchlists.load(),
      portfolio.load(),
    ]);

    return AppDependencies._(
      clock: clock,
      marketData: marketData,
      feedSettings: feedSettings,
      watchlistActions: WatchlistActions(watchlists, ids),
      portfolio: portfolio,
      placeOrder: PlaceOrder(
        portfolio: portfolio,
        marketData: marketData,
        ids: ids,
        lock: portfolioLock,
        clock: clock,
      ),
      addFunds: AddFunds(portfolio: portfolio, lock: portfolioLock),
    );
  }

  final Clock clock;
  final MarketDataRepository marketData;
  final FeedSettingsRepository feedSettings;
  final WatchlistActions watchlistActions;
  final PortfolioRepository portfolio;
  final PlaceOrder placeOrder;
  final AddFunds addFunds;

  Future<void> dispose() async {
    await marketData.dispose();
  }
}
