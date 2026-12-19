import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/trading_colors.dart';
import 'package:trading_app/core/di/service_locator.dart';
import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/core/widgets/app_text_styles.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/domain/stock_catalog.dart';
import 'package:trading_app/features/market/presentation/widgets/price_flash.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/failures/order_failure.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/usecases/place_order.dart';
import 'package:trading_app/features/portfolio/presentation/bloc/order_ticket_bloc.dart';
import 'package:trading_app/features/portfolio/presentation/order_failure_message.dart';
import 'package:trading_app/features/portfolio/presentation/widgets/quantity_field.dart';

/// Full-screen buy/sell ticket for [symbol] (docs/DESIGN.md §4.4).
class OrderTicketPage extends StatelessWidget {
  const OrderTicketPage({
    required this.symbol,
    required this.onExecuted,
    this.onAddFunds,
    super.key,
  });

  final String symbol;

  /// Called once with the executed order (the router shows confirmation).
  final void Function(BuildContext context, Order order) onExecuted;

  /// Opens the add-funds flow from the insufficient-balance error.
  final void Function(BuildContext context)? onAddFunds;

  @override
  Widget build(BuildContext context) {
    if (!StockCatalog.contains(symbol)) {
      return Scaffold(
        appBar: AppBar(leading: const CloseButton()),
        body: EmptyState(
          icon: Icons.search_off,
          title: 'Stock not found',
          message: '“$symbol” is not one of the available stocks.',
          actionLabel: 'Go back',
          onAction: () => context.pop(),
        ),
      );
    }
    return BlocProvider(
      create: (context) => OrderTicketBloc(
        symbol: symbol,
        marketData: getIt<MarketDataRepository>(),
        portfolio: getIt<PortfolioRepository>(),
        placeOrder: getIt<PlaceOrder>(),
      ),
      child: BlocListener<OrderTicketBloc, OrderTicketState>(
        listenWhen: (previous, current) =>
            previous.status != TicketStatus.success &&
            current.status == TicketStatus.success,
        listener: (context, state) => onExecuted(context, state.order!),
        child: _TicketView(onAddFunds: onAddFunds),
      ),
    );
  }
}

class _TicketView extends StatelessWidget {
  const _TicketView({this.onAddFunds});

  final void Function(BuildContext context)? onAddFunds;

