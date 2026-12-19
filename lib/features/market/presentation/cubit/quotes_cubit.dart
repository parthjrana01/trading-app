import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';

class QuotesState extends Equatable {
  const QuotesState(this.quotes);

  final Map<String, Quote> quotes;

  Quote? operator [](String symbol) => quotes[symbol];

  @override
  List<Object?> get props => [quotes];
}

/// App-wide live prices. Starts from the repository's current snapshot (so
/// it is never stale) and merges each coalesced batch.
///
/// Widgets select a single symbol with `BlocSelector`, so a tick for TCS
/// only rebuilds widgets showing TCS.
class QuotesCubit extends Cubit<QuotesState> {
  QuotesCubit(MarketDataRepository repository)
    : super(QuotesState(repository.snapshot)) {
    _subscription = repository.quoteBatches.listen(_onBatch);
  }

  late final StreamSubscription<Map<String, Quote>> _subscription;

  void _onBatch(Map<String, Quote> batch) {
    emit(QuotesState({...state.quotes, ...batch}));
  }

  @override
  Future<void> close() {
    // Cancelling a broadcast subscription takes effect immediately; the
    // returned future is not awaited (it never resolves in widget tests'
    // fake-async zone).
    unawaited(_subscription.cancel());
    return super.close();
  }
}
