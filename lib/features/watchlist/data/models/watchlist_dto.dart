import 'package:trading_app/features/market/domain/stock_catalog.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';

/// JSON mapping for the persisted watchlist document.
///
/// ```json
/// {"schemaVersion": 1, "selectedId": "a",
///  "lists": [{"id": "a", "name": "Banks", "symbols": ["SBIN"]}]}
/// ```
abstract final class WatchlistDto {
  static const int schemaVersion = 1;

  static Map<String, Object?> toJson(WatchlistCollection collection) => {
    'schemaVersion': schemaVersion,
    'selectedId': collection.selectedId,
    'lists': [
      for (final list in collection.lists)
        {'id': list.id, 'name': list.name, 'symbols': list.symbols},
    ],
  };

  /// Parses and sanitises a stored document: unknown or duplicate symbols
  /// and malformed lists are dropped, and a missing selection falls back to
  /// the first list. Throws [FormatException] if nothing usable remains.
  static WatchlistCollection fromJson(Object? json) {
    if (json is! Map<String, Object?> ||
        json['schemaVersion'] != schemaVersion) {
      throw const FormatException('Unexpected watchlist document shape');
    }
    final rawLists = json['lists'];
    if (rawLists is! List<Object?>) {
      throw const FormatException('Missing lists');
    }

    final lists = <Watchlist>[];
    final ids = <String>{};
    for (final raw in rawLists) {
      if (raw is! Map<String, Object?>) continue;
      final id = raw['id'];
      final name = raw['name'];
      final symbols = raw['symbols'];
      if (id is! String || name is! String || !ids.add(id)) continue;
      final unique = <String>{
        if (symbols is List<Object?>)
          for (final symbol in symbols)
            if (symbol is String && StockCatalog.contains(symbol)) symbol,
      };
      lists.add(Watchlist(id: id, name: name, symbols: unique.toList()));
    }
    if (lists.isEmpty) throw const FormatException('No valid watchlists');

    final selectedId = json['selectedId'];
    return WatchlistCollection(
      lists: lists,
      selectedId: selectedId is String && ids.contains(selectedId)
          ? selectedId
          : lists.first.id,
    );
  }
}
