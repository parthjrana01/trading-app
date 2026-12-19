import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/account/presentation/pages/account_page.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/usecases/add_funds.dart';
import 'package:trading_app/features/portfolio/presentation/widgets/add_funds_sheet.dart';

import '../../helpers/fake_portfolio_repository.dart';

void main() {
  late FakePortfolioRepository portfolio;
  late List<String> navigations;

  Future<void> pumpPage(WidgetTester tester) async {
    portfolio = FakePortfolioRepository();
    navigations = [];
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<PortfolioRepository>.value(value: portfolio),
          RepositoryProvider.value(
            value: AddFunds(portfolio: portfolio, lock: SerialLock()),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: AccountPage(
            onAddFunds: showAddFundsSheet,
            onOrderHistory: (_) => navigations.add('orders'),
            onFeedSettings: (_) => navigations.add('feed'),
          ),
        ),
      ),
    );
  }

  String balanceText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('account-balance'))).data!;

  testWidgets('shows the balance and links', (tester) async {
    await pumpPage(tester);
    expect(balanceText(tester), '₹1,00,000.00');
    await tester.tap(find.text('Order history'));
    await tester.tap(find.text('Market feed settings'));
    expect(navigations, ['orders', 'feed']);
  });

  testWidgets('add funds: chip, validation, success snackbar', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('Add funds'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('add-funds-amount')), '50');
    await tester.pumpAndSettle();
    expect(find.text('Minimum ₹100'), findsWidgets);

    await tester.enterText(find.byKey(const Key('add-funds-amount')), '');
    await tester.tap(find.text('+₹50,000'));
    await tester.pumpAndSettle();
    expect(find.text('Add ₹50,000'), findsOneWidget);

    await tester.tap(find.byKey(const Key('add-funds-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add-funds-amount')), findsNothing);
    expect(find.text('₹50,000.00 added. Balance ₹1,50,000.00'), findsOneWidget);
    expect(balanceText(tester), '₹1,50,000.00');
    expect(portfolio.current.balance, const Money.rupees(150000));
  });

  testWidgets('add funds rejects amounts over the per-deposit maximum', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.tap(find.text('Add funds'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('add-funds-amount')),
      '1000001',
    );
    await tester.pumpAndSettle();
    expect(find.text('Maximum ₹10,00,000 per deposit'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('add-funds-submit')),
    );
    expect(button.onPressed, isNull);
  });
}
