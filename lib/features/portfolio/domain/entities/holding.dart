import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';

/// Shares of one stock currently owned.
///
/// Stores the exact [totalCost] rather than an average price: an average can
/// be a fraction of a paisa (₹1,000 / 3 shares), a total never is. The
/// average is derived for display only.
class Holding extends Equatable {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.totalCost,
  }) : assert(quantity > 0, 'a holding always has at least one share');

  final String symbol;
  final int quantity;

  /// What was paid for the shares still held (invested amount).
  final Money totalCost;

  /// Average cost per share, rounded to the paisa. Display only.
  Money get averageCost => totalCost.mulDiv(1, quantity);

  Money currentValue(Money ltp) => ltp.times(quantity);

  Money pnl(Money ltp) => currentValue(ltp) - totalCost;

  Percent pnlPercent(Money ltp) => Percent.ofChange(pnl(ltp), totalCost);

  @override
  List<Object?> get props => [symbol, quantity, totalCost];
}
