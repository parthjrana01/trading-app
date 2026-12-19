import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_actions.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_use_case.dart';
import 'package:trading_app/features/watchlist/presentation/cubit/watchlist_state.dart';

export 'package:trading_app/features/watchlist/presentation/cubit/watchlist_state.dart';

/// App-wide watchlist state.
///
/// Every change is applied to the UI immediately (so drag-and-drop never
/// snaps back), then persisted; if the write fails the state rolls back to
/// what is saved and a failure notice is shown. Changes run one at a time,
/// so rapid edits never overwrite each other.
class WatchlistCubit extends Cubit<WatchlistState> {
  WatchlistCubit(this._actions)
    : super(WatchlistState(collection: _actions.repository.current)) {
    _subscription = _actions.repository.watch().listen(
      (collection) => emit(state.copyWith(collection: collection)),
    );
  }

  final WatchlistActions _actions;
  final SerialLock _lock = SerialLock();
  late final StreamSubscription<WatchlistCollection> _subscription;
  int _noticeCounter = 0;

  String get _selectedId => state.collection.selectedId;

  void setEditing({required bool editing}) {
    emit(state.copyWith(editing: editing));
  }

  Future<void> select(String id) async {
    final failure = await _apply(() => _actions.select.compute(id));
    if (failure == null) emit(state.copyWith(editing: false));
    _notifyIfFailed(failure);
  }

  /// Returns the failure so the name dialog can show it inline.
  Future<WatchlistFailure?> create(String name) =>
      _apply(() => _actions.create.compute(name));

  /// Renames the selected watchlist.
  Future<WatchlistFailure?> renameSelected(String name) {
    final id = _selectedId;
    return _apply(() => _actions.rename.compute(id, name));
  }

  Future<void> deleteSelected() async {
    final id = _selectedId;
    final failure = await _apply(() => _actions.delete.compute(id));
    if (failure == null) emit(state.copyWith(editing: false));
    _notifyIfFailed(failure);
  }

  Future<void> addStocks(List<String> symbols) async {
    if (symbols.isEmpty) return;
    final id = _selectedId;
    _notifyIfFailed(
      await _apply(() => _actions.addStocks.compute(id, symbols)),
    );
  }

  Future<void> removeStock(String symbol) async {
    final id = _selectedId;
    final index = state.selected.symbols.indexOf(symbol);
    if (index < 0) return;
    final failure = await _apply(
      () => _actions.removeStock.compute(id, symbol),
    );
    if (failure == null) {
      emit(
        state.copyWith(
          notice: StockRemovedNotice(
            ++_noticeCounter,
            watchlistId: id,
            symbol: symbol,
            index: index,
          ),
        ),
      );
    }
    _notifyIfFailed(failure);
  }

  Future<void> undoRemove(StockRemovedNotice notice) async {
    _notifyIfFailed(
      await _apply(
        () => _actions.insertStock.compute(
          notice.watchlistId,
          notice.symbol,
          notice.index,
        ),
      ),
    );
  }

  /// Moves a stock in the selected list; [to] is the final index.
  Future<void> reorder(int from, int to) async {
    final id = _selectedId;
    _notifyIfFailed(await _apply(() => _actions.reorder.compute(id, from, to)));
  }

  /// Computes a change against the saved state, shows it immediately,
  /// persists it, and rolls back if the write fails.
  Future<WatchlistFailure?> _apply(WatchlistResult Function() compute) {
    return _lock.synchronized(() async {
      final change = compute();
      switch (change) {
        case Err(:final failure):
          return failure;
        case Ok(:final value):
          if (value == state.collection) return null;
          emit(state.copyWith(collection: value));
          final saved = await _actions.commit(change);
          if (saved case Err(:final failure)) {
            if (!isClosed) {
              emit(state.copyWith(collection: _actions.repository.current));
            }
            return failure;
          }
          return null;
      }
    });
  }

  void _notifyIfFailed(WatchlistFailure? failure) {
    if (failure == null || isClosed) return;
    emit(
      state.copyWith(notice: WatchlistFailureNotice(++_noticeCounter, failure)),
    );
  }

  @override
  Future<void> close() {
    // Cancelling a broadcast subscription takes effect immediately; the
    // returned future is not awaited (it never resolves in widget tests'
    // fake-async zone).
    unawaited(_subscription.cancel());
    return super.close();
  }
}
