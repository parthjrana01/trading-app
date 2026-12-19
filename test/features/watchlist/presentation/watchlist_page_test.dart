import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/di/service_locator.dart';
import 'package:trading_app/core/id/id_generator.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/presentation/cubit/quotes_cubit.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_actions.dart';
import 'package:trading_app/features/watchlist/presentation/cubit/watchlist_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/pages/watchlist_page.dart';

import '../../../helpers/fake_market_data_repository.dart';
import '../../../helpers/fake_watchlist_repository.dart';

void main() {
  tearDown(getIt.reset);

  late FakeMarketDataRepository market;
  late FakeWatchlistRepository watchlists;
  late WatchlistCubit cubit;

  /// Everything is created inside the test body, so streams and futures run
  /// in the widget tester's fake-async zone.
  Future<void> pumpPage(WidgetTester tester) async {
    market = FakeMarketDataRepository();
    watchlists = FakeWatchlistRepository(
      WatchlistCollection(
        lists: const [
          Watchlist(id: 'a', name: 'Main', symbols: ['TCS', 'INFY', 'SBIN']),
          Watchlist(id: 'b', name: 'IT', symbols: ['INFY']),
          Watchlist(id: 'c', name: 'Empty'),
        ],
        selectedId: 'a',
      ),
    );
    cubit = WatchlistCubit(
      WatchlistActions(watchlists, SequentialIdGenerator()),
    );
    getIt.registerSingleton<MarketDataRepository>(market);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => QuotesCubit(market)),
          BlocProvider.value(value: cubit),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const WatchlistPage(),
        ),
      ),
    );
  }

  /// Text inside the QuoteRow for [symbol].
  Finder inRow(String symbol, String text) => find.descendant(
    of: find.ancestor(of: find.text(symbol), matching: find.byType(QuoteRow)),
    matching: find.text(text),
  );

  List<String> rowOrder(WidgetTester tester) => tester
      .widgetList<QuoteRow>(find.byType(QuoteRow))
      .map((row) => row.stock.symbol)
      .toList();

  testWidgets('shows the selected list with live prices', (tester) async {
    await pumpPage(tester);
    expect(rowOrder(tester), ['TCS', 'INFY', 'SBIN']);
    expect(inRow('TCS', '₹3,215.80'), findsOneWidget);

    market.tick('TCS', Money.parse('3220.00'));
    await tester.pumpAndSettle();
    expect(inRow('TCS', '₹3,220.00'), findsOneWidget);
  });

  testWidgets('after reorder each row keeps its own live price', (
    tester,
  ) async {
    await pumpPage(tester);
    unawaited(cubit.reorder(0, 2)); // TCS to the bottom
    await tester.pumpAndSettle();
    expect(rowOrder(tester), ['INFY', 'SBIN', 'TCS']);

    market
      ..tick('TCS', Money.parse('3300.00'))
      ..tick('INFY', Money.parse('1500.00'));
    await tester.pumpAndSettle();
    expect(inRow('TCS', '₹3,300.00'), findsOneWidget);
    expect(inRow('INFY', '₹1,500.00'), findsOneWidget);
    expect(inRow('SBIN', '₹812.70'), findsOneWidget);
  });

  testWidgets('the same stock in two lists shows the same price', (
    tester,
  ) async {
    await pumpPage(tester);
    market.tick('INFY', Money.parse('1601.25'));
    await tester.pumpAndSettle();
    expect(inRow('INFY', '₹1,601.25'), findsOneWidget);

    await tester.tap(find.text('IT'));
    await tester.pumpAndSettle();
    expect(rowOrder(tester), ['INFY']);
    expect(inRow('INFY', '₹1,601.25'), findsOneWidget);
  });

  testWidgets('empty list shows the empty state', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('Empty'));
    await tester.pumpAndSettle();
    expect(find.text('No stocks in Empty'), findsOneWidget);
    expect(find.byType(QuoteRow), findsNothing);
  });

  testWidgets('swipe removes a stock, Undo puts it back', (tester) async {
    await pumpPage(tester);
    await tester.drag(find.text('INFY'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(rowOrder(tester), ['TCS', 'SBIN']);
    expect(watchlists.current.byId('a')!.symbols, ['TCS', 'SBIN']);
    expect(find.text('INFY removed'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(rowOrder(tester), ['TCS', 'INFY', 'SBIN']);
  });
}
