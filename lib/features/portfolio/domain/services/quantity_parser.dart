import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/portfolio/domain/failures/order_failure.dart';

/// Parses the quantity typed on the order ticket.
///
/// Only whole, positive numbers up to [maxQuantity] are valid: fractional
/// (`2.5`), negative (`-3`), zero and non-numeric input are rejected.
abstract final class QuantityParser {
  static const int maxQuantity = 100000;

  static final RegExp _digits = RegExp(r'^\d+$');

  static Result<int, OrderFailure> parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return const Err(QuantityEmpty());
    if (text.startsWith('-')) return const Err(QuantityTooSmall());
    if (!_digits.hasMatch(text)) return const Err(QuantityNotWholeNumber());
    // Very long digit strings would overflow; they are too large anyway.
    if (text.length > maxQuantity.toString().length) {
      return const Err(QuantityTooLarge(maxQuantity));
    }
    final quantity = int.parse(text);
    if (quantity < 1) return const Err(QuantityTooSmall());
    if (quantity > maxQuantity) return const Err(QuantityTooLarge(maxQuantity));
    return Ok(quantity);
  }
}
