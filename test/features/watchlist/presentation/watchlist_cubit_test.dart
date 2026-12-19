import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/id/id_generator.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_actions.dart';
import 'package:trading_app/features/watchlist/presentation/cubit/watchlist_cubit.dart';

import '../../../helpers/fake_watchlist_repository.dart';

void main() {
  late FakeWatchlistRepository repo;
  late WatchlistCubit cubit;

  setUp(() {
    repo = FakeWatchlistRepository();
    cubit = WatchlistCubit(WatchlistActions(repo, SequentialIdGenerator('w')));
  });

  tearDown(() => cubit.close());

  List<String> symbols() => cubit.state.selected.symbols;

  test('starts from the saved collection', () {
    expect(cubit.state.selected.name, 'My Watchlist');
    expect(symbols(), ['TCS', 'INFY']);
  });

  test('reorder shows the new order before the write completes', () async {
    await cubit.addStocks(['SBIN']);
    repo.saveDelay = const Duration(milliseconds: 50);
    final pending = cubit.reorder(0, 2);
    await Future<void>.delayed(Duration.zero);
    expect(symbols(), ['INFY', 'SBIN', 'TCS'], reason: 'optimistic');
    expect(repo.current.selected.symbols, ['TCS', 'INFY', 'SBIN']);
    await pending;
    expect(repo.current.selected.symbols, ['INFY', 'SBIN', 'TCS']);
  });

  test('a failed save rolls back and shows a notice', () async {
    repo.failSavesWith = StateError('disk full');
    await cubit.reorder(0, 1);
    expect(symbols(), ['TCS', 'INFY']);
    expect(
      cubit.state.notice,
      isA<WatchlistFailureNotice>().having(
        (n) => n.failure,
        'failure',
        const WatchlistSaveFailed(),
      ),
    );
  });

  test('rapid edits are applied in order without losing any', () async {
    await Future.wait([
      cubit.addStocks(['SBIN']),
      cubit.addStocks(['LT']),
      cubit.removeStock('TCS'),
    ]);
    expect(repo.current.selected.symbols, ['INFY', 'SBIN', 'LT']);
    expect(symbols(), ['INFY', 'SBIN', 'LT']);
  });

  test('remove emits an undo notice; undo restores the position', () async {
    await cubit.addStocks(['SBIN']);
    await cubit.removeStock('INFY');
    final notice = cubit.state.notice! as StockRemovedNotice;
    expect(notice.symbol, 'INFY');
    expect(notice.index, 1);
    expect(symbols(), ['TCS', 'SBIN']);

    await cubit.undoRemove(notice);
    expect(symbols(), ['TCS', 'INFY', 'SBIN']);
  });

  test('create selects the new list; rename and delete it', () async {
    expect(await cubit.create('Banks'), isNull);
    expect(cubit.state.selected.name, 'Banks');
    expect(await cubit.create('banks'), const WatchlistNameDuplicate('Banks'));

    expect(await cubit.renameSelected('PSU Banks'), isNull);
    expect(cubit.state.selected.name, 'PSU Banks');

    cubit.setEditing(editing: true);
    await cubit.deleteSelected();
    expect(cubit.state.collection.lists, hasLength(1));
    expect(cubit.state.editing, isFalse);
  });

  test('deleting the last list shows a notice', () async {
    await cubit.deleteSelected();
    expect(
      (cubit.state.notice! as WatchlistFailureNotice).failure,
      const CannotDeleteLastWatchlist(),
    );
  });

  test('two identical failures produce two distinct notices', () async {
    await cubit.deleteSelected();
    final first = cubit.state.notice;
    await cubit.deleteSelected();
    expect(cubit.state.notice, isNot(first));
  });
}
