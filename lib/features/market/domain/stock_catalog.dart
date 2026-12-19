import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';

/// The 10 stocks available in the app, with their previous-close prices
/// (PRD §9). Listed alphabetically, which is also the Market screen order.
abstract final class StockCatalog {
  static const List<Stock> all = [
    Stock(
      symbol: 'AXISBANK',
      name: 'Axis Bank',
      basePrice: Money.paise(112890),
    ),
    Stock(
      symbol: 'BHARTIARTL',
      name: 'Bharti Airtel',
      basePrice: Money.paise(194855),
    ),
    Stock(symbol: 'HDFCBANK', name: 'HDFC Bank', basePrice: Money.paise(98230)),
    Stock(
      symbol: 'ICICIBANK',
      name: 'ICICI Bank',
      basePrice: Money.paise(136525),
    ),
    Stock(symbol: 'INFY', name: 'Infosys', basePrice: Money.paise(156845)),
    Stock(symbol: 'ITC', name: 'ITC', basePrice: Money.paise(41835)),
    Stock(
      symbol: 'LT',
      name: 'Larsen & Toubro',
      basePrice: Money.paise(364210),
    ),
    Stock(
      symbol: 'RELIANCE',
      name: 'Reliance Industries',
      basePrice: Money.paise(141260),
    ),
    Stock(
      symbol: 'SBIN',
      name: 'State Bank of India',
      basePrice: Money.paise(81270),
    ),
    Stock(
      symbol: 'TCS',
      name: 'Tata Consultancy Services',
      basePrice: Money.paise(321580),
    ),
  ];

  static final Map<String, Stock> _bySymbol = {
    for (final stock in all) stock.symbol: stock,
  };

  static Stock? bySymbol(String symbol) => _bySymbol[symbol];

  static bool contains(String symbol) => _bySymbol.containsKey(symbol);
}
