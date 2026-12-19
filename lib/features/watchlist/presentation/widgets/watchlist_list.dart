import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/router/app_router.dart';
import 'package:trading_app/features/market/domain/stock_catalog.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/presentation/cubit/watchlist_cubit.dart';

/// Stocks of one watchlist. Swipe left to remove, tap to trade.
///
/// Rows are keyed by symbol, so each row's live price stays bound to its
/// stock through reorders and removals.
class WatchlistList extends StatelessWidget {
  const WatchlistList({required this.watchlist, super.key});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    final symbols = watchlist.symbols;
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: symbols.length,
      itemExtent: QuoteRow.height,
      itemBuilder: (context, index) {
        final symbol = symbols[index];
        return Dismissible(
          key: ValueKey(symbol),
          direction: DismissDirection.endToStart,
          background: const _RemoveBackground(),
          onDismissed: (_) =>
              context.read<WatchlistCubit>().removeStock(symbol),
          child: QuoteRow(
            stock: StockCatalog.bySymbol(symbol)!,
            onTap: () => context.push(AppRoutes.trade(symbol)),
          ),
        );
      },
    );
  }
}

/// Edit mode: remove buttons and drag handles.
class EditableWatchlistList extends StatelessWidget {
  const EditableWatchlistList({required this.watchlist, super.key});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WatchlistCubit>();
    final scheme = Theme.of(context).colorScheme;
    final symbols = watchlist.symbols;
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: symbols.length,
      itemExtent: QuoteRow.height,
      onReorderItem: cubit.reorder,
      itemBuilder: (context, index) {
        final symbol = symbols[index];
        return QuoteRow(
          key: ValueKey(symbol),
          stock: StockCatalog.bySymbol(symbol)!,
          leading: IconButton(
            tooltip: 'Remove $symbol',
            icon: Icon(Icons.remove_circle_outline, color: scheme.error),
            onPressed: () => cubit.removeStock(symbol),
          ),
          trailing: ReorderableDragStartListener(
            index: index,
            child: Tooltip(
              message: 'Drag to reorder $symbol',
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.drag_handle),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RemoveBackground extends StatelessWidget {
  const _RemoveBackground();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.error,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: 24),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_outline, color: scheme.onError),
              const SizedBox(width: 6),
              Text(
                'Remove',
                style: TextStyle(
                  color: scheme.onError,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
