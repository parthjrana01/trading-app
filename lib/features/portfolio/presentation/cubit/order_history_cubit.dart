import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';

/// Executed orders, newest first (PRD F7). Follows the portfolio, so an
/// order placed while the page is open appears immediately.
class OrderHistoryCubit extends Cubit<List<Order>> {
  OrderHistoryCubit(PortfolioRepository portfolio)
    : super(portfolio.current.orders) {
    _subscription = portfolio.watch().listen((p) => emit(p.orders));
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  Future<void> close() {
    // Not awaited: see QuotesCubit.close.
    unawaited(_subscription.cancel());
    return super.close();
  }
}
