import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/failures/order_failure.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/services/order_executor.dart';
import 'package:trading_app/features/portfolio/domain/services/quantity_parser.dart';
import 'package:trading_app/features/portfolio/domain/usecases/place_order.dart';

part 'order_ticket_event.dart';
part 'order_ticket_state.dart';

/// The buy/sell form (PRD F4).
///
/// Re-validates on every keystroke, side change, tick and portfolio change,
/// so the inline error and order value always match the current LTP.
/// Submit is `droppable`: presses while an order is in flight are ignored at
/// the event level, not only by the disabled button.
class OrderTicketBloc extends Bloc<OrderTicketEvent, OrderTicketState> {
  OrderTicketBloc({
    required String symbol,
    required MarketDataRepository marketData,
    required PortfolioRepository portfolio,
    required this._placeOrder,
    OrderSide side = OrderSide.buy,
    String initialQuantity = '1',
  }) : super(
         OrderTicketState(
           symbol: symbol,
           side: side,
           rawQuantity: initialQuantity,
           quote: marketData.quoteOf(symbol),
           portfolio: portfolio.current,
         ),
       ) {
    on<TicketSideChanged>(_onSideChanged);
    on<TicketQuantityChanged>(_onQuantityChanged);
    on<TicketQuantityStepped>(_onQuantityStepped);
    on<_TicketQuoteUpdated>(
      (event, emit) => emit(state.copyWith(quote: event.quote)),
    );
    on<_TicketPortfolioUpdated>(
      (event, emit) => emit(state.copyWith(portfolio: event.portfolio)),
    );
    on<TicketSubmitPressed>(_onSubmit, transformer: droppable());

    _quoteSubscription = marketData.quoteBatches.listen((batch) {
      final quote = batch[symbol];
      if (quote != null) add(_TicketQuoteUpdated(quote));
    });
    _portfolioSubscription = portfolio.watch().listen(
      (value) => add(_TicketPortfolioUpdated(value)),
    );
  }

  final PlaceOrder _placeOrder;
  late final StreamSubscription<Map<String, Quote>> _quoteSubscription;
  late final StreamSubscription<Portfolio> _portfolioSubscription;

  void _onSideChanged(TicketSideChanged event, Emitter<OrderTicketState> emit) {
    if (state.status != TicketStatus.editing) return;
    emit(state.copyWith(side: event.side, submitError: () => null));
  }

  void _onQuantityChanged(
    TicketQuantityChanged event,
    Emitter<OrderTicketState> emit,
  ) {
    if (state.status != TicketStatus.editing) return;
    emit(state.copyWith(rawQuantity: event.raw, submitError: () => null));
  }

  void _onQuantityStepped(
    TicketQuantityStepped event,
    Emitter<OrderTicketState> emit,
  ) {
    if (state.status != TicketStatus.editing) return;
    // Stepping from an invalid entry starts from the nearest valid value.
    final current = state.quantity ?? int.tryParse(state.rawQuantity) ?? 0;
    final next = (current + event.delta).clamp(1, QuantityParser.maxQuantity);
    emit(state.copyWith(rawQuantity: '$next', submitError: () => null));
  }

  Future<void> _onSubmit(
    TicketSubmitPressed event,
    Emitter<OrderTicketState> emit,
  ) async {
    final quantity = state.quantity;
    if (!state.canSubmit || quantity == null) return;
    emit(state.copyWith(status: TicketStatus.submitting));

    final result = await _placeOrder(
      symbol: state.symbol,
      side: state.side,
      quantity: quantity,
    );
    switch (result) {
      case Ok(value: final order):
        emit(state.copyWith(status: TicketStatus.success, order: order));
      case Err(:final failure):
        emit(
          state.copyWith(
            status: TicketStatus.editing,
            submitError: () => failure,
          ),
        );
    }
  }

  @override
  Future<void> close() {
    // Not awaited: see QuotesCubit.close.
    unawaited(_quoteSubscription.cancel());
    unawaited(_portfolioSubscription.cancel());
    return super.close();
  }
}
