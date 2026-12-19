import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/app/di/injection.dart';
import 'package:trading_app/core/di/service_locator.dart';
import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_chip.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';

/// End-to-end through the real composition root (real repositories, real
/// feed) with in-memory storage.
void main() {
  testWidgets('buy from the watchlist, see it in holdings, survive restart', (
    tester,
  ) async {
    final store = InMemoryKeyValueStore();
    final clock = FixedClock(DateTime(2026, 12, 19, 10, 42));

    await configureDependencies(store: store, clock: clock);
    final market = getIt<MarketDataRepository>()
      // Freeze prices so the asserted amounts are exact.
      ..pause();
    final ltp = market.quoteOf('RELIANCE').ltp;

    await tester.pumpWidget(const TradingApp());
    await tester.pumpAndSettle();

    // Watchlist → ticket.
    expect(find.text('My Watchlist'), findsOneWidget);
    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();
    expect(find.text('BUY 1 RELIANCE'), findsOneWidget);

    // Buy 2 at the LTP.
    await tester.enterText(find.byKey(const Key('ticket-quantity')), '2');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ticket-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Order executed'), findsOneWidget);
    expect(find.text('Bought 2 RELIANCE'), findsOneWidget);

    // Confirmation → Holdings tab.
    await tester.tap(find.text('View holdings'));
    await tester.pumpAndSettle();
    expect(find.text('Holdings (1)'), findsOneWidget);
    expect(find.text('2 qty · Avg ${InrFormatter.money(ltp)}'), findsOneWidget);

    // Account shows the debited balance.
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    final expectedBalance = Portfolio.startingBalance - ltp.times(2);
    expect(
      tester.widget<Text>(find.byKey(const Key('account-balance'))).data,
      InrFormatter.money(expectedBalance),
    );

    // Order history lists it.
    await tester.tap(find.text('Order history'));
    await tester.pumpAndSettle();
    expect(find.text('2 @ ${InrFormatter.money(ltp)}'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    // Stream close/cancel futures only complete on real async, not under
    // the tester's fake clock.
    await tester.runAsync(resetDependencies);

    // Restart on the same storage: wallet, holding and order are restored.
    await configureDependencies(store: store, clock: clock);
    final portfolio = getIt<PortfolioRepository>().current;
    expect(portfolio.balance, expectedBalance);
    expect(portfolio.holdingOf('RELIANCE')!.quantity, 2);
    expect(portfolio.orders.single.price, ltp);
    expect(getIt<MarketDataRepository>().quoteOf('RELIANCE').ltp, isA<Money>());
    await tester.runAsync(resetDependencies);
  });

  testWidgets('sub-pages open full screen and Back returns to the opener', (
    tester,
  ) async {
    await configureDependencies(store: InMemoryKeyValueStore());
    getIt<MarketDataRepository>().pause();
    await tester.pumpWidget(const TradingApp());
    await tester.pumpAndSettle();

    // Account → Order history covers the tab bar.
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order history'));
    await tester.pumpAndSettle();
    expect(find.text('No orders yet'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Back → Account; switching tabs and returning still shows Account.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Available balance'), findsOneWidget);
    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Available balance'), findsOneWidget);
    expect(find.text('No orders yet'), findsNothing);

    // Market's status chip → Feed settings → Back lands on Market, not Account.
    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FeedStatusChip));
    await tester.pumpAndSettle();
    expect(find.text('Market feed settings'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(FeedStatusChip), findsOneWidget);
    expect(find.text('Available balance'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(resetDependencies);
  });
}
