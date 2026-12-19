import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';

/// Display formatting for rupee amounts, percentages and quantities.
///
/// Uses Indian digit grouping (`1,00,000.00`) and a real minus sign
/// (U+2212) so negative numbers line up with tabular figures.
abstract final class InrFormatter {
  static const String minus = '\u2212';
  static const String rupee = '₹';

  /// `₹1,00,000.00`, or `−₹3.05` for negative amounts.
  static String money(Money value) {
    final sign = value.isNegative ? minus : '';
    return '$sign$rupee${_amount(value.paise.abs())}';
  }

  /// `+₹12.50`, `−₹3.05` or `₹0.00`. Used for change and P&L.
  static String signedMoney(Money value) {
    if (value.isZero) return '$rupee${_amount(0)}';
    final sign = value.isNegative ? minus : '+';
    return '$sign$rupee${_amount(value.paise.abs())}';
  }

  /// `1,412.60` with no currency symbol, for dense price cells.
  static String price(Money value) {
    final sign = value.isNegative ? minus : '';
    return '$sign${_amount(value.paise.abs())}';
  }

  /// `+12.40`, `−3.20` or `0.00`, with no currency symbol.
  static String signedPrice(Money value) {
    if (value.isZero) return _amount(0);
    final sign = value.isNegative ? minus : '+';
    return '$sign${_amount(value.paise.abs())}';
  }

  /// `+1.24%`, `−0.40%` or `0.00%`.
  static String signedPercent(Percent value) {
    final bps = value.basisPoints;
    final sign = bps > 0 ? '+' : (bps < 0 ? minus : '');
    final absolute = bps.abs();
    final fraction = (absolute % 100).toString().padLeft(2, '0');
    return '$sign${absolute ~/ 100}.$fraction%';
  }

  /// `1,250` (Indian grouping, no decimals).
  static String quantity(int value) {
    final sign = value < 0 ? minus : '';
    return '$sign${groupIndian(value.abs())}';
  }

  /// Groups a non-negative integer the Indian way: `12345678` → `1,23,45,678`.
  static String groupIndian(int value) {
    assert(value >= 0, 'groupIndian expects a non-negative value');
    final digits = value.toString();
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final buffer = StringBuffer();
    final firstGroup = rest.length % 2;
    if (firstGroup > 0) buffer.write(rest.substring(0, firstGroup));
    for (var i = firstGroup; i < rest.length; i += 2) {
      if (buffer.isNotEmpty) buffer.write(',');
      buffer.write(rest.substring(i, i + 2));
    }
    return '$buffer,$lastThree';
  }

  static String _amount(int absolutePaise) {
    final rupees = groupIndian(absolutePaise ~/ 100);
    final paise = (absolutePaise % 100).toString().padLeft(2, '0');
    return '$rupees.$paise';
  }
}
