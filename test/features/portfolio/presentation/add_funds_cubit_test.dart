import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/failures/funds_failure.dart';
import 'package:trading_app/features/portfolio/domain/usecases/add_funds.dart';
import 'package:trading_app/features/portfolio/presentation/cubit/add_funds_cubit.dart';

import '../../../helpers/fake_portfolio_repository.dart';

void main() {
  late FakePortfolioRepository portfolio;

  AddFundsCubit build() {
    portfolio = FakePortfolioRepository();
    return AddFundsCubit(
      addFunds: AddFunds(portfolio: portfolio, lock: SerialLock()),
      balance: portfolio.current.balance,
    );
  }

  test('an empty field shows no error but cannot submit', () async {
    final cubit = build();
    expect(cubit.state.error, isNull);
    expect(cubit.state.canSubmit, isFalse);
    await cubit.close();
  });

  test('validates live', () async {
    final cubit = build()..amountChanged('50');
    expect(cubit.state.error, const AmountBelowMinimum(Money.rupees(100)));
    cubit.amountChanged('12.5');
    expect(cubit.state.error, const AmountNotWholeRupees());
    cubit.amountChanged('2,500');
    expect(cubit.state.amount, const Money.rupees(2500));
    expect(cubit.state.canSubmit, isTrue);
    await cubit.close();
  });

  test('quick chips add to the typed amount', () async {
    final cubit = build()
      ..addQuick(const Money.rupees(10000))
      ..addQuick(const Money.rupees(50000));
    expect(cubit.state.rawAmount, '60000');
    cubit
      ..amountChanged('abc')
      ..addQuick(const Money.rupees(100000));
    expect(cubit.state.rawAmount, '100000');
    await cubit.close();
  });

  test('submit saves and completes with the new balance', () async {
    final cubit = build()..amountChanged('50000');
    await cubit.submit();
    expect(cubit.state.completed, (
      added: const Money.rupees(50000),
      balance: const Money.rupees(150000),
    ));
    expect(portfolio.current.balance, const Money.rupees(150000));
    expect(cubit.state.canSubmit, isFalse);
    await cubit.close();
  });

  test('a failed save shows an error and keeps the sheet open', () async {
    final cubit = build()..amountChanged('500');
    portfolio.failSavesWith = Exception('disk full');
    await cubit.submit();
    expect(cubit.state.completed, isNull);
    expect(cubit.state.error, const FundsSaveFailed());
    expect(portfolio.current, Portfolio.initial());
    await cubit.close();
  });
}
