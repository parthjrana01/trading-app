/// Integer division of [numerator] by [denominator], rounding half away from
/// zero (`5 / 2 = 3`, `-5 / 2 = -3`, `4 / 3 = 1`).
///
/// All money and percent math goes through this so rounding is consistent
/// and never touches floating point.
int divideRounded(int numerator, int denominator) {
  if (denominator == 0) {
    throw ArgumentError.value(denominator, 'denominator', 'must not be zero');
  }
  if (denominator < 0) {
    numerator = -numerator;
    denominator = -denominator;
  }
  final quotient = numerator ~/ denominator;
  final remainder = numerator.remainder(denominator);
  if (remainder.abs() * 2 >= denominator) {
    return numerator.isNegative ? quotient - 1 : quotient + 1;
  }
  return quotient;
}
