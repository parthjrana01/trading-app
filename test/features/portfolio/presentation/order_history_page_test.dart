import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/di/service_locator.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/presentation/pages/order_history_page.dart';

import '../../../helpers/fake_portfolio_repository.dart';

Order order(String id, OrderSide side, DateTime at, {String? pnl}) => Order(
  id: id,
  symbol: 'TCS',
  side: side,
  quantity: 2,
  price: Money.parse('3216.15'),
  value: Money.parse('6432.30'),
  balanceAfter: Money.parse('90000.00'),
  realizedPnl: pnl == null ? null : Money.parse(pnl),
  executedAt: at,
);

void main() {
  tearDown(getIt.reset);

  Future<void> pumpPage(WidgetTester tester, List<Order> orders) async {
    final portfolio = FakePortfolioRepository(
      Portfolio(balance: Money.parse('90000.00'), orders: orders),
    );
    getIt
      ..registerSingleton<PortfolioRepository>(portfolio)
      ..registerSingleton<Clock>(FixedClock(DateTime(2026, 12, 19, 12)));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const OrderHistoryPage()),
    );
  }

  testWidgets('empty state', (tester) async {
    await pumpPage(tester, const []);
    expect(find.text('No orders yet'), findsOneWidget);
  });

  testWidgets('groups orders by day, newest first, with sell P&L', (
    tester,
  ) async {
    await pumpPage(tester, [
      order('3', OrderSide.sell, DateTime(2026, 12, 19, 10, 15), pnl: '-67.70'),
      order('2', OrderSide.buy, DateTime(2026, 12, 18, 14, 2)),
      order('1', OrderSide.buy, DateTime(2026, 12, 12, 9, 30)),
    ]);
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('YESTERDAY'), findsOneWidget);
    expect(find.text('12 DEC 2026'), findsOneWidget);
    expect(find.text('SELL'), findsOneWidget);
    expect(find.text('BUY'), findsNWidgets(2));
    expect(find.text('10:15'), findsOneWidget);
    expect(find.text('2 @ ₹3,216.15'), findsNWidgets(3));
    expect(find.text('P&L −₹67.70'), findsOneWidget);
  });
}
