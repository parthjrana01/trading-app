import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';

/// Wallet balance, holdings and order history. Persisted as one document,
/// so an order updates all three atomically.
class Portfolio extends Equatable {
  Portfolio({
    required this.balance,
    Map<String, Holding> holdings = const {},
    List<Order> orders = const [],
  }) : holdings = Map.unmodifiable(holdings),
       orders = List.unmodifiable(orders);

  /// Starting state: ₹1,00,000 and nothing else (PRD D1).
  factory Portfolio.initial() => Portfolio(balance: startingBalance);

  static const Money startingBalance = Money.rupees(100000);

  final Money balance;

  /// Current holdings by symbol. Never contains a zero-quantity holding.
  final Map<String, Holding> holdings;

  /// Executed orders, newest first.
  final List<Order> orders;

  Holding? holdingOf(String symbol) => holdings[symbol];

  Portfolio copyWith({
    Money? balance,
    Map<String, Holding>? holdings,
    List<Order>? orders,
  }) {
    return Portfolio(
      balance: balance ?? this.balance,
      holdings: holdings ?? this.holdings,
      orders: orders ?? this.orders,
    );
  }

  @override
  List<Object?> get props => [balance, holdings, orders];
}
