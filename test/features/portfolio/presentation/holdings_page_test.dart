import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/presentation/pages/holdings_page.dart';

import '../../../helpers/fake_market_data_repository.dart';
import '../../../helpers/fake_portfolio_repository.dart';

void main() {
  late FakeMarketDataRepository market;
  late List<String> opened;
  late int exploreTaps;

  Future<void> pumpPage(
    WidgetTester tester, {
    Map<String, Holding> holdings = const {},
  }) async {
    market = FakeMarketDataRepository(
      prices: {
        'RELIANCE': Money.parse('1425.00'),
        'TCS': Money.parse('3201.15'),
      },
    );
    final portfolio = FakePortfolioRepository(
      Portfolio(balance: Money.parse('1000.00'), holdings: holdings),
    );
    opened = [];
    exploreTaps = 0;
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<MarketDataRepository>.value(value: market),
          RepositoryProvider<PortfolioRepository>.value(value: portfolio),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: HoldingsPage(
            onOpenTicket: (_, symbol) => opened.add(symbol),
            onExploreMarket: (_) => exploreTaps++,
          ),
        ),
      ),
    );
  }

  final twoHoldings = {
    'RELIANCE': Holding(
      symbol: 'RELIANCE',
      quantity: 10,
      totalCost: Money.parse('13900.00'),
    ),
    'TCS': Holding(
      symbol: 'TCS',
      quantity: 5,
      totalCost: Money.parse('16250.00'),
    ),
  };

  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  List<String> rowOrder(WidgetTester tester) => tester
      .widgetList<HoldingTile>(find.byType(HoldingTile))
      .map((tile) => tile.symbol)
      .toList();

  testWidgets('empty state offers to explore the market', (tester) async {
    await pumpPage(tester);
    expect(find.text('No holdings yet'), findsOneWidget);
    await tester.tap(find.text('Explore market'));
    expect(exploreTaps, 1);
  });

  testWidgets('summary and rows show live P&L and update on ticks', (
    tester,
  ) async {
    await pumpPage(tester, holdings: twoHoldings);
    expect(find.text('Holdings (2)'), findsOneWidget);
    expect(rowOrder(tester), ['RELIANCE', 'TCS']);
    expect(textOf(tester, 'holding-pnl-RELIANCE'), '+₹350.00');
    expect(textOf(tester, 'holding-pnl-TCS'), '−₹244.25');
    expect(textOf(tester, 'holdings-total-pnl'), '+₹105.75');
    expect(textOf(tester, 'holdings-total-pnl-percent'), '+0.35%');
    expect(find.text('10 qty · Avg ₹1,390.00'), findsOneWidget);

    market.tick('TCS', Money.parse('3300.00'));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'holding-pnl-TCS'), '+₹250.00');
    expect(textOf(tester, 'holdings-total-pnl'), '+₹600.00');
    expect(textOf(tester, 'holdings-current-value'), '₹30,750.00');
  });

  testWidgets('sort menu changes the order; tapping a row opens it', (
    tester,
  ) async {
    await pumpPage(tester, holdings: twoHoldings);
    await tester.tap(find.byKey(const Key('holdings-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('P&L: low to high'));
    await tester.pumpAndSettle();
    expect(rowOrder(tester), ['TCS', 'RELIANCE']);
    expect(find.text('Sort: P&L ↑'), findsOneWidget);

    await tester.tap(find.text('TCS'));
    expect(opened, ['TCS']);
  });
}
