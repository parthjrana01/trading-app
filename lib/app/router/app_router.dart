import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/shell/home_shell.dart';
import 'package:trading_app/features/account/presentation/pages/account_page.dart';
import 'package:trading_app/features/market/presentation/pages/feed_settings_page.dart';
import 'package:trading_app/features/market/presentation/pages/market_page.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_chip.dart';
import 'package:trading_app/features/portfolio/domain/entities/order.dart';
import 'package:trading_app/features/portfolio/presentation/pages/holdings_page.dart';
import 'package:trading_app/features/portfolio/presentation/pages/order_confirmation_page.dart';
import 'package:trading_app/features/portfolio/presentation/pages/order_history_page.dart';
import 'package:trading_app/features/portfolio/presentation/pages/order_ticket_page.dart';
import 'package:trading_app/features/portfolio/presentation/widgets/add_funds_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/pages/watchlist_page.dart';

/// Route paths, so no screen hard-codes a string.
abstract final class AppRoutes {
  static const watchlist = '/watchlist';
  static const market = '/market';
  static const holdings = '/holdings';
  static const account = '/account';
  // Sub-pages open full screen over the tabs (root navigator), so Back
  // returns to wherever they were opened from and tab state is untouched.
  static const orders = '/orders';
  static const feedSettings = '/feed-settings';

  static const orderConfirmation = '/order-confirmation';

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
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.watchlist,
                builder: (context, state) => const WatchlistPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.market,
                builder: (context, state) => MarketPage(
                  actions: [
                    FeedStatusChip(
                      onTap: () => context.push(AppRoutes.feedSettings),
                    ),
                  ],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.holdings,
                builder: (context, state) => HoldingsPage(
                  onOpenTicket: (context, symbol) =>
                      context.push(AppRoutes.trade(symbol)),
                  onExploreMarket: (context) => context.go(AppRoutes.market),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                builder: (context, state) => AccountPage(
                  onAddFunds: showAddFundsSheet,
                  onOrderHistory: (context) => context.push(AppRoutes.orders),
                  onFeedSettings: (context) =>
                      context.push(AppRoutes.feedSettings),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.orders,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const OrderHistoryPage(),
      ),
      GoRoute(
        path: AppRoutes.feedSettings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const FeedSettingsPage(),
      ),
      GoRoute(
        path: '/trade/:symbol',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => OrderTicketPage(
          symbol: state.pathParameters['symbol']!,
          onAddFunds: showAddFundsSheet,
          // Replace the ticket so Back/Done returns to where it was opened.
          onExecuted: (context, order) => context.pushReplacement(
            AppRoutes.orderConfirmation,
            extra: order,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.orderConfirmation,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => OrderConfirmationPage(
          order: state.extra is Order ? state.extra! as Order : null,
          onDone: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.watchlist),
          onViewHoldings: () => context.go(AppRoutes.holdings),
        ),
      ),
    ],
  );
}
