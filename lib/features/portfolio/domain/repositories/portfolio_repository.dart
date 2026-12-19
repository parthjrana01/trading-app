import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';

/// Stores the wallet, holdings and order history as one unit.
abstract interface class PortfolioRepository {
  /// The latest saved portfolio. Valid after [load].
  Portfolio get current;

  /// Emits the portfolio after every successful [save].
  Stream<Portfolio> watch();

  Future<void> load();

  /// Persists [portfolio] in a single write. Throws if the write fails;
  /// [current] and [watch] only change after success.
  Future<void> save(Portfolio portfolio);
}
