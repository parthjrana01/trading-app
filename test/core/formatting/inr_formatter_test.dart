import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';

void main() {
  const m = InrFormatter.minus;

  group('groupIndian', () {
    test('groups last three digits then pairs', () {
      expect(InrFormatter.groupIndian(0), '0');
      expect(InrFormatter.groupIndian(999), '999');
      expect(InrFormatter.groupIndian(1000), '1,000');
      expect(InrFormatter.groupIndian(99999), '99,999');
      expect(InrFormatter.groupIndian(100000), '1,00,000');
      expect(InrFormatter.groupIndian(1234567), '12,34,567');
      expect(InrFormatter.groupIndian(10000000), '1,00,00,000');
      expect(InrFormatter.groupIndian(123456789), '12,34,56,789');
    });
  });

  group('money', () {
    test('formats with symbol and two decimals', () {
      expect(InrFormatter.money(const Money.rupees(100000)), '₹1,00,000.00');
      expect(InrFormatter.money(Money.parse('1412.60')), '₹1,412.60');
      expect(InrFormatter.money(Money.parse('0.05')), '₹0.05');
      expect(InrFormatter.money(Money.zero), '₹0.00');
      expect(InrFormatter.money(Money.parse('-3.05')), '$m₹3.05');
    });

    test('signedMoney adds explicit sign', () {
      expect(InrFormatter.signedMoney(Money.parse('12.5')), '+₹12.50');
      expect(InrFormatter.signedMoney(Money.parse('-244.25')), '$m₹244.25');
      expect(InrFormatter.signedMoney(Money.zero), '₹0.00');
    });
  });

  group('price', () {
    test('formats without symbol', () {
      expect(InrFormatter.price(Money.parse('3668.40')), '3,668.40');
      expect(InrFormatter.signedPrice(Money.parse('12.40')), '+12.40');
      expect(InrFormatter.signedPrice(Money.parse('-0.05')), '${m}0.05');
      expect(InrFormatter.signedPrice(Money.zero), '0.00');
    });
  });

  group('signedPercent', () {
    test('formats basis points', () {
      expect(InrFormatter.signedPercent(const Percent(124)), '+1.24%');
      expect(InrFormatter.signedPercent(const Percent(-40)), '${m}0.40%');
      expect(InrFormatter.signedPercent(const Percent(5)), '+0.05%');
      expect(InrFormatter.signedPercent(Percent.zero), '0.00%');
      expect(InrFormatter.signedPercent(const Percent(-12345)), '${m}123.45%');
    });
  });

  group('quantity', () {
    test('groups without decimals', () {
      expect(InrFormatter.quantity(1250), '1,250');
      expect(InrFormatter.quantity(100000), '1,00,000');
      expect(InrFormatter.quantity(7), '7');
    });
  });
}
