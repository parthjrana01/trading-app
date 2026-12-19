import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/portfolio/data/repositories/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';

void main() {
  const key = PortfolioRepositoryImpl.storageKey;

  final sample = Portfolio(
    balance: Money.parse('86100.00'),
    holdings: {
      'RELIANCE': Holding(
        symbol: 'RELIANCE',
        quantity: 6,
        totalCost: Money.parse('8340.00'),
      ),
    },
    orders: [
      Order(
        id: 'o-2',
        symbol: 'RELIANCE',
        side: OrderSide.sell,
        quantity: 4,
        price: Money.parse('1425.00'),
        value: Money.parse('5700.00'),
        balanceAfter: Money.parse('91800.00'),
        realizedPnl: Money.parse('140.00'),
        executedAt: DateTime(2026, 12, 19, 11, 5),
      ),
      Order(
        id: 'o-1',
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 10,
        price: Money.parse('1390.00'),
        value: Money.parse('13900.00'),
        balanceAfter: Money.parse('86100.00'),
        executedAt: DateTime(2026, 12, 19, 10, 42),
      ),
    ],
  );

  test('first launch starts with ₹1,00,000 and nothing else', () async {
    final repo = PortfolioRepositoryImpl(InMemoryKeyValueStore());
    await repo.load();
    expect(repo.current, Portfolio.initial());
  });

  test('round-trips balance, holdings and orders exactly', () async {
    final store = InMemoryKeyValueStore();
    await PortfolioRepositoryImpl(store).save(sample);
    final reloaded = PortfolioRepositoryImpl(store);
    await reloaded.load();
    expect(reloaded.current, sample);
  });

  test('stores money as integer paise', () async {
    final store = InMemoryKeyValueStore();
    await PortfolioRepositoryImpl(store).save(sample);
    final json = jsonDecode(store.values[key]!) as Map<String, Object?>;
    expect(json['balancePaise'], 8610000);
  });

  test(
    'save emits and updates current; a failed save changes nothing',
    () async {
      final store = InMemoryKeyValueStore();
      final repo = PortfolioRepositoryImpl(store);
      final emitted = expectLater(repo.watch(), emits(sample));
      await repo.save(sample);
      await emitted;
      expect(repo.current, sample);

      store.failWritesWith = Exception('disk full');
      await expectLater(repo.save(Portfolio.initial()), throwsException);
      expect(repo.current, sample);
    },
  );

  test(
    'corrupt or unexpected documents fall back to the initial state',
    () async {
      for (final raw in [
        'not json',
        '[]',
        '{"schemaVersion": 2, "balancePaise": 1}',
        '{"schemaVersion": 1, "balancePaise": -5}',
        '{"schemaVersion": 1, "balancePaise": 12.5}',
      ]) {
        final repo = PortfolioRepositoryImpl(InMemoryKeyValueStore({key: raw}));
        await repo.load();
        expect(repo.current, Portfolio.initial(), reason: raw);
      }
    },
  );

  test('drops malformed holdings and orders but keeps the rest', () async {
    final raw = jsonEncode({
      'schemaVersion': 1,
      'balancePaise': 500000,
      'holdings': [
        {'symbol': 'TCS', 'quantity': 2, 'totalCostPaise': 640000},
        {'symbol': 'TCS', 'quantity': 9, 'totalCostPaise': 1},
        {'symbol': 'FAKE', 'quantity': 1, 'totalCostPaise': 100},
        {'symbol': 'INFY', 'quantity': 0, 'totalCostPaise': 100},
        {'symbol': 'SBIN', 'quantity': 1.5, 'totalCostPaise': 100},
        'junk',
      ],
      'orders': [
        {
          'id': 'o-1',
          'symbol': 'TCS',
          'side': 'buy',
          'quantity': 2,
          'pricePaise': 320000,
          'valuePaise': 640000,
          'balanceAfterPaise': 500000,
          'realizedPnlPaise': null,
          'executedAt': '2026-12-19T10:42:00.000',
        },
        {'id': 'o-2', 'side': 'short'},
      ],
    });
    final repo = PortfolioRepositoryImpl(InMemoryKeyValueStore({key: raw}));
    await repo.load();
    expect(repo.current.balance, Money.parse('5000.00'));
    expect(repo.current.holdings.keys, ['TCS']);
    expect(repo.current.holdingOf('TCS')!.quantity, 2);
    expect(repo.current.orders.single.id, 'o-1');
  });
}
