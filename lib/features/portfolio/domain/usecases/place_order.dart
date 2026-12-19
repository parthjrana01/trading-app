import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/id/id_generator.dart';
import 'package:trading_app/core/logging/app_logger.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/failures/order_failure.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/services/order_executor.dart';

/// Executes a market order at the LTP at the moment of submission (PRD F4).
///
/// The price is read inside the lock, after any earlier order has finished,
/// so it is the latest tick and not the one the user was looking at. The
/// portfolio is saved in one write; nothing changes if the write fails.
class PlaceOrder {
  PlaceOrder({
    required this._portfolio,
    required this._marketData,
    required this._ids,
    required this._lock,
    this.clock = const SystemClock(),
  });

  final PortfolioRepository _portfolio;
  final MarketDataRepository _marketData;
  final IdGenerator _ids;
  final SerialLock _lock;
  final Clock clock;

  Future<Result<Order, OrderFailure>> call({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) {
    return _lock.synchronized(() async {
      final Quote quote;
      try {
        quote = _marketData.quoteOf(symbol);
      } on ArgumentError {
        return Err(UnknownSymbol(symbol));
      }

      final result = OrderExecutor.execute(
        _portfolio.current,
        id: _ids.next(),
        symbol: symbol,
        side: side,
        quantity: quantity,
        price: quote.ltp,
        at: clock.now(),
      );
      switch (result) {
        case Err(:final failure):
          return Err(failure);
        case Ok(:final value):
          try {
            await _portfolio.save(value.portfolio);
          } on Object catch (error, stackTrace) {
            AppLogger.error(
              'Order save failed',
              name: 'portfolio',
              error: error,
              stackTrace: stackTrace,
            );
            return const Err(OrderSaveFailed());
          }
          return Ok(value.order);
      }
    });
  }
}
