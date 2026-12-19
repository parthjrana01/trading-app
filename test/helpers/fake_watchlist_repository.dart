import 'dart:async';

import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// In-memory [WatchlistRepository] that can simulate failing writes.
class FakeWatchlistRepository implements WatchlistRepository {
  FakeWatchlistRepository([WatchlistCollection? initial])
    : _current =
          initial ??
          WatchlistCollection(
            lists: const [
              Watchlist(
                id: 'w1',
                name: 'My Watchlist',
                symbols: ['TCS', 'INFY'],
              ),
            ],
            selectedId: 'w1',
          );

  WatchlistCollection _current;
  final StreamController<WatchlistCollection> _changes =
      StreamController<WatchlistCollection>.broadcast(sync: true);

  Object? failSavesWith;
  int saveCount = 0;

  /// Makes every save take this long (to observe optimistic updates).
  Duration saveDelay = Duration.zero;

  @override
  WatchlistCollection get current => _current;

  @override
  Stream<WatchlistCollection> watch() => _changes.stream;

  @override
  Future<void> load() async {}

  @override
  Future<void> save(WatchlistCollection collection) async {
    if (saveDelay > Duration.zero) await Future<void>.delayed(saveDelay);
    final error = failSavesWith;
    if (error != null) throw error;
    saveCount++;
    _current = collection;
    _changes.add(collection);
  }
}
