part of 'order_ticket_bloc.dart';

enum TicketStatus { editing, submitting, success }

/// Everything the ticket shows. [quantity], [validationError] and
/// [projectedValue] are derived from the inputs and the live quote, so they
/// are always consistent with what is on screen.
final class OrderTicketState extends Equatable {
  factory OrderTicketState({
    required String symbol,
    required OrderSide side,
    required String rawQuantity,
    required Quote quote,
    required Portfolio portfolio,
    TicketStatus status = TicketStatus.editing,
    OrderFailure? submitError,
    Order? order,
  }) {
    final parsed = QuantityParser.parse(rawQuantity);
    final quantity = parsed.valueOrNull;
    final validationError = quantity == null
        ? parsed.failureOrNull
        : OrderExecutor.validate(
            portfolio,
            symbol: symbol,
            side: side,
            quantity: quantity,
            price: quote.ltp,
          );
    return OrderTicketState._(
      symbol: symbol,
      side: side,
      rawQuantity: rawQuantity,
      quote: quote,
      portfolio: portfolio,
      quantity: quantity,
      validationError: validationError,
      status: status,
      submitError: submitError,
      order: order,
    );
  }

  const OrderTicketState._({
    required this.symbol,
    required this.side,
    required this.rawQuantity,
    required this.quote,
    required this.portfolio,
    required this.quantity,
    required this.validationError,
    required this.status,
    required this.submitError,
    required this.order,
  });

  final String symbol;
  final OrderSide side;
  final String rawQuantity;
  final Quote quote;
  final Portfolio portfolio;

  /// Parsed quantity, or `null` while the input is not a valid number.
  final int? quantity;

  /// Inline error under the quantity field; `null` when the order is valid.
  final OrderFailure? validationError;

  final TicketStatus status;

  /// Why the last submit was rejected (shown above the button).
  final OrderFailure? submitError;

  /// The executed order once [status] is [TicketStatus.success].
  final Order? order;

  Money get balance => portfolio.balance;
  Holding? get holding => portfolio.holdingOf(symbol);

  /// `quantity × LTP`, live. `null` while the quantity is invalid.
  Money? get projectedValue {
    final q = quantity;
    return q == null ? null : quote.ltp.times(q);
  }

  bool get canSubmit =>
      status == TicketStatus.editing && validationError == null;

  OrderTicketState copyWith({
    OrderSide? side,
    String? rawQuantity,
    Quote? quote,
    Portfolio? portfolio,
    TicketStatus? status,
    Order? order,
    OrderFailure? Function()? submitError,
  }) {
    return OrderTicketState(
      symbol: symbol,
      side: side ?? this.side,
      rawQuantity: rawQuantity ?? this.rawQuantity,
      quote: quote ?? this.quote,
      portfolio: portfolio ?? this.portfolio,
      status: status ?? this.status,
      order: order ?? this.order,
      submitError: submitError == null ? this.submitError : submitError(),
    );
  }

  @override
  List<Object?> get props => [
    symbol,
    side,
    rawQuantity,
    quote,
    portfolio,
    status,
    submitError,
    order,
  ];
}
