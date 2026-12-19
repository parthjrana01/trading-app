import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/id/id_generator.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/edit_watchlist_stocks.dart';
import 'package:trading_app/features/watchlist/domain/usecases/manage_watchlists.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_name_policy.dart';

import '../../../helpers/fake_watchlist_repository.dart';

void main() {
  late FakeWatchlistRepository repo;

  setUp(() => repo = FakeWatchlistRepository());

  List<String> symbolsOf(String id) => repo.current.byId(id)!.symbols;

  group('WatchlistNamePolicy', () {
    const lists = [Watchlist(id: 'a', name: 'Banks')];

    test('trims and accepts valid names', () {
      expect(
        WatchlistNamePolicy.validate('  IT  ', lists),
        const Ok<String, WatchlistFailure>('IT'),
      );
    });

    test('rejects empty, too long and duplicate (case-insensitive)', () {
      expect(
        WatchlistNamePolicy.validate('   ', lists).failureOrNull,
        const WatchlistNameEmpty(),
      );
      expect(
        WatchlistNamePolicy.validate('x' * 21, lists).failureOrNull,
        const WatchlistNameTooLong(20),
      );
      expect(
        WatchlistNamePolicy.validate('banks', lists).failureOrNull,
        const WatchlistNameDuplicate('Banks'),
      );
    });

    test('a list may keep its own name when renamed', () {
      expect(
        WatchlistNamePolicy.validate('BANKS', lists, excludeId: 'a').isOk,
        isTrue,
      );
    });
  });

  group('CreateWatchlist', () {
    test('adds the list and selects it', () async {
      final result = await CreateWatchlist(repo, SequentialIdGenerator('w'))(
        'Banks',
      );
      expect(result.isOk, isTrue);
      expect(repo.current.lists.map((l) => l.name), ['My Watchlist', 'Banks']);
      expect(repo.current.selected.name, 'Banks');
      expect(repo.current.selected.isEmpty, isTrue);
    });

    test('enforces the 10 list limit', () async {
      final create = CreateWatchlist(repo, SequentialIdGenerator('w'));
      for (var i = 1; i < 10; i++) {
        expect((await create('List $i')).isOk, isTrue);
      }
      expect(
        (await create('One more')).failureOrNull,
        const WatchlistLimitReached(10),
      );
    });

    test(
      'maps a failed write to WatchlistSaveFailed and keeps state',
      () async {
        repo.failSavesWith = StateError('disk full');
        final before = repo.current;
        final result = await CreateWatchlist(repo, SequentialIdGenerator('w'))(
          'Banks',
        );
        expect(result.failureOrNull, const WatchlistSaveFailed());
        expect(repo.current, before);
      },
    );
  });

  group('RenameWatchlist', () {
    test('renames, and validates against other lists', () async {
      await CreateWatchlist(repo, SequentialIdGenerator('w'))('Banks');
      final rename = RenameWatchlist(repo);
      expect((await rename('w1', 'Core')).isOk, isTrue);
      expect(repo.current.byId('w1')!.name, 'Core');
      expect(
        (await rename('w1', 'banks')).failureOrNull,
        const WatchlistNameDuplicate('Banks'),
      );
      expect(
        (await rename('nope', 'X')).failureOrNull,
        const WatchlistNotFound('nope'),
      );
    });
  });

  group('DeleteWatchlist', () {
    test('cannot delete the last list', () async {
      expect(
        (await DeleteWatchlist(repo)('w1')).failureOrNull,
        const CannotDeleteLastWatchlist(),
      );
    });

    test('deleting the selected list selects its neighbour', () async {
      final create = CreateWatchlist(repo, SequentialIdGenerator('w'));
      await create('Banks'); // w-1, selected
      await create('IT'); // w-2, selected
      await SelectWatchlist(repo)('w-1');
      await DeleteWatchlist(repo)('w-1');
      expect(repo.current.lists.map((l) => l.id), ['w1', 'w-2']);
      expect(repo.current.selectedId, 'w-2');
    });

    test('deleting another list keeps the selection', () async {
      await CreateWatchlist(repo, SequentialIdGenerator('w'))('Banks');
      await DeleteWatchlist(repo)('w1');
      expect(repo.current.selectedId, 'w-1');
    });
  });

  group('stocks in a watchlist', () {
    test('add appends in order and rejects duplicates and unknowns', () async {
      final add = AddStocksToWatchlist(repo);
      expect((await add('w1', ['SBIN', 'LT'])).isOk, isTrue);
      expect(symbolsOf('w1'), ['TCS', 'INFY', 'SBIN', 'LT']);
      expect(
        (await add('w1', ['TCS'])).failureOrNull,
        const StockAlreadyInWatchlist('TCS'),
      );
      expect(
        (await add('w1', ['ITC', 'ITC'])).failureOrNull,
        const StockAlreadyInWatchlist('ITC'),
      );
      expect(
        (await add('w1', ['NOPE'])).failureOrNull,
        const UnknownStock('NOPE'),
      );
      expect(symbolsOf('w1'), ['TCS', 'INFY', 'SBIN', 'LT']);
    });

    test('remove then insert restores the original position (undo)', () async {
      await AddStocksToWatchlist(repo)('w1', ['SBIN']);
      await RemoveStockFromWatchlist(repo)('w1', 'INFY');
      expect(symbolsOf('w1'), ['TCS', 'SBIN']);
      await InsertStockIntoWatchlist(repo)('w1', 'INFY', 1);
      expect(symbolsOf('w1'), ['TCS', 'INFY', 'SBIN']);
    });

    test('reorder moves a stock to its final index', () async {
      await AddStocksToWatchlist(repo)('w1', ['SBIN', 'LT']);
      final reorder = ReorderWatchlistStocks(repo);
      await reorder('w1', 0, 3);
      expect(symbolsOf('w1'), ['INFY', 'SBIN', 'LT', 'TCS']);
      await reorder('w1', 3, 1);
      expect(symbolsOf('w1'), ['INFY', 'TCS', 'SBIN', 'LT']);
      await reorder('w1', 9, 0); // ignored
      expect(symbolsOf('w1'), ['INFY', 'TCS', 'SBIN', 'LT']);
    });

    test('editing one list leaves others untouched', () async {
      await CreateWatchlist(repo, SequentialIdGenerator('w'))('Banks');
      await AddStocksToWatchlist(repo)('w-1', ['TCS']);
      await RemoveStockFromWatchlist(repo)('w1', 'TCS');
      expect(symbolsOf('w-1'), ['TCS']);
      expect(symbolsOf('w1'), ['INFY']);
    });
  });

  test('WatchlistCollection requires a valid selection', () {
    expect(
      () => WatchlistCollection(
        lists: const [Watchlist(id: 'a', name: 'A')],
        selectedId: 'b',
      ),
      throwsA(isA<AssertionError>()),
    );
  });
}
