import 'package:equatable/equatable.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';

/// Direction of the last price move, relative to the previous tick
/// (not the previous close). Drives the green/red flash.
enum TickDirection { up, down, flat }

/// The latest market data for one stock.
class Quote extends Equatable {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.prevClose,
    required this.direction,
    required this.sequence,
    required this.updatedAt,
  });

  /// A quote that has not ticked yet.
  factory Quote.initial({
    required String symbol,
    required Money ltp,
    required Money prevClose,
    required DateTime at,
  }) {
    return Quote(
      symbol: symbol,
      ltp: ltp,
      prevClose: prevClose,
      direction: TickDirection.flat,
      sequence: 0,
      updatedAt: at,
    );
  }

  final String symbol;

  /// Last traded price.
  final Money ltp;

  /// Previous close; daily change is measured against this.
  final Money prevClose;

  final TickDirection direction;

  /// Increments on every tick, so two consecutive upticks are still two
  /// distinct updates (each restarts the flash).
  final int sequence;

  final DateTime updatedAt;

  Money get change => ltp - prevClose;

  Percent get changePercent => Percent.ofChange(change, prevClose);

  /// Returns the quote after a new trade at [price].
  Quote next(Money price, DateTime at) {
    final direction = price > ltp
        ? TickDirection.up
        : (price < ltp ? TickDirection.down : TickDirection.flat);
    return Quote(
      symbol: symbol,
      ltp: price,
      prevClose: prevClose,
      direction: direction,
      sequence: sequence + 1,
      updatedAt: at,
    );
  }

  @override
  List<Object?> get props => [
    symbol,
    ltp,
    prevClose,
    direction,
    sequence,
    updatedAt,
  ];
}
