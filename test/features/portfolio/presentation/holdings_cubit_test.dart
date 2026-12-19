import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/presentation/cubit/holdings_cubit.dart';

import '../../../helpers/fake_market_data_repository.dart';
import '../../../helpers/fake_portfolio_repository.dart';

Money rs(String value) => Money.parse(value);

Holding holding(String symbol, int quantity, String totalCost) =>
    Holding(symbol: symbol, quantity: quantity, totalCost: rs(totalCost));

void main() {
  late FakeMarketDataRepository market;
  late FakePortfolioRepository portfolio;

  // P&L at these prices: RELIANCE +350.00, SBIN +257.00, TCS −244.25.
  HoldingsCubit build({Map<String, Holding>? holdings}) {
    market = FakeMarketDataRepository(
      prices: {
        'RELIANCE': rs('1425.00'),
        'TCS': rs('3201.15'),
        'SBIN': rs('818.35'),
      },
    );
    portfolio = FakePortfolioRepository(
      Portfolio(
        balance: rs('10000.00'),
        holdings:
            holdings ??
            {
              'RELIANCE': holding('RELIANCE', 10, '13900.00'),
              'TCS': holding('TCS', 5, '16250.00'),
              'SBIN': holding('SBIN', 20, '16110.00'),
            },
      ),
    );
    return HoldingsCubit(portfolio: portfolio, marketData: market);
  }

  test('empty portfolio is the empty state', () async {
    final cubit = build(holdings: {});
    expect(cubit.state.isEmpty, isTrue);
    expect(cubit.state.totals.pnl, Money.zero);
    await cubit.close();
  });

  test('defaults to P&L high to low; totals equal the sum of rows', () async {
    final cubit = build();
    final state = cubit.state;
    expect(state.order, ['RELIANCE', 'SBIN', 'TCS']);
    expect(state.rows['TCS']!.valuation.pnl, rs('-244.25'));
    expect(state.totals.invested, rs('46260.00'));
    expect(state.totals.pnl, rs('362.75'));
    expect(
      state.totals.pnl,
      state.rows.values.fold(Money.zero, (sum, r) => sum + r.valuation.pnl),
    );
    await cubit.close();
  });

  test('ticks update values at once and re-order at most every 500 ms', () {
    fakeAsync((async) {
      final cubit = build();

      market.tick('TCS', rs('3400.00')); // TCS P&L → +750.00
      expect(cubit.state.rows['TCS']!.valuation.pnl, rs('750.00'));
      expect(cubit.state.order, ['TCS', 'RELIANCE', 'SBIN']);

      async.elapse(const Duration(milliseconds: 100));
      market.tick('SBIN', rs('900.00')); // SBIN P&L → +1,890.00
      expect(cubit.state.rows['SBIN']!.valuation.pnl, rs('1890.00'));
      expect(cubit.state.totals.pnl, rs('2990.00'));
      expect(cubit.state.order, [
        'TCS',
        'RELIANCE',
        'SBIN',
      ], reason: 'held back by the throttle');

      async.elapse(const Duration(milliseconds: 400));
      expect(cubit.state.order, ['SBIN', 'TCS', 'RELIANCE']);
      cubit.close();
      async.flushMicrotasks();
    });
  });

  test('ticks for stocks not held do not emit', () async {
    final cubit = build();
    final before = cubit.state;
    market.tick('INFY', rs('1600.00'));
    expect(identical(cubit.state, before), isTrue);
    await cubit.close();
  });

  test('changing sort re-orders immediately; ties broken by symbol', () async {
    final cubit = build()..setSort(HoldingsSort.symbol);
    expect(cubit.state.order, ['RELIANCE', 'SBIN', 'TCS']);
    cubit.setSort(HoldingsSort.pnlAsc);
    expect(cubit.state.order, ['TCS', 'SBIN', 'RELIANCE']);
    cubit.setSort(HoldingsSort.valueDesc);
    expect(cubit.state.order, ['SBIN', 'TCS', 'RELIANCE']);
    await cubit.close();
  });

  test('a new holding appears immediately in its sorted place', () async {
    final cubit = build();
    await portfolio.save(
      portfolio.current.copyWith(
        holdings: {
          ...portfolio.current.holdings,
          'ITC': holding('ITC', 100, '40000.00'), // P&L at 418.35: +1,835.00
        },
      ),
    );
    expect(cubit.state.order.first, 'ITC');
    expect(cubit.state.rows, hasLength(4));
    await cubit.close();
  });
}
