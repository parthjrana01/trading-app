import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/router/app_router.dart';
import 'package:trading_app/core/di/service_locator.dart';
import 'package:trading_app/core/widgets/app_text_styles.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';

/// Live overview of all stocks. The list itself never rebuilds on ticks;
/// only each row's price cell does.
class MarketPage extends StatelessWidget {
  const MarketPage({this.actions = const [], super.key});

  /// App-bar actions (the feed status chip).
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final stocks = getIt<MarketDataRepository>().stocks;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Market'), actions: actions),
      body: Column(
        children: [
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            color: scheme.surfaceContainerLow,
            child: DefaultTextStyle(
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text('Stock'), Text('LTP · Change')],
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: stocks.length,
              itemExtent: QuoteRow.height,
              itemBuilder: (context, index) {
                final stock = stocks[index];
                return QuoteRow(
                  key: ValueKey(stock.symbol),
                  stock: stock,
                  onTap: () => context.push(AppRoutes.trade(stock.symbol)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
