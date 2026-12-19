import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/market/data/repositories/feed_settings_repository_impl.dart';
import 'package:trading_app/features/market/domain/entities/feed_config.dart';
import 'package:trading_app/features/market/presentation/cubit/feed_settings_cubit.dart';

import '../../../helpers/fake_market_data_repository.dart';

void main() {
  late FakeMarketDataRepository market;
  late InMemoryKeyValueStore store;
  late FeedSettingsCubit cubit;

  setUp(() {
    market = FakeMarketDataRepository();
    store = InMemoryKeyValueStore();
    cubit = FeedSettingsCubit(
      marketData: market,
      settings: FeedSettingsRepositoryImpl(store),
    );
  });

  tearDown(() async {
    await cubit.close();
    await market.dispose();
  });

  test('starts from the feed config in use', () {
    expect(cubit.state.config, const FeedConfig());
  });

  test('setRate applies to the feed and persists', () async {
    cubit.setRate(FeedConfig.stressRate);
    await Future<void>.delayed(Duration.zero);
    expect(market.config.ticksPerSecondPerStock, 10);
    expect(cubit.state.config.ticksPerSecondPerStock, 10);
    expect(
      await FeedSettingsRepositoryImpl(store).load(),
      const FeedConfig(ticksPerSecondPerStock: 10),
    );
  });

  test('slider drags apply live but are saved only on release', () async {
    cubit
      ..setRate(3, persist: false)
      ..setRate(4, persist: false);
    await Future<void>.delayed(Duration.zero);
    expect(market.config.ticksPerSecondPerStock, 4);
    expect(store.writeCount, 0);

    cubit.setRate(4);
    await Future<void>.delayed(Duration.zero);
    expect(store.writeCount, 1);
  });

  test('pause, overlay and reset', () async {
    cubit.setPaused(paused: true);
    expect(market.config.paused, isTrue);
    expect(cubit.state.config.paused, isTrue);

    cubit.setPerformanceOverlay(visible: true);
    expect(cubit.state.showPerformanceOverlay, isTrue);

    await cubit.resetPrices();
    expect(market.quoteOf('TCS').ltp, market.stocks.last.basePrice);
  });
}
