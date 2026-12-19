import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/failures/funds_failure.dart';
import 'package:trading_app/features/portfolio/domain/failures/order_failure.dart';
import 'package:trading_app/features/portfolio/domain/services/funds_policy.dart';
import 'package:trading_app/features/portfolio/domain/services/order_executor.dart';
import 'package:trading_app/features/portfolio/domain/services/portfolio_valuation.dart';
import 'package:trading_app/features/portfolio/domain/services/quantity_parser.dart';

Money rs(String value) => Money.parse(value);

void main() {
  final at = DateTime(2026, 12, 19, 10, 42);
  var nextId = 0;

  Result<Execution, OrderFailure> run(
    Portfolio p,
    OrderSide side,
    String symbol,
    int qty,
    String price,
  ) => OrderExecutor.execute(
    p,
    id: 'o${++nextId}',
    symbol: symbol,
    side: side,
    quantity: qty,
    price: rs(price),
    at: at,
  );

  Portfolio ok(Result<Execution, OrderFailure> r) => r.valueOrNull!.portfolio;

  group('QuantityParser', () {
    test('accepts whole positive numbers', () {
      expect(QuantityParser.parse('10').valueOrNull, 10);
      expect(QuantityParser.parse(' 7 ').valueOrNull, 7);
      expect(QuantityParser.parse('100000').valueOrNull, 100000);
    });

    test('rejects empty, fractional, negative, zero, text and huge', () {
      expect(QuantityParser.parse('').failureOrNull, const QuantityEmpty());
      expect(
        QuantityParser.parse('2.5').failureOrNull,
        const QuantityNotWholeNumber(),
      );
      expect(
        QuantityParser.parse('1e3').failureOrNull,
        const QuantityNotWholeNumber(),
      );
      expect(
        QuantityParser.parse('abc').failureOrNull,
        const QuantityNotWholeNumber(),
      );
      expect(
        QuantityParser.parse('-3').failureOrNull,
        const QuantityTooSmall(),
      );
      expect(QuantityParser.parse('0').failureOrNull, const QuantityTooSmall());
      expect(
        QuantityParser.parse('000').failureOrNull,
        const QuantityTooSmall(),
      );
      expect(
        QuantityParser.parse('100001').failureOrNull,
        const QuantityTooLarge(100000),
      );
      expect(
        QuantityParser.parse('99999999999999999999999').failureOrNull,
        const QuantityTooLarge(100000),
      );
    });
  });

  group('OrderExecutor buy', () {
    test('creates a holding and debits the exact value', () {
      final r = run(
        Portfolio.initial(),
        OrderSide.buy,
        'RELIANCE',
        6,
        '1380.00',
      );
      final p = ok(r);
      expect(p.balance, rs('91720.00'));
      expect(
        p.holdingOf('RELIANCE'),
        Holding(symbol: 'RELIANCE', quantity: 6, totalCost: rs('8280.00')),
      );
      final order = r.valueOrNull!.order;
      expect(order.value, rs('8280.00'));
      expect(order.balanceAfter, rs('91720.00'));
      expect(order.realizedPnl, isNull);
      expect(p.orders, [order]);
    });

    test('buying again re-weights the average cost', () {
      var p = ok(
        run(Portfolio.initial(), OrderSide.buy, 'RELIANCE', 6, '1380.00'),
      );
      p = ok(run(p, OrderSide.buy, 'RELIANCE', 4, '1405.00'));
      final h = p.holdingOf('RELIANCE')!;
      expect(h.quantity, 10);
      expect(h.totalCost, rs('13900.00'));
      expect(h.averageCost, rs('1390.00'));
      expect(p.orders.first.price, rs('1405.00'), reason: 'newest first');
    });

    test('blocks orders above the balance, allows exactly the balance', () {
      final p = Portfolio(balance: rs('14250.00'));
      expect(
        run(p, OrderSide.buy, 'RELIANCE', 11, '1425.00').failureOrNull,
        InsufficientFunds(required: rs('15675.00'), available: rs('14250.00')),
      );
      expect(
        ok(run(p, OrderSide.buy, 'RELIANCE', 10, '1425.00')).balance,
        Money.zero,
      );
    });
  });

  group('OrderExecutor sell', () {
    late Portfolio holding10;

    setUp(() {
      holding10 = ok(
        run(Portfolio.initial(), OrderSide.buy, 'RELIANCE', 10, '1390.00'),
      );
    });

    test(
      'partial sell credits proceeds, keeps average, records realized P&L',
      () {
        final r = run(holding10, OrderSide.sell, 'RELIANCE', 4, '1425.00');
        final p = ok(r);
        expect(p.balance, rs('86100.00') + rs('5700.00'));
        final h = p.holdingOf('RELIANCE')!;
        expect(h.quantity, 6);
        expect(h.totalCost, rs('8340.00'));
        expect(h.averageCost, rs('1390.00'));
        expect(r.valueOrNull!.order.realizedPnl, rs('140.00'));
      },
    );

    test('selling everything removes the holding', () {
      final p = ok(run(holding10, OrderSide.sell, 'RELIANCE', 10, '1380.00'));
      expect(p.holdingOf('RELIANCE'), isNull);
      expect(p.holdings, isEmpty);
      expect(p.orders.first.realizedPnl, rs('-100.00'));
    });

    test('uneven cost split never leaves stray paise', () {
      // ₹1,000 for 3 shares: sell 1, then 1, then 1.
      var p = Portfolio(
        balance: Money.zero,
        holdings: {
          'ITC': Holding(symbol: 'ITC', quantity: 3, totalCost: rs('1000.00')),
        },
      );
      p = ok(run(p, OrderSide.sell, 'ITC', 1, '400.00'));
      expect(p.holdingOf('ITC')!.totalCost, rs('666.67'));
      p = ok(run(p, OrderSide.sell, 'ITC', 1, '400.00'));
      expect(p.holdingOf('ITC')!.totalCost, rs('333.33'));
      final last = run(p, OrderSide.sell, 'ITC', 1, '400.00');
      expect(ok(last).holdingOf('ITC'), isNull);
      expect(last.valueOrNull!.order.realizedPnl, rs('66.67'));
    });

    test('blocks selling more than held or a stock not held', () {
      expect(
        run(holding10, OrderSide.sell, 'RELIANCE', 12, '1425.00').failureOrNull,
        const InsufficientHoldings(held: 10),
      );
      expect(
        run(holding10, OrderSide.sell, 'TCS', 1, '3200.00').failureOrNull,
        const NoHolding('TCS'),
      );
    });
  });

  group('FundsPolicy', () {
    final balance = rs('28335.00');

    test('accepts whole rupees with commas', () {
      expect(
        FundsPolicy.validate('50,000', balance).valueOrNull,
        const Money.rupees(50000),
      );
      expect(
        FundsPolicy.validate('100', balance).valueOrNull,
        const Money.rupees(100),
      );
    });

    test('rejects bad amounts', () {
      expect(
        FundsPolicy.validate('', balance).failureOrNull,
        const AmountEmpty(),
      );
      expect(
        FundsPolicy.validate('10.50', balance).failureOrNull,
        const AmountNotWholeRupees(),
      );
      expect(
        FundsPolicy.validate('-5', balance).failureOrNull,
        const AmountNotWholeRupees(),
      );
      expect(
        FundsPolicy.validate('99', balance).failureOrNull,
        const AmountBelowMinimum(Money.rupees(100)),
      );
      expect(
        FundsPolicy.validate('1000001', balance).failureOrNull,
        const AmountAboveMaximum(Money.rupees(1000000)),
      );
      expect(
        FundsPolicy.validate('1000000', rs('9500000.00')).failureOrNull,
        const BalanceCapExceeded(Money.rupees(10000000)),
      );
    });
  });

  group('PortfolioValuation', () {
    test('totals equal the sum of rows; total % uses total invested', () {
      // Numbers from the design mockups.
      final rows = [
        HoldingValuation(
          Holding(symbol: 'RELIANCE', quantity: 10, totalCost: rs('13900.00')),
          rs('1425.00'),
        ),
        HoldingValuation(
          Holding(symbol: 'LT', quantity: 4, totalCost: rs('14400.00')),
          rs('3668.40'),
        ),
        HoldingValuation(
          Holding(symbol: 'SBIN', quantity: 20, totalCost: rs('16110.00')),
          rs('818.35'),
        ),
        HoldingValuation(
          Holding(symbol: 'ICICIBANK', quantity: 8, totalCost: rs('11040.00')),
          rs('1371.80'),
        ),
        HoldingValuation(
          Holding(symbol: 'TCS', quantity: 5, totalCost: rs('16250.00')),
          rs('3201.15'),
        ),
      ];
      final totals = PortfolioTotals.of(rows);
      expect(totals.invested, rs('71700.00'));
      expect(totals.currentValue, rs('72270.75'));
      expect(totals.pnl, rs('570.75'));
      expect(totals.pnlPercent.basisPoints, 80);
      expect(rows.fold(Money.zero, (sum, r) => sum + r.pnl), totals.pnl);
      expect(rows[0].pnlPercent.basisPoints, 252);
      expect(rows[4].pnl, rs('-244.25'));
    });

    test('empty portfolio totals are zero', () {
      expect(PortfolioTotals.of(const []), PortfolioTotals.zero);
    });
  });
}
