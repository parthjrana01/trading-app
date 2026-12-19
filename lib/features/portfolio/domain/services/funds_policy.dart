import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/portfolio/domain/failures/funds_failure.dart';

/// Rules for adding funds (PRD F5): whole rupees, ₹100 to ₹10,00,000 per
/// deposit, balance capped at ₹1,00,00,000.
abstract final class FundsPolicy {
  static const Money minimum = Money.rupees(100);
  static const Money maximum = Money.rupees(1000000);
  static const Money balanceCap = Money.rupees(10000000);

  static final RegExp _wholeRupees = RegExp(r'^\d+$');

  /// Parses [raw] (commas allowed) and checks it against [balance].
  static Result<Money, FundsFailure> validate(String raw, Money balance) {
    final text = raw.trim().replaceAll(',', '');
    if (text.isEmpty) return const Err(AmountEmpty());
    if (!_wholeRupees.hasMatch(text)) return const Err(AmountNotWholeRupees());
    // Longer than the maximum's digit count is above the maximum.
    if (text.length > 7) return const Err(AmountAboveMaximum(maximum));
    final amount = Money.rupees(int.parse(text));
    if (amount < minimum) return const Err(AmountBelowMinimum(minimum));
    if (amount > maximum) return const Err(AmountAboveMaximum(maximum));
    if (balance + amount > balanceCap) {
      return const Err(BalanceCapExceeded(balanceCap));
    }
    return Ok(amount);
  }
}
