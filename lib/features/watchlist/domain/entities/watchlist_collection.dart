import 'package:equatable/equatable.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';

/// All of the user's watchlists plus which one is selected.
///
/// Invariant: [lists] is never empty and [selectedId] names one of them.
class WatchlistCollection extends Equatable {
  WatchlistCollection({
    required List<Watchlist> lists,
    required this.selectedId,
  }) : assert(lists.isNotEmpty, 'at least one watchlist must exist'),
       assert(
         lists.any((list) => list.id == selectedId),
         'selectedId must name an existing watchlist',
       ),
       lists = List.unmodifiable(lists);

  final List<Watchlist> lists;
  final String selectedId;

  Watchlist get selected => lists.firstWhere((list) => list.id == selectedId);

  Watchlist? byId(String id) {
    for (final list in lists) {
      if (list.id == id) return list;
    }
    return null;
  }

  int indexOf(String id) => lists.indexWhere((list) => list.id == id);

  /// Returns a copy with [updated] replacing the list with the same id.
  WatchlistCollection replace(Watchlist updated) {
    return WatchlistCollection(
      lists: [for (final list in lists) list.id == updated.id ? updated : list],
      selectedId: selectedId,
    );
  }

  WatchlistCollection copyWith({List<Watchlist>? lists, String? selectedId}) {
    return WatchlistCollection(
      lists: lists ?? this.lists,
      selectedId: selectedId ?? this.selectedId,
    );
  }

  @override
  List<Object?> get props => [lists, selectedId];
}
