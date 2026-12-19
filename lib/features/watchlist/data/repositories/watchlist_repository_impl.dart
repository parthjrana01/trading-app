import 'dart:async';
import 'dart:convert';

import 'package:trading_app/core/logging/app_logger.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/watchlist/data/models/watchlist_dto.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

class WatchlistRepositoryImpl implements WatchlistRepository {
  WatchlistRepositoryImpl(this._store);

  static const String storageKey = 'watchlists.v1';

  /// First-launch list (PRD F3).
  static final WatchlistCollection defaults = WatchlistCollection(
    lists: const [
      Watchlist(
        id: 'default',
        name: 'My Watchlist',
        symbols: ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'SBIN'],
      ),
    ],
    selectedId: 'default',
  );

  final KeyValueStore _store;
  final StreamController<WatchlistCollection> _changes =
      StreamController<WatchlistCollection>.broadcast();

  WatchlistCollection _current = defaults;

  @override
  WatchlistCollection get current => _current;

  @override
  Stream<WatchlistCollection> watch() => _changes.stream;

  @override
  Future<void> load() async {
    try {
      final raw = await _store.read(storageKey);
      _current = raw == null
          ? defaults
          : WatchlistDto.fromJson(jsonDecode(raw));
    } on Object catch (error, stackTrace) {
      AppLogger.warning(
        'Could not read watchlists, using defaults',
        name: 'watchlist',
        error: error,
        stackTrace: stackTrace,
      );
      _current = defaults;
    }
  }

  @override
  Future<void> save(WatchlistCollection collection) async {
    await _store.write(storageKey, jsonEncode(WatchlistDto.toJson(collection)));
    _current = collection;
    _changes.add(collection);
  }
}
