import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/di/service_locator.dart';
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
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_actions.dart';

/// Composition root: the only place that knows concrete implementations.
///
/// Builds every repository, loads persisted state and starts the market
/// feed before registering, so the first frame already shows restored data.
/// Everything is registered against its interface.
Future<void> configureDependencies({
  KeyValueStore? store,
  Clock clock = const SystemClock(),
}) async {
  final keyValueStore = store ?? SharedPreferencesKeyValueStore();

  final feedSettings = FeedSettingsRepositoryImpl(keyValueStore);
  final marketData = MarketDataRepositoryImpl(
    ltpStore: LtpLocalDataSource(keyValueStore),
    clock: clock,
  );
  final watchlists = WatchlistRepositoryImpl(keyValueStore);
  final portfolio = PortfolioRepositoryImpl(keyValueStore);

  marketData.updateConfig(await feedSettings.load());
  await Future.wait([marketData.start(), watchlists.load(), portfolio.load()]);

  getIt
    ..registerSingleton<Clock>(clock)
    ..registerSingleton<IdGenerator>(TimeBasedIdGenerator(clock: clock))
    ..registerSingleton<FeedSettingsRepository>(feedSettings)
    ..registerSingleton<MarketDataRepository>(
      marketData,
      dispose: (repository) => repository.dispose(),
    )
    ..registerSingleton<WatchlistRepository>(watchlists)
    ..registerSingleton<PortfolioRepository>(portfolio)
    // Orders and deposits both rewrite the portfolio: one lock for both.
    ..registerSingleton<SerialLock>(SerialLock())
    ..registerLazySingleton<WatchlistActions>(
      () => WatchlistActions(getIt(), getIt()),
    )
    ..registerLazySingleton<PlaceOrder>(
      () => PlaceOrder(
        portfolio: getIt(),
        marketData: getIt(),
        ids: getIt(),
        lock: getIt(),
        clock: getIt(),
      ),
    )
    ..registerLazySingleton<AddFunds>(
      () => AddFunds(portfolio: getIt(), lock: getIt()),
    );
}

/// Disposes registered services (stops the feed) and clears the locator.
Future<void> resetDependencies() => getIt.reset();
