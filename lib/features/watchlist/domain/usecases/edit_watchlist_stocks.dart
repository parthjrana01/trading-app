import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/market/domain/stock_catalog.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_use_case.dart';

/// Appends stocks to a watchlist. Rejects unknown symbols and symbols that
/// are already in the list (the picker disables those).
final class AddStocksToWatchlist extends WatchlistUseCase {
  const AddStocksToWatchlist(super.repository);

  WatchlistResult compute(String id, List<String> symbols) {
    return find(id).fold((list) {
      final seen = list.symbols.toSet();
      for (final symbol in symbols) {
        if (!StockCatalog.contains(symbol)) return Err(UnknownStock(symbol));
        if (!seen.add(symbol)) return Err(StockAlreadyInWatchlist(symbol));
      }
      return Ok(
        current.replace(list.copyWith(symbols: [...list.symbols, ...symbols])),
      );
    }, Err.new);
  }

  Future<WatchlistResult> call(String id, List<String> symbols) =>
      commit(compute(id, symbols));
}

/// Removes a stock from a watchlist. Removing a symbol that is not in the
/// list is a no-op.
final class RemoveStockFromWatchlist extends WatchlistUseCase {
  const RemoveStockFromWatchlist(super.repository);

  WatchlistResult compute(String id, String symbol) {
    return find(id).fold(
      (list) => Ok(
        current.replace(
          list.copyWith(symbols: [...list.symbols]..remove(symbol)),
        ),
      ),
      Err.new,
    );
  }

  Future<WatchlistResult> call(String id, String symbol) =>
      commit(compute(id, symbol));
}

/// Puts a stock back at [index] (used by "Undo" after a remove).
final class InsertStockIntoWatchlist extends WatchlistUseCase {
  const InsertStockIntoWatchlist(super.repository);

  WatchlistResult compute(String id, String symbol, int index) {
    return find(id).fold((list) {
      if (!StockCatalog.contains(symbol)) return Err(UnknownStock(symbol));
      if (list.contains(symbol)) return Err(StockAlreadyInWatchlist(symbol));
      final symbols = [...list.symbols]
        ..insert(index.clamp(0, list.symbols.length), symbol);
      return Ok(current.replace(list.copyWith(symbols: symbols)));
    }, Err.new);
  }

  Future<WatchlistResult> call(String id, String symbol, int index) =>
      commit(compute(id, symbol, index));
}

/// Moves the stock at [from] to final position [to] (both 0-based, `to`
/// measured after removal). Out-of-range indexes are ignored.
final class ReorderWatchlistStocks extends WatchlistUseCase {
  const ReorderWatchlistStocks(super.repository);

  WatchlistResult compute(String id, int from, int to) {
    return find(id).fold((list) {
      final length = list.symbols.length;
      if (from < 0 || from >= length || to < 0 || to >= length || from == to) {
        return Ok(current);
      }
      final symbols = [...list.symbols];
      final moved = symbols.removeAt(from);
      symbols.insert(to, moved);
      return Ok(current.replace(list.copyWith(symbols: symbols)));
    }, Err.new);
  }

  Future<WatchlistResult> call(String id, int from, int to) =>
      commit(compute(id, from, to));
}
