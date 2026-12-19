import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/di/service_locator.dart';
import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/app_text_styles.dart';
import 'package:trading_app/features/account/presentation/cubit/wallet_cubit.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';

/// Account tab (DESIGN §4.7): wallet balance and links. Navigation and the
/// add-funds sheet are passed in, so this feature depends on no other
/// feature's presentation layer.
class AccountPage extends StatelessWidget {
  const AccountPage({
    required this.onAddFunds,
    required this.onOrderHistory,
    required this.onFeedSettings,
    super.key,
  });

  final void Function(BuildContext context) onAddFunds;
  final void Function(BuildContext context) onOrderHistory;
  final void Function(BuildContext context) onFeedSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return BlocProvider(
      create: (context) => WalletCubit(getIt<PortfolioRepository>()),
      child: Scaffold(
        appBar: AppBar(title: const Text('Account')),
        body: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Card.filled(
                color: scheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Available balance',
                        style: TextStyle(color: scheme.onPrimaryContainer),
                      ),
                      const SizedBox(height: 4),
                      BlocBuilder<WalletCubit, Money>(
                        builder: (context, balance) => Text(
                          InrFormatter.money(balance),
                          key: const Key('account-balance'),
                          style: AppTextStyles.hero.copyWith(
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: () => onAddFunds(context),
                          icon: const Icon(Icons.add),
                          label: const Text('Add funds'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Order history'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onOrderHistory(context),
            ),
            ListTile(
              leading: const Icon(Icons.tune),
              title: const Text('Market feed settings'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onFeedSettings(context),
            ),
            const SizedBox(height: 32),
            Center(
              child: Text(
                'v1.0.0 · Mock data',
                style: AppTextStyles.caption.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
