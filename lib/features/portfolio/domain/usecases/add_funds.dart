import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/logging/app_logger.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/portfolio/domain/failures/funds_failure.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/services/funds_policy.dart';

/// Adds money to the wallet (PRD F5). Shares the portfolio's lock with
/// `PlaceOrder` so a deposit never overwrites an order.
class AddFunds {
  AddFunds({required this._portfolio, required this._lock});

  final PortfolioRepository _portfolio;
  final SerialLock _lock;

  /// Validates [rawAmount] against the current balance and saves. Returns
  /// the new balance.
  Future<Result<Money, FundsFailure>> call(String rawAmount) {
    return _lock.synchronized(() async {
      final current = _portfolio.current;
      switch (FundsPolicy.validate(rawAmount, current.balance)) {
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final amount):
          final balance = current.balance + amount;
          try {
            await _portfolio.save(current.copyWith(balance: balance));
          } on Object catch (error, stackTrace) {
            AppLogger.error(
              'Add funds save failed',
              name: 'portfolio',
              error: error,
              stackTrace: stackTrace,
            );
            return const Err(FundsSaveFailed());
          }
          return Ok(balance);
      }
    });
  }
}
