import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';
import 'package:trading_app/core/money/rounding.dart';

void main() {
  group('divideRounded', () {
    test('rounds half away from zero', () {
      expect(divideRounded(5, 2), 3);
      expect(divideRounded(-5, 2), -3);
      expect(divideRounded(4, 3), 1);
      expect(divideRounded(-4, 3), -1);
      expect(divideRounded(5, 3), 2);
      expect(divideRounded(10, 5), 2);
    });

    test('handles negative denominators', () {
      expect(divideRounded(5, -2), -3);
      expect(divideRounded(-5, -2), 3);
    });

    test('throws on zero denominator', () {
      expect(() => divideRounded(1, 0), throwsArgumentError);
    });
  });

  group('Money.parse', () {
    test('parses exact decimal strings', () {
      expect(Money.parse('1412.60').paise, 141260);
      expect(Money.parse('1,412.6').paise, 141260);
      expect(Money.parse('12').paise, 1200);
      expect(Money.parse('0.05').paise, 5);
      expect(Money.parse('-3.05').paise, -305);
      expect(Money.parse(' 100000 ').paise, 10000000);
    });

    test('rejects invalid input', () {
      for (final bad in ['', 'abc', '1.234', '1.', '.5', '--1', '1e3', '₹10']) {
        expect(() => Money.parse(bad), throwsFormatException, reason: bad);
      }
    });
  });

  group('Money arithmetic', () {
    test('has no floating point drift', () {
      // The classic 0.1 + 0.2 case.
      expect(Money.parse('0.10') + Money.parse('0.20'), Money.parse('0.30'));
      var total = Money.zero;
      for (var i = 0; i < 1000; i++) {
        total += Money.parse('0.01');
      }
      expect(total, const Money.rupees(10));
    });

    test('times is exact', () {
      expect(Money.parse('1425.00').times(25), Money.parse('35625.00'));
      expect(Money.parse('3201.15').times(5), Money.parse('16005.75'));
    });

    test('mulDiv splits cost basis with half-up rounding', () {
      // ₹1,000.00 cost for 3 shares, sell 1 → ₹333.33.
      expect(const Money.rupees(1000).mulDiv(1, 3), Money.parse('333.33'));
      // ₹1,000.00 cost for 3 shares, sell 2 → ₹666.67.
      expect(const Money.rupees(1000).mulDiv(2, 3), Money.parse('666.67'));
    });

    test('comparison and sign helpers', () {
      final a = Money.parse('10.00');
      final b = Money.parse('10.05');
      expect(a < b, isTrue);
      expect(b >= a, isTrue);
      expect((a - b).isNegative, isTrue);
      expect((a - b).abs(), const Money.paise(5));
      expect(Money.zero.isZero, isTrue);
    });

    test('equality and toString', () {
      expect(const Money.paise(141260), Money.parse('1412.60'));
      expect(const Money.paise(141260).toString(), '1412.60');
      expect(const Money.paise(-5).toString(), '-0.05');
    });
  });

  group('Percent', () {
    test('ofChange computes basis points', () {
      // (1425.00 - 1412.60) / 1412.60 = 0.8778% → 0.88%
      final change = Money.parse('1425.00') - Money.parse('1412.60');
      expect(Percent.ofChange(change, Money.parse('1412.60')).basisPoints, 88);
      // -14.65 / 3215.80 = -0.4556% → -0.46%
      expect(
        Percent.ofChange(
          Money.parse('-14.65'),
          Money.parse('3215.80'),
        ).basisPoints,
        -46,
      );
    });

    test('zero base returns zero', () {
      expect(Percent.ofChange(const Money.rupees(5), Money.zero), Percent.zero);
    });

    test('toString', () {
      expect(const Percent(124).toString(), '1.24%');
      expect(const Percent(-40).toString(), '-0.40%');
      expect(const Percent(5).toString(), '0.05%');
    });
  });
}
