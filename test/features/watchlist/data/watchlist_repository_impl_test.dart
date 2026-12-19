import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';

void main() {
  late InMemoryKeyValueStore store;
  late WatchlistRepositoryImpl repo;

  setUp(() {
    store = InMemoryKeyValueStore();
    repo = WatchlistRepositoryImpl(store);
  });

  Future<WatchlistRepositoryImpl> reload() async {
    final fresh = WatchlistRepositoryImpl(store);
    await fresh.load();
    return fresh;
  }

  test('first launch seeds My Watchlist with five stocks', () async {
    await repo.load();
    expect(repo.current.selected.name, 'My Watchlist');
    expect(repo.current.selected.symbols, [
      'RELIANCE',
      'TCS',
      'INFY',
      'HDFCBANK',
      'SBIN',
    ]);
  });

  test('saved lists, order and selection survive a restart', () async {
    final collection = WatchlistCollection(
      lists: const [
        Watchlist(id: 'a', name: 'Banks', symbols: ['SBIN', 'HDFCBANK']),
        Watchlist(id: 'b', name: 'IT'),
      ],
      selectedId: 'b',
    );
    await repo.save(collection);
    expect((await reload()).current, collection);
  });

  test('save emits on watch and only after a successful write', () async {
    final emitted = <WatchlistCollection>[];
    repo.watch().listen(emitted.add);
    final next = WatchlistCollection(
      lists: const [Watchlist(id: 'x', name: 'X')],
      selectedId: 'x',
    );

    store.failWritesWith = StateError('disk full');
    await expectLater(repo.save(next), throwsStateError);
    expect(repo.current, WatchlistRepositoryImpl.defaults);

    store.failWritesWith = null;
    await repo.save(next);
    await Future<void>.delayed(Duration.zero);
    expect(repo.current, next);
    expect(emitted, [next]);
  });

  test('sanitises stored data', () async {
    store.values[WatchlistRepositoryImpl.storageKey] = jsonEncode({
      'schemaVersion': 1,
      'selectedId': 'missing',
      'lists': [
        {
          'id': 'a',
          'name': 'Mixed',
          'symbols': ['TCS', 'NOPE', 'TCS', 42, 'INFY'],
        },
        {'id': 'a', 'name': 'Duplicate id'},
        {'name': 'No id'},
        'garbage',
      ],
    });
    final loaded = await reload();
    expect(loaded.current.lists, hasLength(1));
    expect(loaded.current.selected.symbols, ['TCS', 'INFY']);
    expect(loaded.current.selectedId, 'a');
  });

  test('corrupt, empty or old-schema data falls back to defaults', () async {
    for (final raw in [
      '{oops',
      jsonEncode({'schemaVersion': 1, 'lists': <Object>[]}),
      jsonEncode({'schemaVersion': 0, 'lists': <Object>[]}),
    ]) {
      store.values[WatchlistRepositoryImpl.storageKey] = raw;
      expect((await reload()).current, WatchlistRepositoryImpl.defaults);
    }
  });
}
