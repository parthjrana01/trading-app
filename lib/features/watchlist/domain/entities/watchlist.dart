import 'package:equatable/equatable.dart';

/// A user-named, ordered list of stock symbols (no duplicates).
class Watchlist extends Equatable {
  const Watchlist({
    required this.id,
    required this.name,
    this.symbols = const [],
  });

  final String id;
  final String name;
  final List<String> symbols;

  bool get isEmpty => symbols.isEmpty;

  bool contains(String symbol) => symbols.contains(symbol);

  Watchlist copyWith({String? name, List<String>? symbols}) {
    return Watchlist(
      id: id,
      name: name ?? this.name,
      symbols: symbols == null ? this.symbols : List.unmodifiable(symbols),
    );
  }

  @override
  List<Object?> get props => [id, name, symbols];
}
