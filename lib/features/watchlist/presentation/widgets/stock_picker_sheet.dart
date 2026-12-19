import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/di/service_locator.dart';
import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/core/widgets/app_text_styles.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_selector.dart';
import 'package:trading_app/features/watchlist/presentation/cubit/stock_picker_cubit.dart';

/// Bottom sheet listing all stocks with live prices. Stocks already in the
/// list are disabled. Returns the picked symbols (empty if dismissed).
Future<List<String>> showStockPickerSheet(
  BuildContext context, {
  required String watchlistName,
  required Set<String> alreadyAdded,
}) async {
  final stocks = getIt<MarketDataRepository>().stocks;
  final picked = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => BlocProvider(
      create: (_) => StockPickerCubit(alreadyAdded: alreadyAdded),
      child: _StockPickerSheet(watchlistName: watchlistName, stocks: stocks),
    ),
  );
  return picked ?? const [];
}

class _StockPickerSheet extends StatelessWidget {
  const _StockPickerSheet({required this.watchlistName, required this.stocks});

  final String watchlistName;
  final List<Stock> stocks;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Add to “$watchlistName”',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              itemCount: stocks.length,
              itemExtent: 56,
              itemBuilder: (context, index) => _PickerRow(
                key: ValueKey(stocks[index].symbol),
                stock: stocks[index],
              ),
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child:
                  BlocSelector<
                    StockPickerCubit,
                    StockPickerState,
                    List<String>
                  >(
                    selector: (state) => state.selected,
                    builder: (context, selected) {
                      final count = selected.length;
                      return SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: count == 0
                              ? null
                              : () => Navigator.of(context).pop(selected),
                          child: Text(
                            count == 0
                                ? 'Select stocks to add'
                                : 'Add $count ${count == 1 ? 'stock' : 'stocks'}',
                          ),
                        ),
                      );
                    },
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({required this.stock, super.key});

  final Stock stock;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return BlocSelector<StockPickerCubit, StockPickerState, (bool, bool)>(
      selector: (state) => (
        state.alreadyAdded.contains(stock.symbol),
        state.isSelected(stock.symbol),
      ),
      builder: (context, flags) {
        final (added, selected) = flags;
        return Opacity(
          opacity: added ? 0.5 : 1,
          child: InkWell(
            onTap: added
                ? null
                : () => context.read<StockPickerCubit>().toggle(stock.symbol),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Checkbox(
                    value: added || selected,
                    onChanged: added
                        ? null
                        : (_) => context.read<StockPickerCubit>().toggle(
                            stock.symbol,
                          ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(stock.symbol, style: AppTextStyles.symbol),
                        Text(
                          added ? 'Already in this list' : stock.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  QuoteSelector(
                    symbol: stock.symbol,
                    builder: (context, quote) => Text(
                      '₹${InrFormatter.price(quote.ltp)}',
                      style: AppTextStyles.price,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
