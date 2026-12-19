import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';

enum OrderSide {
  buy,
  sell;

  String get label => this == buy ? 'BUY' : 'SELL';
}

/// An executed market order.
class Order extends Equatable {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.value,
    required this.balanceAfter,
    required this.executedAt,
    this.realizedPnl,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// LTP at the moment of execution.
  final Money price;

  /// `price × quantity`.
  final Money value;

  /// Wallet balance right after this order.
  final Money balanceAfter;

  /// Profit or loss locked in by a sell; `null` for buys.
  final Money? realizedPnl;

  final DateTime executedAt;

  @override
  List<Object?> get props => [
    id,
    symbol,
    side,
    quantity,
    price,
    value,
    balanceAfter,
    realizedPnl,
    executedAt,
  ];
}
