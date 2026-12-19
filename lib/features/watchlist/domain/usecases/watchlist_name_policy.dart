import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';

/// Rules for watchlist names, shared by create, rename and the live
/// validation in the name dialog.
abstract final class WatchlistNamePolicy {
  static const int maxLength = 20;
  static const int maxLists = 10;

  /// Returns the trimmed name if valid. [excludeId] skips the list being
  /// renamed, so keeping its own name (or changing case) is allowed.
  static Result<String, WatchlistFailure> validate(
    String rawName,
    List<Watchlist> existing, {
    String? excludeId,
  }) {
    final name = rawName.trim();
    if (name.isEmpty) return const Err(WatchlistNameEmpty());
    if (name.length > maxLength) {
      return const Err(WatchlistNameTooLong(maxLength));
    }
    final lower = name.toLowerCase();
    for (final list in existing) {
      if (list.id != excludeId && list.name.toLowerCase() == lower) {
        return Err(WatchlistNameDuplicate(list.name));
      }
    }
    return Ok(name);
  }
}
