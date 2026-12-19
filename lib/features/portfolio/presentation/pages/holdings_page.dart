import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/trading_colors.dart';
import 'package:trading_app/core/di/service_locator.dart';
import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/core/widgets/app_text_styles.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/presentation/widgets/price_flash.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/services/portfolio_valuation.dart';
import 'package:trading_app/features/portfolio/presentation/cubit/holdings_cubit.dart';

/// Holdings tab (docs/DESIGN.md §4.6): live summary card and sortable rows.
class HoldingsPage extends StatelessWidget {
  const HoldingsPage({
    required this.onOpenTicket,
    required this.onExploreMarket,
    super.key,
  });

  final void Function(BuildContext context, String symbol) onOpenTicket;
  final void Function(BuildContext context) onExploreMarket;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => HoldingsCubit(
        portfolio: getIt<PortfolioRepository>(),
        marketData: getIt<MarketDataRepository>(),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: BlocSelector<HoldingsCubit, HoldingsState, int>(
            selector: (state) => state.rows.length,
            builder: (context, count) =>
                Text(count == 0 ? 'Holdings' : 'Holdings ($count)'),
          ),
          actions: const [_SortMenu()],
        ),
        body: BlocBuilder<HoldingsCubit, HoldingsState>(
          buildWhen: (previous, current) => previous.order != current.order,
          builder: (context, state) {
            if (state.isEmpty) {
              return EmptyState(
                icon: Icons.work_outline,
                title: 'No holdings yet',
                message: 'Stocks you buy will appear here.',
                actionLabel: 'Explore market',
                onAction: () => onExploreMarket(context),
              );
            }
            return CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(child: _SummaryCard()),
                SliverFixedExtentList.builder(
                  itemExtent: HoldingTile.height,
                  itemCount: state.order.length,
                  itemBuilder: (context, index) {
                    final symbol = state.order[index];
                    return HoldingTile(
                      key: ValueKey(symbol),
                      symbol: symbol,
                      onTap: () => onOpenTicket(context, symbol),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SortMenu extends StatelessWidget {
  const _SortMenu();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<HoldingsCubit, HoldingsState, HoldingsSort>(
      selector: (state) => state.sort,
      builder: (context, sort) => PopupMenuButton<HoldingsSort>(
        key: const Key('holdings-sort'),
        tooltip: 'Sort',
        initialValue: sort,
        onSelected: context.read<HoldingsCubit>().setSort,
        itemBuilder: (context) => [
          for (final option in HoldingsSort.values)
            PopupMenuItem(value: option, child: Text(option.label)),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Sort: ${sort.shortLabel}'),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = TradingColors.of(context);
    final muted = scheme.onInverseSurface.withValues(alpha: 0.7);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: BlocSelector<HoldingsCubit, HoldingsState, PortfolioTotals>(
        selector: (state) => state.totals,
        builder: (context, totals) {
          final pnlColor = colors.forSign(totals.pnl.paise.sign);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.inverseSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: scheme.onInverseSurface),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total P&L', style: TextStyle(color: muted)),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          InrFormatter.signedMoney(totals.pnl),
                          key: const Key('holdings-total-pnl'),
                          style: AppTextStyles.hero.copyWith(color: pnlColor),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          InrFormatter.signedPercent(totals.pnlPercent),
                          key: const Key('holdings-total-pnl-percent'),
                          style: AppTextStyles.change.copyWith(
                            color: pnlColor,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryFigure(
                            label: 'Invested',
                            value: InrFormatter.money(totals.invested),
                            labelColor: muted,
                          ),
                        ),
                        Expanded(
                          child: _SummaryFigure(
                            label: 'Current value',
                            value: InrFormatter.money(totals.currentValue),
                            labelColor: muted,
                            valueKey: const Key('holdings-current-value'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SummaryFigure extends StatelessWidget {
  const _SummaryFigure({
    required this.label,
    required this.value,
    required this.labelColor,
    this.valueKey,
  });

  final String label;
  final String value;
  final Color labelColor;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption.copyWith(color: labelColor)),
        const SizedBox(height: 2),
        Text(value, key: valueKey, style: AppTextStyles.price),
      ],
    );
  }
}

/// An 88 px, three-line holding row. Rebuilds only when its own row changes.
class HoldingTile extends StatelessWidget {
  const HoldingTile({required this.symbol, this.onTap, super.key});

  static const double height = 88;

  final String symbol;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTextStyles.caption.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color:
                  theme.dividerTheme.color ?? theme.colorScheme.outlineVariant,
            ),
          ),
        ),
        child: RepaintBoundary(
          child: BlocSelector<HoldingsCubit, HoldingsState, HoldingRow?>(
            selector: (state) => state.rows[symbol],
            builder: (context, row) {
              if (row == null) return const SizedBox.shrink();
              final v = row.valuation;
              final pnlColor = TradingColors.of(context)
                  .forSign(v.pnl.paise.sign);
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _Line(
                      left: Text(
                        '${InrFormatter.quantity(v.quantity)} qty · '
                        'Avg ${InrFormatter.money(v.averageCost)}',
                        style: AppTextStyles.tabular(muted),
                      ),
                      right: Text(
                        InrFormatter.signedPercent(v.pnlPercent),
                        style: AppTextStyles.change.copyWith(color: pnlColor),
                      ),
                    ),
                    _Line(
                      left: Text(symbol, style: AppTextStyles.symbol),
                      right: Text(
                        InrFormatter.signedMoney(v.pnl),
                        key: Key('holding-pnl-$symbol'),
                        style: AppTextStyles.price.copyWith(color: pnlColor),
                      ),
                    ),
                    _Line(
                      left: Text(
                        'Cur. ${InrFormatter.money(v.currentValue)}',
                        style: AppTextStyles.tabular(muted),
                      ),
                      right: PriceFlash(
                        sequence: row.quote.sequence,
                        direction: row.quote.direction,
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            'LTP ${InrFormatter.money(v.ltp)}',
                            style: AppTextStyles.tabular(muted),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: left),
        const SizedBox(width: 8),
        right,
      ],
    );
  }
}
