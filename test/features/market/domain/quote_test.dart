import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/entities/feed_config.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/stock_catalog.dart';

void main() {
  final t0 = DateTime(2026, 12, 19, 10);

  Quote quote(String ltp) => Quote.initial(
    symbol: 'RELIANCE',
    ltp: Money.parse(ltp),
    prevClose: Money.parse('1412.60'),
    at: t0,
  );

  group('Quote', () {
    test('change and percent are measured against previous close', () {
      final q = quote('1425.00');
      expect(q.change, Money.parse('12.40'));
      expect(q.changePercent.basisPoints, 88);
    });

    test('next sets direction vs previous tick and bumps sequence', () {
      final q0 = quote('1425.00');
      final up = q0.next(Money.parse('1425.05'), t0);
      expect(up.direction, TickDirection.up);
      expect(up.sequence, 1);

      final up2 = up.next(Money.parse('1425.10'), t0);
      expect(up2.direction, TickDirection.up);
      expect(up2, isNot(up), reason: 'same direction is still a new update');

      final down = up2.next(Money.parse('1420.00'), t0);
      expect(down.direction, TickDirection.down);
      expect(down.prevClose, q0.prevClose);
    });
  });

  group('StockCatalog', () {
    test('has the 10 required stocks with unique symbols', () {
      expect(StockCatalog.all, hasLength(10));
      expect(StockCatalog.all.map((s) => s.symbol).toSet(), {
        'RELIANCE',
        'TCS',
        'INFY',
        'HDFCBANK',
        'ICICIBANK',
        'SBIN',
        'ITC',
        'LT',
        'BHARTIARTL',
        'AXISBANK',
      });
    });

    test('base prices sit on the ₹0.05 tick grid', () {
      for (final stock in StockCatalog.all) {
        expect(stock.basePrice.paise % 5, 0, reason: stock.symbol);
      }
    });

    test('lookup by symbol', () {
      expect(StockCatalog.bySymbol('TCS')?.name, 'Tata Consultancy Services');
      expect(StockCatalog.bySymbol('NOPE'), isNull);
    });
  });

  group('FeedConfig', () {
    test('copyWith clamps the rate', () {
      const config = FeedConfig();
      expect(
        config.copyWith(ticksPerSecondPerStock: 100).ticksPerSecondPerStock,
        20,
      );
      expect(
        config.copyWith(ticksPerSecondPerStock: 0).ticksPerSecondPerStock,
        0.5,
      );
      expect(config.totalRate(10), 10);
    });
  });
}
