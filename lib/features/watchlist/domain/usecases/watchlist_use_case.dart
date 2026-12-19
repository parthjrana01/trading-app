import 'package:trading_app/core/logging/app_logger.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

typedef WatchlistResult = Result<WatchlistCollection, WatchlistFailure>;

/// Shared plumbing for watchlist use cases: compute a new collection with a
/// pure function, then persist it, mapping write errors to a failure.
abstract base class WatchlistUseCase {
  const WatchlistUseCase(this.repository);

  final WatchlistRepository repository;

  WatchlistCollection get current => repository.current;

  Future<WatchlistResult> commit(WatchlistResult change) async {
    switch (change) {
      case Err():
        return change;
      case Ok(:final value):
        try {
          await repository.save(value);
          return Ok(value);
        } on Object catch (error, stackTrace) {
          AppLogger.error(
            'Could not save watchlists',
            name: 'watchlist',
            error: error,
            stackTrace: stackTrace,
          );
          return const Err(WatchlistSaveFailed());
        }
    }
  }

  /// Looks up [id] in the current collection.
  Result<Watchlist, WatchlistFailure> find(String id) {
    final list = current.byId(id);
    return list == null ? Err(WatchlistNotFound(id)) : Ok(list);
  }
}
