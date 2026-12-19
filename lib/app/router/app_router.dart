import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/shell/home_shell.dart';
import 'package:trading_app/features/market/presentation/pages/market_page.dart';

/// Route paths, so no screen hard-codes a string.
abstract final class AppRoutes {
  static const watchlist = '/watchlist';
  static const market = '/market';
  static const holdings = '/holdings';
  static const account = '/account';

  static String trade(String symbol) => '/trade/$symbol';
}

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

GoRouter buildRouter() {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.watchlist,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          _placeholderTab(AppRoutes.watchlist, 'Watchlist'),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.market,
                builder: (context, state) => const MarketPage(),
              ),
            ],
          ),
          _placeholderTab(AppRoutes.holdings, 'Holdings'),
          _placeholderTab(AppRoutes.account, 'Account'),
        ],
      ),
      GoRoute(
        path: '/trade/:symbol',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            _PlaceholderPage(title: 'Trade ${state.pathParameters['symbol']}'),
      ),
    ],
  );
}

StatefulShellBranch _placeholderTab(String path, String title) {
  return StatefulShellBranch(
    routes: [
      GoRoute(
        path: path,
        builder: (context, state) => _PlaceholderPage(title: title),
      ),
    ],
  );
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(child: Text('Coming soon')),
    );
  }
}
