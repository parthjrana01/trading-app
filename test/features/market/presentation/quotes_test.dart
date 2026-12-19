import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/stock_catalog.dart';
import 'package:trading_app/features/market/presentation/cubit/quotes_cubit.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_selector.dart';

import '../../../helpers/fake_market_data_repository.dart';

void main() {
  late FakeMarketDataRepository repo;

  setUp(() => repo = FakeMarketDataRepository());
  tearDown(() => repo.dispose());

  group('QuotesCubit', () {
    test('starts from the current snapshot (never stale)', () {
      repo.setSilently('TCS', Money.parse('3300.00'));
      final cubit = QuotesCubit(repo);
      expect(cubit.state['TCS']!.ltp, Money.parse('3300.00'));
      cubit.close();
    });

    blocTest<QuotesCubit, QuotesState>(
      'merges batches, keeping other symbols',
      build: () => QuotesCubit(repo),
      act: (_) => repo.tick('INFY', Money.parse('1570.00')),
      verify: (cubit) {
        expect(cubit.state['INFY']!.ltp, Money.parse('1570.00'));
        expect(cubit.state.quotes, hasLength(10));
        expect(cubit.state['TCS']!.ltp, Money.parse('3215.80'));
      },
    );
  });

  group('live price widgets', () {
    Widget host(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: BlocProvider(
        create: (_) => QuotesCubit(repo),
        child: Scaffold(body: child),
      ),
    );

    testWidgets('a tick rebuilds only the selector for that symbol', (
      tester,
    ) async {
      final builds = <String, int>{};
      await tester.pumpWidget(
        host(
          Column(
            children: [
              for (final symbol in ['TCS', 'INFY', 'SBIN'])
                QuoteSelector(
                  symbol: symbol,
                  builder: (context, quote) {
                    builds[symbol] = (builds[symbol] ?? 0) + 1;
                    return Text('${quote.symbol} ${quote.ltp}');
                  },
                ),
            ],
          ),
        ),
      );
      expect(builds, {'TCS': 1, 'INFY': 1, 'SBIN': 1});

      repo.tick('INFY', Money.parse('1570.00'));
      await tester.pumpAndSettle();
      expect(builds, {'TCS': 1, 'INFY': 2, 'SBIN': 1});
      expect(find.text('INFY 1570.00'), findsOneWidget);

      repo
        ..tick('TCS', Money.parse('3216.00'))
        ..tick('TCS', Money.parse('3216.05'));
      await tester.pumpAndSettle();
      expect(builds['TCS'], 2, reason: 'two ticks in one frame, one rebuild');
      expect(builds['SBIN'], 1);
    });

    testWidgets('QuoteRow shows formatted price and signed change', (
      tester,
    ) async {
      final stock = StockCatalog.bySymbol('RELIANCE')!;
      await tester.pumpWidget(host(QuoteRow(stock: stock)));
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('₹1,412.60'), findsOneWidget);
      expect(find.text('0.00 (0.00%)'), findsOneWidget);

      repo.tick('RELIANCE', Money.parse('1425.00'));
      await tester.pump();
      expect(find.text('₹1,425.00'), findsOneWidget);
      expect(find.text('+12.40 (+0.88%)'), findsOneWidget);
      // Let the flash animation finish.
      await tester.pump(const Duration(milliseconds: 500));
    });
  });
}
