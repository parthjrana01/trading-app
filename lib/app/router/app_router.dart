import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/shell/home_shell.dart';

/// Route paths, so no screen hard-codes a string.
abstract final class AppRoutes {
  static const watchlist = '/watchlist';
  static const market = '/market';
  static const holdings = '/holdings';
  static const account = '/account';
}

GoRouter buildRouter() {
  return GoRouter(
    initialLocation: AppRoutes.watchlist,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          _tab(AppRoutes.watchlist, 'Watchlist'),
          _tab(AppRoutes.market, 'Market'),
          _tab(AppRoutes.holdings, 'Holdings'),
          _tab(AppRoutes.account, 'Account'),
        ],
      ),
    ],
  );
}

StatefulShellBranch _tab(String path, String title) {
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
