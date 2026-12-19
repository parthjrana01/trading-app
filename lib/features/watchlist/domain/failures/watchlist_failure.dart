import 'package:equatable/equatable.dart';

/// Expected reasons a watchlist change can be rejected.
sealed class WatchlistFailure extends Equatable {
  const WatchlistFailure();

  @override
  List<Object?> get props => [];
}

final class WatchlistNameEmpty extends WatchlistFailure {
  const WatchlistNameEmpty();
}

final class WatchlistNameTooLong extends WatchlistFailure {
  const WatchlistNameTooLong(this.maxLength);
  final int maxLength;

  @override
  List<Object?> get props => [maxLength];
}

final class WatchlistNameDuplicate extends WatchlistFailure {
  const WatchlistNameDuplicate(this.existingName);
  final String existingName;

  @override
  List<Object?> get props => [existingName];
}

final class WatchlistLimitReached extends WatchlistFailure {
  const WatchlistLimitReached(this.maxLists);
  final int maxLists;

  @override
  List<Object?> get props => [maxLists];
}

final class CannotDeleteLastWatchlist extends WatchlistFailure {
  const CannotDeleteLastWatchlist();
}

final class StockAlreadyInWatchlist extends WatchlistFailure {
  const StockAlreadyInWatchlist(this.symbol);
  final String symbol;

  @override
  List<Object?> get props => [symbol];
}

final class UnknownStock extends WatchlistFailure {
  const UnknownStock(this.symbol);
  final String symbol;

  @override
  List<Object?> get props => [symbol];
}

final class WatchlistNotFound extends WatchlistFailure {
  const WatchlistNotFound(this.id);
  final String id;

  @override
  List<Object?> get props => [id];
}

final class WatchlistSaveFailed extends WatchlistFailure {
  const WatchlistSaveFailed();
}
