import 'package:trading_app/core/id/id_generator.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/usecases/edit_watchlist_stocks.dart';
import 'package:trading_app/features/watchlist/domain/usecases/manage_watchlists.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_use_case.dart';

/// All watchlist use cases, grouped so the cubit takes one dependency.
class WatchlistActions {
  WatchlistActions(this.repository, IdGenerator ids)
    : create = CreateWatchlist(repository, ids),
      rename = RenameWatchlist(repository),
      delete = DeleteWatchlist(repository),
      select = SelectWatchlist(repository),
      addStocks = AddStocksToWatchlist(repository),
      removeStock = RemoveStockFromWatchlist(repository),
      insertStock = InsertStockIntoWatchlist(repository),
      reorder = ReorderWatchlistStocks(repository);

  final WatchlistRepository repository;
  final CreateWatchlist create;
  final RenameWatchlist rename;
  final DeleteWatchlist delete;
  final SelectWatchlist select;
  final AddStocksToWatchlist addStocks;
  final RemoveStockFromWatchlist removeStock;
  final InsertStockIntoWatchlist insertStock;
  final ReorderWatchlistStocks reorder;

  /// Persists a change computed by any of the use cases' `compute` methods.
  Future<WatchlistResult> commit(WatchlistResult change) =>
      select.commit(change);
}
