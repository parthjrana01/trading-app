import 'package:trading_app/core/id/id_generator.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_name_policy.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_use_case.dart';

/// Creates a watchlist and selects it.
final class CreateWatchlist extends WatchlistUseCase {
  const CreateWatchlist(super.repository, this._ids);

  final IdGenerator _ids;

  Future<WatchlistResult> call(String rawName) {
    final lists = current.lists;
    if (lists.length >= WatchlistNamePolicy.maxLists) {
      return commit(
        const Err(WatchlistLimitReached(WatchlistNamePolicy.maxLists)),
      );
    }
    final change = WatchlistNamePolicy.validate(rawName, lists)
        .fold<WatchlistResult>((name) {
          final created = Watchlist(id: _ids.next(), name: name);
          return Ok(
            current.copyWith(
              lists: [...lists, created],
              selectedId: created.id,
            ),
          );
        }, Err.new);
    return commit(change);
  }
}

/// Renames a watchlist.
final class RenameWatchlist extends WatchlistUseCase {
  const RenameWatchlist(super.repository);

  Future<WatchlistResult> call(String id, String rawName) {
    final change = find(id).fold<WatchlistResult>(
      (list) => WatchlistNamePolicy.validate(
        rawName,
        current.lists,
        excludeId: id,
      ).fold((name) => Ok(current.replace(list.copyWith(name: name))), Err.new),
      Err.new,
    );
    return commit(change);
  }
}

/// Deletes a watchlist. The last remaining one cannot be deleted. If the
/// selected list is deleted, its neighbour becomes selected.
final class DeleteWatchlist extends WatchlistUseCase {
  const DeleteWatchlist(super.repository);

  Future<WatchlistResult> call(String id) {
    final change = find(id).fold<WatchlistResult>((_) {
      final lists = current.lists;
      if (lists.length <= 1) return const Err(CannotDeleteLastWatchlist());
      final index = current.indexOf(id);
      final remaining = [...lists]..removeAt(index);
      final selectedId = current.selectedId == id
          ? remaining[index.clamp(0, remaining.length - 1)].id
          : current.selectedId;
      return Ok(current.copyWith(lists: remaining, selectedId: selectedId));
    }, Err.new);
    return commit(change);
  }
}

/// Selects which watchlist is shown (remembered across restarts).
final class SelectWatchlist extends WatchlistUseCase {
  const SelectWatchlist(super.repository);

  Future<WatchlistResult> call(String id) {
    if (current.selectedId == id) return Future.value(Ok(current));
    final change = find(id).fold<WatchlistResult>(
      (_) => Ok(current.copyWith(selectedId: id)),
      Err.new,
    );
    return commit(change);
  }
}
