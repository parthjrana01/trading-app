import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/trading_colors.dart';
import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/core/widgets/app_text_styles.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';

/// Shown in place of the ticket after an order executes (DESIGN §4.5).
class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({
    required this.order,
    required this.onDone,
    required this.onViewHoldings,
    super.key,
  });

  /// `null` when the page is opened without an order (e.g. a reload on web).
  final Order? order;
  final VoidCallback onDone;
  final VoidCallback onViewHoldings;

  @override
  Widget build(BuildContext context) {
    final order = this.order;
    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Order details unavailable',
          message: 'You can find all executed orders in Order history.',
          actionLabel: 'Done',
          onAction: onDone,
        ),
      );
    }

    final colors = TradingColors.of(context);
    final verb = order.side == OrderSide.buy ? 'Bought' : 'Sold';
    final realized = order.realizedPnl;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
          children: [
            Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: colors.gainContainer,
                child: Icon(Icons.check_rounded, size: 40, color: colors.gain),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Order executed',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '$verb ${InrFormatter.quantity(order.quantity)} ${order.symbol}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            Card.outlined(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    _Row('Executed price', InrFormatter.money(order.price)),
                    _Row('Quantity', InrFormatter.quantity(order.quantity)),
                    _Row('Order value', InrFormatter.money(order.value)),
                    if (realized != null)
                      _Row(
                        'Realized P&L',
                        InrFormatter.signedMoney(realized),
                        color: colors.forSign(realized.paise.sign),
                      ),
                    _Row(
                      'Balance after',
                      InrFormatter.money(order.balanceAfter),
                    ),
                    _Row('Time', _formatTime(order.executedAt)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: onViewHoldings,
                  child: const Text('View holdings'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: onDone,
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// `19 Dec 2026, 10:42:05`.
  static String _formatTime(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.day} ${_months[t.month - 1]} ${t.year}, '
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(value, style: AppTextStyles.price.copyWith(color: color)),
        ],
      ),
    );
  }
}
