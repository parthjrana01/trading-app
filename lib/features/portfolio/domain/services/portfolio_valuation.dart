import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';

/// One holding valued at a given LTP.
class HoldingValuation extends Equatable {
  HoldingValuation(this.holding, this.ltp)
    : currentValue = holding.currentValue(ltp),
      pnl = holding.pnl(ltp),
      pnlPercent = holding.pnlPercent(ltp);

  final Holding holding;
  final Money ltp;
  final Money currentValue;
  final Money pnl;
  final Percent pnlPercent;

  String get symbol => holding.symbol;
  int get quantity => holding.quantity;
  Money get averageCost => holding.averageCost;
  Money get invested => holding.totalCost;

  @override
  List<Object?> get props => [holding, ltp];
}

/// Portfolio totals. Always the exact sum of the rows it was built from.
class PortfolioTotals extends Equatable {
  const PortfolioTotals({
    required this.invested,
    required this.currentValue,
    required this.pnl,
    required this.pnlPercent,
  });

  factory PortfolioTotals.of(Iterable<HoldingValuation> rows) {
    var invested = Money.zero;
    var current = Money.zero;
    for (final row in rows) {
      invested += row.invested;
      current += row.currentValue;
    }
    final pnl = current - invested;
    return PortfolioTotals(
      invested: invested,
      currentValue: current,
      pnl: pnl,
      // Total P&L over total invested, not an average of row percentages.
      pnlPercent: Percent.ofChange(pnl, invested),
    );
  }

  static const PortfolioTotals zero = PortfolioTotals(
    invested: Money.zero,
    currentValue: Money.zero,
    pnl: Money.zero,
    pnlPercent: Percent.zero,
  );

  final Money invested;
  final Money currentValue;
  final Money pnl;
  final Percent pnlPercent;

  @override
  List<Object?> get props => [invested, currentValue, pnl, pnlPercent];
}
