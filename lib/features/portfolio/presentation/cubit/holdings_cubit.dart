import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/async/throttler.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/services/portfolio_valuation.dart';

enum HoldingsSort {
  pnlDesc('P&L: high to low', 'P&L ↓'),
  pnlAsc('P&L: low to high', 'P&L ↑'),
  symbol('Symbol A–Z', 'A–Z'),
  valueDesc('Current value: high to low', 'Value ↓');

  const HoldingsSort(this.label, this.shortLabel);

  final String label;
  final String shortLabel;

  /// Orders rows; ties are broken by symbol so the order is stable.
  int compare(HoldingValuation a, HoldingValuation b) {
    final primary = switch (this) {
      pnlDesc => b.pnl.compareTo(a.pnl),
      pnlAsc => a.pnl.compareTo(b.pnl),
      symbol => 0,
      valueDesc => b.currentValue.compareTo(a.currentValue),
    };
    return primary != 0 ? primary : a.symbol.compareTo(b.symbol);
  }
}

/// One holdings row: the valuation plus the quote it was priced from (the
/// quote's sequence drives the LTP flash).
class HoldingRow extends Equatable {
  HoldingRow(this.holding, this.quote)
    : valuation = HoldingValuation(holding, quote.ltp);

  final Holding holding;
  final Quote quote;
  final HoldingValuation valuation;

  @override
  List<Object?> get props => [holding, quote];
}

class HoldingsState extends Equatable {
  const HoldingsState({
    required this.rows,
    required this.order,
    required this.sort,
    required this.totals,
  });

  static const HoldingsState initial = HoldingsState(
    rows: {},
    order: [],
    sort: HoldingsSort.pnlDesc,
    totals: PortfolioTotals.zero,
  );

  /// Rows by symbol. Each row widget selects only its own entry.
  final Map<String, HoldingRow> rows;

  /// Display order of [rows].
  final List<String> order;

  final HoldingsSort sort;

  /// Computed from exactly the same [rows], so it always equals their sum.
  final PortfolioTotals totals;

  bool get isEmpty => rows.isEmpty;

  @override
  List<Object?> get props => [rows, order, sort, totals];
}

/// Live holdings (PRD F6).
///
/// Values update on every tick for a held stock. The row order is
/// re-evaluated too, but applied at most once per [reorderInterval] so rows
/// don't jump on every tick; holdings or sort changes re-order immediately.
class HoldingsCubit extends Cubit<HoldingsState> {
  HoldingsCubit({
    required PortfolioRepository portfolio,
    required MarketDataRepository marketData,
    Duration reorderInterval = const Duration(milliseconds: 500),
  }) : _quotes = Map.of(marketData.snapshot),
       _holdings = portfolio.current.holdings,
       _reorder = Throttler(reorderInterval),
       super(HoldingsState.initial) {
    _rebuild(reorderNow: true);
    _portfolioSubscription = portfolio.watch().listen(_onPortfolio);
    _quoteSubscription = marketData.quoteBatches.listen(_onBatch);
  }

  final Map<String, Quote> _quotes;
  Map<String, Holding> _holdings;
  final Throttler _reorder;
  late final StreamSubscription<Portfolio> _portfolioSubscription;
  late final StreamSubscription<Map<String, Quote>> _quoteSubscription;

  void setSort(HoldingsSort sort) {
    if (sort == state.sort) return;
    _rebuild(reorderNow: true, sort: sort);
  }

  void _onPortfolio(Portfolio portfolio) {
    _holdings = portfolio.holdings;
    _rebuild(reorderNow: true);
  }

  void _onBatch(Map<String, Quote> batch) {
    _quotes.addAll(batch);
    if (batch.keys.any(_holdings.containsKey)) _rebuild(reorderNow: false);
  }

  void _rebuild({required bool reorderNow, HoldingsSort? sort}) {
    final rows = <String, HoldingRow>{
      for (final holding in _holdings.values)
        if (_quotes[holding.symbol] case final quote?)
          holding.symbol: HoldingRow(holding, quote),
    };
    final totals = PortfolioTotals.of(rows.values.map((r) => r.valuation));
    final nextSort = sort ?? state.sort;

    if (reorderNow) {
      _reorder.cancel();
      emit(
        HoldingsState(
          rows: rows,
          order: _sorted(rows, nextSort),
          sort: nextSort,
          totals: totals,
        ),
      );
      return;
    }

    // Values change now; the order (same symbols) follows, throttled.
    emit(
      HoldingsState(
        rows: rows,
        order: state.order,
        sort: nextSort,
        totals: totals,
      ),
    );
    if (!_sameOrder(_sorted(rows, nextSort), state.order)) {
      _reorder.run(_applyPendingOrder);
    }
  }

  void _applyPendingOrder() {
    if (isClosed) return;
    final order = _sorted(state.rows, state.sort);
    if (_sameOrder(order, state.order)) return;
    emit(
      HoldingsState(
        rows: state.rows,
        order: order,
        sort: state.sort,
        totals: state.totals,
      ),
    );
  }

  static List<String> _sorted(Map<String, HoldingRow> rows, HoldingsSort sort) {
    final valuations = rows.values.map((r) => r.valuation).toList()
      ..sort(sort.compare);
    return [for (final v in valuations) v.symbol];
  }

  static bool _sameOrder(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Future<void> close() {
    _reorder.cancel();
    // Not awaited: see QuotesCubit.close.
    unawaited(_portfolioSubscription.cancel());
    unawaited(_quoteSubscription.cancel());
    return super.close();
  }
}
