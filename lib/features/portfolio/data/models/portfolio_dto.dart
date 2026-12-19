import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/stock_catalog.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';

/// JSON mapping for the persisted portfolio document. Money is stored as
/// integer paise, so no value ever passes through a floating-point number.
///
/// ```json
/// {"schemaVersion": 1, "balancePaise": 8610000,
///  "holdings": [{"symbol": "TCS", "quantity": 5, "totalCostPaise": 1625000}],
///  "orders": [{"id": "…", "symbol": "TCS", "side": "buy", "quantity": 5,
///              "pricePaise": 325000, "valuePaise": 1625000,
///              "balanceAfterPaise": 8375000, "realizedPnlPaise": null,
///              "executedAt": "2026-12-19T10:42:00.000"}]}
/// ```
abstract final class PortfolioDto {
  static const int schemaVersion = 1;

  static Map<String, Object?> toJson(Portfolio portfolio) => {
    'schemaVersion': schemaVersion,
    'balancePaise': portfolio.balance.paise,
    'holdings': [
      for (final holding in portfolio.holdings.values)
        {
          'symbol': holding.symbol,
          'quantity': holding.quantity,
          'totalCostPaise': holding.totalCost.paise,
        },
    ],
    'orders': [
      for (final order in portfolio.orders)
        {
          'id': order.id,
          'symbol': order.symbol,
          'side': order.side.name,
          'quantity': order.quantity,
          'pricePaise': order.price.paise,
          'valuePaise': order.value.paise,
          'balanceAfterPaise': order.balanceAfter.paise,
          'realizedPnlPaise': order.realizedPnl?.paise,
          'executedAt': order.executedAt.toIso8601String(),
        },
    ],
  };

  /// Parses and sanitises a stored document. Malformed holdings and orders
  /// are dropped individually; a missing or negative balance makes the whole
  /// document unusable and throws [FormatException].
  static Portfolio fromJson(Object? json) {
    if (json is! Map<String, Object?> ||
        json['schemaVersion'] != schemaVersion) {
      throw const FormatException('Unexpected portfolio document shape');
    }
    final balance = json['balancePaise'];
    if (balance is! int || balance < 0) {
      throw const FormatException('Invalid balance');
    }

    final holdings = <String, Holding>{};
    for (final raw in _list(json['holdings'])) {
      final holding = _holding(raw);
      if (holding != null && !holdings.containsKey(holding.symbol)) {
        holdings[holding.symbol] = holding;
      }
    }

    return Portfolio(
      balance: Money.paise(balance),
      holdings: holdings,
      orders: [for (final raw in _list(json['orders'])) ?_order(raw)],
    );
  }

  static List<Object?> _list(Object? value) =>
      value is List<Object?> ? value : const [];

  static Holding? _holding(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final symbol = raw['symbol'];
    final quantity = raw['quantity'];
    final totalCost = raw['totalCostPaise'];
    if (symbol is! String ||
        !StockCatalog.contains(symbol) ||
        quantity is! int ||
        quantity <= 0 ||
        totalCost is! int ||
        totalCost < 0) {
      return null;
    }
    return Holding(
      symbol: symbol,
      quantity: quantity,
      totalCost: Money.paise(totalCost),
    );
  }

  static Order? _order(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final id = raw['id'];
    final symbol = raw['symbol'];
    final side = OrderSide.values.asNameMap()[raw['side']];
    final quantity = raw['quantity'];
    final price = raw['pricePaise'];
    final value = raw['valuePaise'];
    final balanceAfter = raw['balanceAfterPaise'];
    final realizedPnl = raw['realizedPnlPaise'];
    final executedAt = raw['executedAt'] is String
        ? DateTime.tryParse(raw['executedAt']! as String)
        : null;
    if (id is! String ||
        symbol is! String ||
        side == null ||
        quantity is! int ||
        quantity <= 0 ||
        price is! int ||
        value is! int ||
        balanceAfter is! int ||
        (realizedPnl != null && realizedPnl is! int) ||
        executedAt == null) {
      return null;
    }
    return Order(
      id: id,
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: Money.paise(price),
      value: Money.paise(value),
      balanceAfter: Money.paise(balanceAfter),
      realizedPnl: realizedPnl is int ? Money.paise(realizedPnl) : null,
      executedAt: executedAt,
    );
  }
}
