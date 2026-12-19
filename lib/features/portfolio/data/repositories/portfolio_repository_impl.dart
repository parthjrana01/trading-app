import 'dart:async';
import 'dart:convert';

import 'package:trading_app/core/logging/app_logger.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/portfolio/data/models/portfolio_dto.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';

class PortfolioRepositoryImpl implements PortfolioRepository {
  PortfolioRepositoryImpl(this._store);

  static const String storageKey = 'portfolio.v1';

  final KeyValueStore _store;
  final StreamController<Portfolio> _changes =
      StreamController<Portfolio>.broadcast();

  Portfolio _current = Portfolio.initial();

  @override
  Portfolio get current => _current;

  @override
  Stream<Portfolio> watch() => _changes.stream;

  @override
  Future<void> load() async {
    try {
      final raw = await _store.read(storageKey);
      _current = raw == null
          ? Portfolio.initial()
          : PortfolioDto.fromJson(jsonDecode(raw));
    } on Object catch (error, stackTrace) {
      AppLogger.warning(
        'Could not read portfolio, starting fresh',
        name: 'portfolio',
        error: error,
        stackTrace: stackTrace,
      );
      _current = Portfolio.initial();
    }
  }

  @override
  Future<void> save(Portfolio portfolio) async {
    await _store.write(storageKey, jsonEncode(PortfolioDto.toJson(portfolio)));
    _current = portfolio;
    _changes.add(portfolio);
  }
}
