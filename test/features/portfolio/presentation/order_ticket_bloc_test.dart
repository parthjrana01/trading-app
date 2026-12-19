import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/async/serial_lock.dart';
import 'package:trading_app/core/id/id_generator.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/time/clock.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/failures/order_failure.dart';
import 'package:trading_app/features/portfolio/domain/usecases/place_order.dart';
import 'package:trading_app/features/portfolio/presentation/bloc/order_ticket_bloc.dart';

import '../../../helpers/fake_market_data_repository.dart';
import '../../../helpers/fake_portfolio_repository.dart';

Money rs(String value) => Money.parse(value);

void main() {
  late FakeMarketDataRepository market;
  late FakePortfolioRepository portfolio;

  OrderTicketBloc build({Portfolio? initial}) {
    market = FakeMarketDataRepository(prices: {'RELIANCE': rs('1425.00')});
    portfolio = FakePortfolioRepository(initial);
    return OrderTicketBloc(
      symbol: 'RELIANCE',
      marketData: market,
      portfolio: portfolio,
      placeOrder: PlaceOrder(
        portfolio: portfolio,
        marketData: market,
        ids: SequentialIdGenerator('o'),
        lock: SerialLock(),
        clock: FixedClock(DateTime(2026, 12, 19, 10, 42)),
      ),
    );
  }

  test('opens on Buy × 1 with the live value and no error', () async {
    final bloc = build();
    expect(bloc.state.side, OrderSide.buy);
    expect(bloc.state.quantity, 1);
    expect(bloc.state.projectedValue, rs('1425.00'));
    expect(bloc.state.validationError, isNull);
    expect(bloc.state.canSubmit, isTrue);
    await bloc.close();
  });

  test('invalid input shows the parser error and blocks submit', () async {
    final bloc = build()..add(const TicketQuantityChanged('2.5'));
    await pumpEventQueue();
    expect(bloc.state.validationError, const QuantityNotWholeNumber());
    expect(bloc.state.projectedValue, isNull);
    expect(bloc.state.canSubmit, isFalse);
    await bloc.close();
  });

  test('a tick re-values the order and can make it unaffordable', () async {
    final bloc = build(initial: Portfolio(balance: rs('14250.00')))
      ..add(const TicketQuantityChanged('10'));
    await pumpEventQueue();
    expect(bloc.state.projectedValue, rs('14250.00'));
    expect(bloc.state.validationError, isNull);

    market.tick('RELIANCE', rs('1425.05'));
    await pumpEventQueue();
    expect(bloc.state.projectedValue, rs('14250.50'));
    expect(
      bloc.state.validationError,
      InsufficientFunds(required: rs('14250.50'), available: rs('14250.00')),
    );
    await bloc.close();
  });

  test('ticks for other stocks are ignored', () async {
    final bloc = build();
    final before = bloc.state;
    market.tick('TCS', rs('3300.00'));
    await pumpEventQueue();
    expect(bloc.state, before);
    await bloc.close();
  });

  test('switching to Sell validates against holdings', () async {
    final bloc = build()..add(const TicketSideChanged(OrderSide.sell));
    await pumpEventQueue();
    expect(bloc.state.validationError, const NoHolding('RELIANCE'));
    await bloc.close();
  });

  test('steppers clamp and recover from invalid input', () async {
    final bloc = build()..add(const TicketQuantityStepped(-1));
    await pumpEventQueue();
    expect(bloc.state.rawQuantity, '1');
    bloc
      ..add(const TicketQuantityChanged('abc'))
      ..add(const TicketQuantityStepped(1));
    await pumpEventQueue();
    expect(bloc.state.rawQuantity, '1');
    bloc
      ..add(const TicketQuantityChanged('100001'))
      ..add(const TicketQuantityStepped(1));
    await pumpEventQueue();
    expect(bloc.state.rawQuantity, '100000');
    await bloc.close();
  });

  test('submit executes once even when pressed repeatedly', () async {
    final bloc = build()..add(const TicketQuantityChanged('2'));
    portfolio.saveDelay = const Duration(milliseconds: 10);
    bloc
      ..add(const TicketSubmitPressed())
      ..add(const TicketSubmitPressed())
      ..add(const TicketSubmitPressed());
    await pumpEventQueue();
    expect(bloc.state.status, TicketStatus.submitting);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state.status, TicketStatus.success);
    expect(bloc.state.order!.quantity, 2);
    expect(portfolio.saveCount, 1);
    expect(portfolio.current.orders, hasLength(1));
    await bloc.close();
  });

  test('a price move before submit is reported and the form stays', () async {
    final bloc = build(initial: Portfolio(balance: rs('1425.00')));
    expect(bloc.state.canSubmit, isTrue);
    // The tick reaches the repository but not yet the ticket.
    market.setSilently('RELIANCE', rs('1425.10'));
    bloc.add(const TicketSubmitPressed());
    await pumpEventQueue();
    expect(bloc.state.status, TicketStatus.editing);
    expect(bloc.state.submitError, isA<InsufficientFunds>());
    expect(portfolio.saveCount, 0);

    bloc.add(const TicketQuantityChanged('1'));
    await pumpEventQueue();
    expect(bloc.state.submitError, isNull, reason: 'editing clears it');
    await bloc.close();
  });

  test('portfolio changes elsewhere update the ticket', () async {
    final bloc = build()..add(const TicketSideChanged(OrderSide.sell));
    await pumpEventQueue();
    await portfolio.save(
      Portfolio(
        balance: rs('1000.00'),
        holdings: {
          'RELIANCE': Holding(
            symbol: 'RELIANCE',
            quantity: 3,
            totalCost: rs('4170.00'),
          ),
        },
      ),
    );
    await pumpEventQueue();
    expect(bloc.state.holding!.quantity, 3);
    expect(bloc.state.validationError, isNull);
    await bloc.close();
  });
}
