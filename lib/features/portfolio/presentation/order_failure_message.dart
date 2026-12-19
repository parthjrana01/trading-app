import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/features/portfolio/domain/failures/funds_failure.dart';
import 'package:trading_app/features/portfolio/domain/failures/order_failure.dart';

/// User-facing text for each order failure (PRD F4 validation table).
extension OrderFailureMessage on OrderFailure {
  String get message => switch (this) {
    QuantityEmpty() => 'Enter quantity',
    QuantityNotWholeNumber() => 'Quantity must be a whole number',
    QuantityTooSmall() => 'Quantity must be at least 1',
    QuantityTooLarge(:final max) =>
      'Max quantity per order is ${InrFormatter.quantity(max)}',
    InsufficientFunds(:final required, :final available) =>
      'Insufficient balance. Need ${InrFormatter.money(required)}, '
          'available ${InrFormatter.money(available)}.',
    NoHolding(:final symbol) => "You don't hold any $symbol",
    InsufficientHoldings(:final held) =>
      'You only hold ${InrFormatter.quantity(held)} '
          '${held == 1 ? 'share' : 'shares'}',
    UnknownSymbol(:final symbol) => '$symbol is not available',
    OrderSaveFailed() => 'Could not place the order. Please try again.',
  };

  /// Text for a submit that was rejected after the form looked valid: the
  /// only inputs that can change in between are the price and the portfolio.
  String submitMessage(int quantity) => switch (this) {
    InsufficientFunds(:final required) =>
      'Price moved to ${InrFormatter.money(required.mulDiv(1, quantity))} '
          '— insufficient balance.',
    _ => message,
  };
}

/// User-facing text for each add-funds failure.
extension FundsFailureMessage on FundsFailure {
  String get message => switch (this) {
    AmountEmpty() => 'Enter an amount',
    AmountNotWholeRupees() => 'Enter a whole rupee amount',
    AmountBelowMinimum(:final minimum) =>
      'Minimum is ${InrFormatter.money(minimum)}',
    AmountAboveMaximum(:final maximum) =>
      'Maximum per deposit is ${InrFormatter.money(maximum)}',
    BalanceCapExceeded(:final cap) =>
      'Wallet balance cannot exceed ${InrFormatter.money(cap)}',
    FundsSaveFailed() => 'Could not add funds. Please try again.',
  };
}
