import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';

/// Expected reasons an "add funds" request is rejected.
sealed class FundsFailure extends Equatable {
  const FundsFailure();

  @override
  List<Object?> get props => [];
}

final class AmountEmpty extends FundsFailure {
  const AmountEmpty();
}

final class AmountNotWholeRupees extends FundsFailure {
  const AmountNotWholeRupees();
}

final class AmountBelowMinimum extends FundsFailure {
  const AmountBelowMinimum(this.minimum);
  final Money minimum;

  @override
  List<Object?> get props => [minimum];
}

final class AmountAboveMaximum extends FundsFailure {
  const AmountAboveMaximum(this.maximum);
  final Money maximum;

  @override
  List<Object?> get props => [maximum];
}

final class BalanceCapExceeded extends FundsFailure {
  const BalanceCapExceeded(this.cap);
  final Money cap;

  @override
  List<Object?> get props => [cap];
}

final class FundsSaveFailed extends FundsFailure {
  const FundsSaveFailed();
}