  @override
  Widget build(BuildContext context) {
    final symbol = context.read<OrderTicketBloc>().state.symbol;
    return Scaffold(
      appBar: AppBar(leading: const CloseButton()),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                _Header(symbol: symbol),
                const Divider(height: 32),
                const _SideToggle(),
                const SizedBox(height: 24),
                _QuantitySection(onAddFunds: onAddFunds),
                const SizedBox(height: 16),
                const _Details(),
                const SizedBox(height: 16),
                Text(
                  'Executes at market price at the moment you place the order.',
                  style: AppTextStyles.caption.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const _SubmitBar(),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(symbol, style: AppTextStyles.symbol.copyWith(fontSize: 22)),
        Text(
          StockCatalog.bySymbol(symbol)?.name ?? symbol,
          style: AppTextStyles.caption.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        BlocSelector<OrderTicketBloc, OrderTicketState, Quote>(
          selector: (state) => state.quote,
          builder: (context, quote) {
            final changeColor = TradingColors.of(context)
                .forSign(quote.change.paise.sign);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                PriceFlash(
                  sequence: quote.sequence,
                  direction: quote.direction,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      InrFormatter.money(quote.ltp),
                      key: const Key('ticket-ltp'),
                      style: AppTextStyles.hero,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${InrFormatter.signedPrice(quote.change)} '
                  '(${InrFormatter.signedPercent(quote.changePercent)})',
                  style: AppTextStyles.change.copyWith(
                    color: changeColor,
                    fontSize: 14,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SideToggle extends StatelessWidget {
  const _SideToggle();

  @override
  Widget build(BuildContext context) {
    final colors = TradingColors.of(context);
    return BlocSelector<OrderTicketBloc, OrderTicketState, OrderSide>(
      selector: (state) => state.side,
      builder: (context, side) {
        final selectedColor = side == OrderSide.buy ? colors.gain : colors.loss;
        return SegmentedButton<OrderSide>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: selectedColor,
            selectedForegroundColor: Colors.white,
          ),
          segments: const [
            ButtonSegment(value: OrderSide.buy, label: Text('BUY')),
            ButtonSegment(value: OrderSide.sell, label: Text('SELL')),
          ],
          selected: {side},
          onSelectionChanged: (selection) => context
              .read<OrderTicketBloc>()
              .add(TicketSideChanged(selection.single)),
        );
      },
    );
  }
}

class _QuantitySection extends StatelessWidget {
  const _QuantitySection({this.onAddFunds});

  final void Function(BuildContext context)? onAddFunds;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<OrderTicketBloc>();
    return BlocBuilder<OrderTicketBloc, OrderTicketState>(
      buildWhen: (previous, current) =>
          previous.rawQuantity != current.rawQuantity ||
          previous.validationError != current.validationError,
      builder: (context, state) {
        final error = state.validationError;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quantity',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            QuantityField(
              value: state.rawQuantity,
              hasError: error != null,
              onChanged: (raw) => bloc.add(TicketQuantityChanged(raw)),
              onStep: (delta) => bloc.add(TicketQuantityStepped(delta)),
            ),
            if (error != null) ...[
              const SizedBox(height: 6),
              Text(
                error.message,
                key: const Key('ticket-error'),
                style: TextStyle(
                  color: TradingColors.of(context).loss,
                  fontSize: 13,
                ),
              ),
              if (error is InsufficientFunds && onAddFunds != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => onAddFunds!(context),
                    child: const Text('Add funds →'),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _Details extends StatelessWidget {
  const _Details();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OrderTicketBloc, OrderTicketState>(
      buildWhen: (previous, current) =>
          previous.quote.ltp != current.quote.ltp ||
          previous.quantity != current.quantity ||
          previous.side != current.side ||
          previous.portfolio != current.portfolio,
      builder: (context, state) {
        final value = state.projectedValue;
        final holding = state.holding;
        return Column(
          children: [
            _DetailRow('Market price', InrFormatter.money(state.quote.ltp)),
            _DetailRow(
              'Order value (approx.)',
              value == null ? '—' : InrFormatter.money(value),
              valueKey: const Key('ticket-value'),
            ),
            if (state.side == OrderSide.buy)
              _DetailRow('Available balance', InrFormatter.money(state.balance))
            else
              _DetailRow(
                'Holding',
                holding == null
                    ? 'None'
                    : '${InrFormatter.quantity(holding.quantity)} shares '
                          '@ ${InrFormatter.money(holding.averageCost)}',
              ),
          ],
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value, {this.valueKey});

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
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
          Text(value, key: valueKey, style: AppTextStyles.price),
        ],
      ),
    );
  }
}

class _SubmitBar extends StatelessWidget {
  const _SubmitBar();

  @override
  Widget build(BuildContext context) {
    final colors = TradingColors.of(context);
    return BlocBuilder<OrderTicketBloc, OrderTicketState>(
      buildWhen: (previous, current) =>
          previous.side != current.side ||
          previous.rawQuantity != current.rawQuantity ||
          previous.canSubmit != current.canSubmit ||
          previous.status != current.status ||
          previous.submitError != current.submitError,
      builder: (context, state) {
        final color = state.side == OrderSide.buy ? colors.gain : colors.loss;
        final submitting = state.status != TicketStatus.editing;
        final submitError = state.submitError;
        final label = state.quantity == null
            ? '${state.side.label} ${state.symbol}'
            : '${state.side.label} ${InrFormatter.quantity(state.quantity!)} '
                  '${state.symbol}';
        return Material(
          elevation: 8,
          color: Theme.of(context).colorScheme.surface,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (submitError != null) ...[
                    _SubmitErrorBanner(
                      message: submitError.submitMessage(state.quantity ?? 1),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FilledButton(
                    key: const Key('ticket-submit'),
                    style: FilledButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: state.canSubmit
                        ? () => context.read<OrderTicketBloc>().add(
                            const TicketSubmitPressed(),
                          )
                        : null,
                    child: submitting
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            label,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SubmitErrorBanner extends StatelessWidget {
  const _SubmitErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = TradingColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.lossContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colors.loss, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                key: const Key('ticket-submit-error'),
                style: TextStyle(color: colors.loss),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
