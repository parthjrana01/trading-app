import 'package:trading_app/features/market/domain/entities/feed_config.dart';

/// Persists the feed settings chosen in the debug screen.
abstract interface class FeedSettingsRepository {
  Future<FeedConfig> load();
  Future<void> save(FeedConfig config);
}
