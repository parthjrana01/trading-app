import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/router/app_router.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/di/service_locator.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/presentation/cubit/feed_settings_cubit.dart';
import 'package:trading_app/features/market/presentation/cubit/quotes_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/cubit/watchlist_cubit.dart';

/// Root widget: provides app-scoped blocs, owns the router, and pauses the
/// market feed while the app is in the background. Services come from
/// [getIt] (registered by `configureDependencies`).
class TradingApp extends StatefulWidget {
  const TradingApp({super.key});

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> {
  late final GoRouter _router = buildRouter();
  late final AppLifecycleListener _lifecycle;
  final MarketDataRepository _marketData = getIt();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _marketData.pause();
        unawaited(_marketData.persistNow());
      },
      onShow: _marketData.resume,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => QuotesCubit(getIt())),
        BlocProvider(create: (_) => WatchlistCubit(getIt())),
        BlocProvider(
          create: (_) =>
              FeedSettingsCubit(marketData: getIt(), settings: getIt()),
        ),
      ],
      child: BlocSelector<FeedSettingsCubit, FeedSettingsState, bool>(
        selector: (state) => state.showPerformanceOverlay,
        builder: (context, showPerformanceOverlay) => MaterialApp.router(
          title: 'Trading App',
          debugShowCheckedModeBanner: false,
          showPerformanceOverlay: showPerformanceOverlay,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          routerConfig: _router,
        ),
      ),
    );
  }
}
