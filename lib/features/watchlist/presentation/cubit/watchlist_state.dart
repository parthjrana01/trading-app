import 'package:equatable/equatable.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';

/// A one-shot message for the UI (snackbar). [id] makes each notice unique,
/// so the same message twice is still delivered twice.
sealed class WatchlistNotice extends Equatable {
  const WatchlistNotice(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

final class WatchlistFailureNotice extends WatchlistNotice {
  const WatchlistFailureNotice(super.id, this.failure);

  final WatchlistFailure failure;

  @override
  List<Object?> get props => [id, failure];
}

/// A stock was removed; carries what "Undo" needs to put it back.
final class StockRemovedNotice extends WatchlistNotice {
  const StockRemovedNotice(
    super.id, {
    required this.watchlistId,
    required this.symbol,
    required this.index,
  });

  final String watchlistId;
  final String symbol;
  final int index;

  @override
  List<Object?> get props => [id, watchlistId, symbol, index];
}

class WatchlistState extends Equatable {
  const WatchlistState({
    required this.collection,
    this.editing = false,
    this.notice,
  });

  final WatchlistCollection collection;

  /// Edit mode: remove buttons and drag handles.
  final bool editing;

  final WatchlistNotice? notice;

  Watchlist get selected => collection.selected;

  WatchlistState copyWith({
    WatchlistCollection? collection,
    bool? editing,
    WatchlistNotice? notice,
  }) {
    return WatchlistState(
      collection: collection ?? this.collection,
      editing: editing ?? this.editing,
      notice: notice ?? this.notice,
    );
  }

  @override
  List<Object?> get props => [collection, editing, notice];
}
