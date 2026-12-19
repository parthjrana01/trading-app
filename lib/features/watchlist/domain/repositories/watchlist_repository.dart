import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';

/// Stores the user's watchlists across app restarts.
abstract interface class WatchlistRepository {
  /// The latest saved collection. Valid after [load].
  WatchlistCollection get current;

  /// Emits the collection after every successful [save].
  Stream<WatchlistCollection> watch();

  /// Reads persisted watchlists (or seeds the default list on first launch).
  Future<void> load();

  /// Persists [collection]. Throws if the write fails; [current] and
  /// [watch] only change after a successful write.
  Future<void> save(WatchlistCollection collection);
}
