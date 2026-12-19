import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/di/app_dependencies.dart';
import 'package:trading_app/app/router/app_router.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/features/market/domain/repositories/feed_settings_repository.dart';
import 'package:trading_app/features/market/domain/repositories/market_data_repository.dart';
import 'package:trading_app/features/market/presentation/cubit/feed_settings_cubit.dart';
import 'package:trading_app/features/market/presentation/cubit/quotes_cubit.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/usecases/add_funds.dart';
import 'package:trading_app/features/portfolio/domain/usecases/place_order.dart';
import 'package:trading_app/features/watchlist/presentation/cubit/watchlist_cubit.dart';

/// Root widget: exposes repositories and app-scoped blocs, owns the router,
/// and pauses the market feed while the app is in the background.
class TradingApp extends StatefulWidget {
  const TradingApp({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> {
  late final GoRouter _router = buildRouter();
  late final AppLifecycleListener _lifecycle;

  MarketDataRepository get _marketData => widget.dependencies.marketData;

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
    final deps = widget.dependencies;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MarketDataRepository>.value(value: deps.marketData),
        RepositoryProvider<FeedSettingsRepository>.value(
          value: deps.feedSettings,
        ),
        RepositoryProvider<PortfolioRepository>.value(value: deps.portfolio),
        RepositoryProvider<PlaceOrder>.value(value: deps.placeOrder),
        RepositoryProvider<AddFunds>.value(value: deps.addFunds),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => QuotesCubit(deps.marketData)),
          BlocProvider(create: (_) => WatchlistCubit(deps.watchlistActions)),
          BlocProvider(
            create: (_) => FeedSettingsCubit(
              marketData: deps.marketData,
              settings: deps.feedSettings,
            ),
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
      ),
    );
  }
}
