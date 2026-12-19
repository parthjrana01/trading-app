import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/trading_colors.dart';
import 'package:trading_app/core/formatting/date_formatter.dart';
import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/core/widgets/app_text_styles.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/presentation/cubit/order_history_cubit.dart';

/// Executed orders grouped by day, with sticky day headers (DESIGN §4.9).
class OrderHistoryPage extends StatelessWidget {
  const OrderHistoryPage({this.clock = const SystemClock(), super.key});

  final Clock clock;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          OrderHistoryCubit(context.read<PortfolioRepository>()),
      child: Scaffold(
        appBar: AppBar(title: const Text('Order history')),
        body: BlocBuilder<OrderHistoryCubit, List<Order>>(
          builder: (context, orders) {
            if (orders.isEmpty) {
              return const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No orders yet',
                message: 'Your executed orders will show here.',
              );
            }
            final now = clock.now();
            return CustomScrollView(
              slivers: [
                for (final group in _groupByDay(orders))
                  SliverMainAxisGroup(
                    slivers: [
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _DayHeader(
                          DateFormatter.dayHeader(
                            group.first.executedAt,
                            now: now,
                          ),
                        ),
                      ),
                      // Natural row heights: this list is static, and fixed
                      // extents would clip at large accessibility text sizes.
                      SliverList.builder(
                        itemCount: group.length,
                        itemBuilder: (context, index) =>
                            OrderTile(order: group[index]),
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Orders are newest first, so each day's orders are contiguous.
  static List<List<Order>> _groupByDay(List<Order> orders) {
    final groups = <List<Order>>[];
    for (final order in orders) {
      final t = order.executedAt;
      final last = groups.isEmpty ? null : groups.last.first.executedAt;
      if (last != null &&
          last.year == t.year &&
          last.month == t.month &&
          last.day == t.day) {
        groups.last.add(order);
      } else {
        groups.add([order]);
      }
    }
    return groups;
  }
}

class _DayHeader extends SliverPersistentHeaderDelegate {
  const _DayHeader(this.label);

  final String label;

  static const double _height = 36;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_DayHeader oldDelegate) => oldDelegate.label != label;
}

class OrderTile extends StatelessWidget {
  const OrderTile({required this.order, super.key});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = TradingColors.of(context);
    final muted = AppTextStyles.tabular(
      AppTextStyles.caption.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
    final isBuy = order.side == OrderSide.buy;
    final realized = order.realizedPnl;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.dividerTheme.color ?? theme.colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          spacing: 4,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: isBuy ? colors.gainContainer : colors.lossContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: SizedBox(
                    width: 40,
                    child: Text(
                      order.side.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isBuy ? colors.gain : colors.loss,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(order.symbol, style: AppTextStyles.symbol),
                ),
                Text(
                  InrFormatter.money(order.value),
                  style: AppTextStyles.price,
                ),
              ],
            ),
            Row(
              children: [
                SizedBox(
                  width: 50,
                  child: Text(
                    DateFormatter.time(order.executedAt),
                    style: muted,
                  ),
                ),
                Expanded(
                  child: Text(
                    '${InrFormatter.quantity(order.quantity)} @ '
                    '${InrFormatter.money(order.price)}',
                    style: muted,
                  ),
                ),
                if (realized != null)
                  Text(
                    'P&L ${InrFormatter.signedMoney(realized)}',
                    style: AppTextStyles.change.copyWith(
                      color: colors.forSign(realized.paise.sign),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
