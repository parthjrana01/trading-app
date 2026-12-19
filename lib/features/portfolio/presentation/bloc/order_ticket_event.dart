part of 'order_ticket_bloc.dart';

sealed class OrderTicketEvent {
  const OrderTicketEvent();
}

final class TicketSideChanged extends OrderTicketEvent {
  const TicketSideChanged(this.side);
  final OrderSide side;
}

/// The quantity text as typed (validated, never trusted).
final class TicketQuantityChanged extends OrderTicketEvent {
  const TicketQuantityChanged(this.raw);
  final String raw;
}

/// The − / + steppers: [delta] is −1 or +1.
final class TicketQuantityStepped extends OrderTicketEvent {
  const TicketQuantityStepped(this.delta);
  final int delta;
}

final class TicketSubmitPressed extends OrderTicketEvent {
  const TicketSubmitPressed();
}

/// Internal: a new tick for the ticket's stock.
final class _TicketQuoteUpdated extends OrderTicketEvent {
  const _TicketQuoteUpdated(this.quote);
  final Quote quote;
}

/// Internal: balance or holdings changed (for example from another order).
final class _TicketPortfolioUpdated extends OrderTicketEvent {
  const _TicketPortfolioUpdated(this.portfolio);
  final Portfolio portfolio;
}
