import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';

/// User-facing text for each watchlist failure.
extension WatchlistFailureMessage on WatchlistFailure {
  String get message => switch (this) {
    WatchlistNameEmpty() => 'Enter a name',
    WatchlistNameTooLong(:final maxLength) =>
      'Name can be at most $maxLength characters',
    WatchlistNameDuplicate(:final existingName) =>
      'A watchlist named “$existingName” already exists',
    WatchlistLimitReached(:final maxLists) =>
      'You can have at most $maxLists watchlists',
    CannotDeleteLastWatchlist() => 'Keep at least one watchlist',
    StockAlreadyInWatchlist(:final symbol) => '$symbol is already in this list',
    UnknownStock(:final symbol) => '$symbol is not available',
    WatchlistNotFound() => 'That watchlist no longer exists',
    WatchlistSaveFailed() => 'Could not save your change. Please try again.',
  };
}
