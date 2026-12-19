import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';

/// A tradable stock. [basePrice] is the previous close that daily change is
/// measured against.
class Stock extends Equatable {
  const Stock({
    required this.symbol,
    required this.name,
    required this.basePrice,
  });

  final String symbol;
  final String name;
  final Money basePrice;

  @override
  List<Object?> get props => [symbol, name, basePrice];
}
