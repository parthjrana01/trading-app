import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/rounding.dart';

/// A percentage stored as integer basis points (1 bp = 0.01%), so `+1.24%`
/// is `Percent(124)`.
///
/// Percentages are for display only; they are never fed back into money math.
final class Percent implements Comparable<Percent> {
  const Percent(this.basisPoints);

  /// `change / base × 100`, rounded half away from zero to 0.01%.
  /// Returns [zero] when [base] is zero (nothing to compare against).
  factory Percent.ofChange(Money change, Money base) {
    if (base.isZero) return zero;
    return Percent(divideRounded(change.paise * 10000, base.paise.abs()));
  }

  static const Percent zero = Percent(0);

  final int basisPoints;

  bool get isZero => basisPoints == 0;
  bool get isNegative => basisPoints < 0;
  bool get isPositive => basisPoints > 0;

  @override
  int compareTo(Percent other) => basisPoints.compareTo(other.basisPoints);

  @override
  bool operator ==(Object other) =>
      other is Percent && other.basisPoints == basisPoints;

  @override
  int get hashCode => basisPoints.hashCode;

  @override
  String toString() {
    final sign = isNegative ? '-' : '';
    final absolute = basisPoints.abs();
    return '$sign${absolute ~/ 100}.${(absolute % 100).toString().padLeft(2, '0')}%';
  }
}
