import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';

/// Expected reasons an order is rejected.
sealed class OrderFailure extends Equatable {
  const OrderFailure();

  @override
  List<Object?> get props => [];
}

final class QuantityEmpty extends OrderFailure {
  const QuantityEmpty();
}

final class QuantityNotWholeNumber extends OrderFailure {
  const QuantityNotWholeNumber();
}

final class QuantityTooSmall extends OrderFailure {
  const QuantityTooSmall();
}

final class QuantityTooLarge extends OrderFailure {
  const QuantityTooLarge(this.max);
  final int max;

  @override
  List<Object?> get props => [max];
}

final class InsufficientFunds extends OrderFailure {
  const InsufficientFunds({required this.required, required this.available});
  final Money required;
  final Money available;

  @override
  List<Object?> get props => [required, available];
}

final class NoHolding extends OrderFailure {
  const NoHolding(this.symbol);
  final String symbol;

  @override
  List<Object?> get props => [symbol];
}

final class InsufficientHoldings extends OrderFailure {
  const InsufficientHoldings({required this.held});
  final int held;

  @override
  List<Object?> get props => [held];
}

final class UnknownSymbol extends OrderFailure {
  const UnknownSymbol(this.symbol);
  final String symbol;

  @override
  List<Object?> get props => [symbol];
}

final class OrderSaveFailed extends OrderFailure {
  const OrderSaveFailed();
}
