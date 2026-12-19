import 'dart:async';

import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';

/// In-memory [PortfolioRepository] that can simulate slow or failing writes.
class FakePortfolioRepository implements PortfolioRepository {
  FakePortfolioRepository([Portfolio? initial])
    : _current = initial ?? Portfolio.initial();

  Portfolio _current;
  final StreamController<Portfolio> _changes =
      StreamController<Portfolio>.broadcast(sync: true);

  Object? failSavesWith;
  int saveCount = 0;
  Duration saveDelay = Duration.zero;

  @override
  Portfolio get current => _current;

  @override
  Stream<Portfolio> watch() => _changes.stream;

  @override
  Future<void> load() async {}

  @override
  Future<void> save(Portfolio portfolio) async {
    if (saveDelay > Duration.zero) await Future<void>.delayed(saveDelay);
    final error = failSavesWith;
    if (error != null) throw error;
    saveCount++;
    _current = portfolio;
    _changes.add(portfolio);
  }
}
