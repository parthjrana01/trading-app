import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';

/// The wallet balance, kept in step with the portfolio (orders and deposits).
class WalletCubit extends Cubit<Money> {
  WalletCubit(PortfolioRepository portfolio)
    : super(portfolio.current.balance) {
    _subscription = portfolio.watch().listen((p) => emit(p.balance));
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  Future<void> close() {
    // Not awaited: see QuotesCubit.close.
    unawaited(_subscription.cancel());
    return super.close();
  }
}
