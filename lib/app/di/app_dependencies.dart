import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/features/market/data/datasources/ltp_local_data_source.dart';
import 'package:trading_app/features/market/data/repositories/feed_settings_repository_impl.dart';
import 'package:trading_app/features/market/data/repositories/market_data_repository_impl.dart';
import 'package:trading_app/features/market/domain/repositories/feed_settings_repository.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';

/// Composition root: the only place that knows concrete implementations.
///
/// [create] builds every repository, loads persisted state and starts the
/// market feed, so the first frame already shows restored data.
class AppDependencies {
  AppDependencies._({
    required this.clock,
    required this.marketData,
    required this.feedSettings,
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

    marketData.updateConfig(await feedSettings.load());
    await marketData.start();

    return AppDependencies._(
      clock: clock,
      marketData: marketData,
      feedSettings: feedSettings,
    );
  }

  final Clock clock;
  final MarketDataRepository marketData;
  final FeedSettingsRepository feedSettings;

  Future<void> dispose() async {
    await marketData.dispose();
  }
}
