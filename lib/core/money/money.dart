import 'package:trading_app/core/money/rounding.dart';

/// An exact amount of Indian rupees, stored as whole paise (₹1 = 100 paise).
///
/// Money never uses `double`: every operation is integer arithmetic, so there
/// is no floating-point drift (`0.1 + 0.2` problems) anywhere in the app.
final class Money implements Comparable<Money> {
  const Money.paise(this.paise);

  /// Whole rupees, e.g. `Money.rupees(100000)` is ₹1,00,000.00.
  const Money.rupees(int rupees) : paise = rupees * 100;

  /// Parses a decimal rupee string exactly, without going through `double`.
  ///
  /// Accepts an optional leading `-`, thousands separators (`,`) and up to two
  /// decimal places: `"1412.60"`, `"1,412.6"`, `"-3.05"`, `"12"`.
  /// Throws [FormatException] for anything else.
  factory Money.parse(String text) {
    final cleaned = text.trim().replaceAll(',', '');
    final match = _pattern.firstMatch(cleaned);
    if (match == null) {
      throw FormatException('Not a valid rupee amount', text);
    }
    final negative = match.group(1) == '-';
    final rupees = int.parse(match.group(2)!);
    final fraction = (match.group(3) ?? '').padRight(2, '0');
    final paise = rupees * 100 + int.parse(fraction);
    return Money.paise(negative ? -paise : paise);
  }

  static final RegExp _pattern = RegExp(r'^(-)?(\d+)(?:\.(\d{1,2}))?$');

  static const Money zero = Money.paise(0);

  final int paise;

  bool get isZero => paise == 0;
  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;

  Money abs() => isNegative ? -this : this;

  Money operator +(Money other) => Money.paise(paise + other.paise);
  Money operator -(Money other) => Money.paise(paise - other.paise);
  Money operator -() => Money.paise(-paise);

  /// Price × quantity, exact. Used for order value and current value.
  Money times(int quantity) => Money.paise(paise * quantity);

  /// `this × numerator / denominator`, rounded half away from zero to the
  /// nearest paisa. Used to split cost basis proportionally on a sell.
  Money mulDiv(int numerator, int denominator) =>
      Money.paise(divideRounded(paise * numerator, denominator));

  bool operator <(Money other) => paise < other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  /// Plain debug form like `1412.60`. Use `InrFormatter` for display.
  @override
  String toString() {
    final sign = isNegative ? '-' : '';
    final absolute = paise.abs();
    final fraction = (absolute % 100).toString().padLeft(2, '0');
    return '$sign${absolute ~/ 100}.$fraction';
  }
}
