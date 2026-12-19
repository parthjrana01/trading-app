import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/id/id_generator.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/usecases/place_order.dart';
import 'package:trading_app/features/portfolio/presentation/pages/order_ticket_page.dart';

import '../../../helpers/fake_market_data_repository.dart';
import '../../../helpers/fake_portfolio_repository.dart';

void main() {
  late FakeMarketDataRepository market;
  late FakePortfolioRepository portfolio;
  late List<Order> executed;

  Future<void> pumpTicket(
    WidgetTester tester, {
    String symbol = 'RELIANCE',
    Portfolio? initial,
  }) async {
    market = FakeMarketDataRepository(
      prices: {'RELIANCE': Money.parse('1425.00')},
    );
    portfolio = FakePortfolioRepository(initial);
    executed = [];
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<MarketDataRepository>.value(value: market),
          RepositoryProvider<PortfolioRepository>.value(value: portfolio),
          RepositoryProvider.value(
            value: PlaceOrder(
              portfolio: portfolio,
              marketData: market,
              ids: SequentialIdGenerator('o'),
              lock: SerialLock(),
              clock: FixedClock(DateTime(2026, 12, 19, 10, 42)),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: OrderTicketPage(
            symbol: symbol,
            onExecuted: (_, order) => executed.add(order),
          ),
        ),
      ),
    );
  }

  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  FilledButton submit(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byKey(const Key('ticket-submit')));

  testWidgets('shows live LTP and order value', (tester) async {
    await pumpTicket(tester);
    expect(textOf(tester, 'ticket-ltp'), '₹1,425.00');
    expect(textOf(tester, 'ticket-value'), '₹1,425.00');
    expect(find.text('BUY 1 RELIANCE'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('ticket-quantity')), '10');
    market.tick('RELIANCE', Money.parse('1426.35'));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'ticket-ltp'), '₹1,426.35');
    expect(textOf(tester, 'ticket-value'), '₹14,263.50');
    expect(find.text('BUY 10 RELIANCE'), findsOneWidget);
  });

  testWidgets('invalid quantity shows inline error, disables submit', (
    tester,
  ) async {
    await pumpTicket(tester);
    await tester.enterText(find.byKey(const Key('ticket-quantity')), '2.5');
    await tester.pumpAndSettle();
    expect(textOf(tester, 'ticket-error'), 'Quantity must be a whole number');
    expect(submit(tester).onPressed, isNull);
  });

  testWidgets('insufficient balance message names both amounts', (
    tester,
  ) async {
    await pumpTicket(tester, initial: Portfolio(balance: Money.parse('5000')));
    await tester.enterText(find.byKey(const Key('ticket-quantity')), '4');
    await tester.pumpAndSettle();
    expect(
      textOf(tester, 'ticket-error'),
      'Insufficient balance. Need ₹5,700.00, available ₹5,000.00.',
    );
  });

  testWidgets('steppers update the field', (tester) async {
    await pumpTicket(tester);
    await tester.tap(find.byKey(const Key('ticket-plus')));
    await tester.tap(find.byKey(const Key('ticket-plus')));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.byKey(const Key('ticket-quantity')),
    );
    expect(field.controller!.text, '3');
    expect(textOf(tester, 'ticket-value'), '₹4,275.00');
  });

  testWidgets('submitting executes at the LTP and reports the order', (
    tester,
  ) async {
    await pumpTicket(tester);
    await tester.enterText(find.byKey(const Key('ticket-quantity')), '2');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ticket-submit')));
    // The spinner keeps animating until the router replaces the page, so
    // pump frames instead of settling.
    await tester.pump();
    await tester.pump();
    expect(executed, hasLength(1));
    expect(executed.single.value, Money.parse('2850.00'));
    expect(portfolio.current.balance, Money.parse('97150.00'));
  });

  testWidgets('sell side shows the holding line', (tester) async {
    await pumpTicket(tester);
    await tester.tap(find.text('SELL'));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'ticket-error'), "You don't hold any RELIANCE");
    expect(find.text('Holding'), findsOneWidget);
    expect(find.text('SELL 1 RELIANCE'), findsOneWidget);
  });

  testWidgets('unknown symbol shows a not-found screen', (tester) async {
    await pumpTicket(tester, symbol: 'NOPE');
    expect(find.text('Stock not found'), findsOneWidget);
  });
}
