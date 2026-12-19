import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/id/id_generator.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/failures/funds_failure.dart';
import 'package:trading_app/features/portfolio/domain/failures/order_failure.dart';
import 'package:trading_app/features/portfolio/domain/usecases/add_funds.dart';
import 'package:trading_app/features/portfolio/domain/usecases/place_order.dart';

import '../../../helpers/fake_market_data_repository.dart';
import '../../../helpers/fake_portfolio_repository.dart';

void main() {
  late FakePortfolioRepository portfolio;
  late FakeMarketDataRepository market;
  late PlaceOrder placeOrder;
  late AddFunds addFunds;
  final clock = FixedClock(DateTime(2026, 12, 19, 10, 42));

  setUp(() {
    portfolio = FakePortfolioRepository();
    market = FakeMarketDataRepository(
      prices: {'RELIANCE': Money.parse('1425.00')},
    );
    final lock = SerialLock();
    placeOrder = PlaceOrder(
      portfolio: portfolio,
      marketData: market,
      ids: SequentialIdGenerator('o'),
      lock: lock,
      clock: clock,
    );
    addFunds = AddFunds(portfolio: portfolio, lock: lock);
  });

  group('PlaceOrder', () {
    test('executes at the LTP at submit and saves once', () async {
      final result = await placeOrder(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 10,
      );
      final order = result.valueOrNull!;
      expect(order.id, 'o-1');
      expect(order.price, Money.parse('1425.00'));
      expect(order.executedAt, clock.current);
      expect(portfolio.saveCount, 1);
      expect(portfolio.current.balance, Money.parse('85750.00'));
      expect(portfolio.current.orders, [order]);
    });

    test('uses a price that moved after the user looked at it', () async {
      // The ticket showed ₹1,425.00; a tick lands before submit.
      market.setSilently('RELIANCE', Money.parse('1426.35'));
      final order = (await placeOrder(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 2,
      )).valueOrNull!;
      expect(order.price, Money.parse('1426.35'));
      expect(order.value, Money.parse('2852.70'));
    });

    test('rejects with the failure and does not save', () async {
      final result = await placeOrder(
        symbol: 'RELIANCE',
        side: OrderSide.sell,
        quantity: 1,
      );
      expect(result.failureOrNull, const NoHolding('RELIANCE'));
      expect(portfolio.saveCount, 0);
    });

    test('unknown symbol is a failure, not a crash', () async {
      final result = await placeOrder(
        symbol: 'NOPE',
        side: OrderSide.buy,
        quantity: 1,
      );
      expect(result.failureOrNull, const UnknownSymbol('NOPE'));
    });

    test('a failed write leaves the portfolio untouched', () async {
      portfolio.failSavesWith = Exception('disk full');
      final result = await placeOrder(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 1,
      );
      expect(result.failureOrNull, const OrderSaveFailed());
      expect(portfolio.current, Portfolio.initial());
    });

    test('concurrent orders never double-spend the balance', () async {
      portfolio = FakePortfolioRepository(
        Portfolio(balance: Money.parse('2000.00')),
      )..saveDelay = const Duration(milliseconds: 5);
      placeOrder = PlaceOrder(
        portfolio: portfolio,
        marketData: market,
        ids: SequentialIdGenerator('o'),
        lock: SerialLock(),
        clock: clock,
      );
      final results = await Future.wait([
        placeOrder(symbol: 'RELIANCE', side: OrderSide.buy, quantity: 1),
        placeOrder(symbol: 'RELIANCE', side: OrderSide.buy, quantity: 1),
      ]);
      expect(results.first.isOk, isTrue);
      expect(results.last.failureOrNull, isA<InsufficientFunds>());
      expect(portfolio.current.balance, Money.parse('575.00'));
      expect(portfolio.current.holdingOf('RELIANCE')!.quantity, 1);
    });
  });

  group('AddFunds', () {
    test('adds whole rupees and returns the new balance', () async {
      final result = await addFunds('10,000');
      expect(result.valueOrNull, Money.parse('110000.00'));
      expect(portfolio.current.balance, Money.parse('110000.00'));
    });

    test('invalid amounts are not saved', () async {
      expect((await addFunds('50')).failureOrNull, isA<AmountBelowMinimum>());
      expect(portfolio.saveCount, 0);
    });

    test('a failed write reports FundsSaveFailed', () async {
      portfolio.failSavesWith = Exception('disk full');
      expect((await addFunds('100')).failureOrNull, const FundsSaveFailed());
      expect(portfolio.current.balance, Portfolio.startingBalance);
    });

    test('a deposit and an order in flight together both land', () async {
      portfolio.saveDelay = const Duration(milliseconds: 5);
      await Future.wait([
        placeOrder(symbol: 'RELIANCE', side: OrderSide.buy, quantity: 10),
        addFunds('1000'),
      ]);
      expect(portfolio.current.balance, Money.parse('86750.00'));
      expect(portfolio.current.orders, hasLength(1));
    });
  });
}
