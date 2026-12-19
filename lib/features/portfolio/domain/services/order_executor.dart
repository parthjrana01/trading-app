import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/failures/order_failure.dart';

/// The outcome of executing an order: the new portfolio and the order record.
typedef Execution = ({Portfolio portfolio, Order order});

/// Pure order math: validation and the resulting portfolio. No I/O, so the
/// ticket can validate live and the use case can execute with the same rules.
abstract final class OrderExecutor {
  /// Checks balance (buy) or held quantity (sell) at [price].
  static OrderFailure? validate(
    Portfolio portfolio, {
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money price,
  }) {
    switch (side) {
      case OrderSide.buy:
        final value = price.times(quantity);
        if (value > portfolio.balance) {
          return InsufficientFunds(
            required: value,
            available: portfolio.balance,
          );
        }
        return null;
      case OrderSide.sell:
        final holding = portfolio.holdingOf(symbol);
        if (holding == null) return NoHolding(symbol);
        if (quantity > holding.quantity) {
          return InsufficientHoldings(held: holding.quantity);
        }
        return null;
    }
  }

  /// Executes an order at [price].
  ///
  /// Buy: balance decreases by `price × qty`; the holding's quantity and
  /// total cost increase (so the average cost is re-weighted).
  /// Sell: balance increases by `price × qty`; cost basis is removed
  /// proportionally (average cost unchanged); the holding is deleted when
  /// its quantity reaches zero.
  static Result<Execution, OrderFailure> execute(
    Portfolio portfolio, {
    required String id,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money price,
    required DateTime at,
  }) {
    final failure = validate(
      portfolio,
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
    );
    if (failure != null) return Err(failure);

    final value = price.times(quantity);
    final holdings = Map.of(portfolio.holdings);
    final existing = holdings[symbol];
    final Money balance;
    Money? realizedPnl;

    switch (side) {
      case OrderSide.buy:
        balance = portfolio.balance - value;
        holdings[symbol] = Holding(
          symbol: symbol,
          quantity: (existing?.quantity ?? 0) + quantity,
          totalCost: (existing?.totalCost ?? Money.zero) + value,
        );
      case OrderSide.sell:
        final held = existing!; // validated above
        final costRemoved = held.totalCost.mulDiv(quantity, held.quantity);
        realizedPnl = value - costRemoved;
        balance = portfolio.balance + value;
        final remaining = held.quantity - quantity;
        if (remaining == 0) {
          holdings.remove(symbol);
        } else {
          holdings[symbol] = Holding(
            symbol: symbol,
            quantity: remaining,
            totalCost: held.totalCost - costRemoved,
          );
        }
    }

    final order = Order(
      id: id,
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
      value: value,
      balanceAfter: balance,
      realizedPnl: realizedPnl,
      executedAt: at,
    );
    return Ok((
      portfolio: portfolio.copyWith(
        balance: balance,
        holdings: holdings,
        orders: [order, ...portfolio.orders],
      ),
      order: order,
    ));
  }
}
