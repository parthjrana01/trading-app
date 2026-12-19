import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/di/service_locator.dart';
import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/services/funds_policy.dart';
import 'package:trading_app/features/portfolio/domain/usecases/add_funds.dart';
import 'package:trading_app/features/portfolio/presentation/cubit/add_funds_cubit.dart';
import 'package:trading_app/features/portfolio/presentation/order_failure_message.dart';

/// Opens the add-funds sheet and, on success, shows a confirmation snackbar.
/// Returns the deposit, or `null` if the sheet was dismissed.
Future<Deposit?> showAddFundsSheet(BuildContext context) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final deposit = await showModalBottomSheet<Deposit>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => BlocProvider(
      create: (_) => AddFundsCubit(
        addFunds: getIt<AddFunds>(),
        balance: getIt<PortfolioRepository>().current.balance,
      ),
      child: const AddFundsSheet(),
    ),
  );
  if (deposit != null) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${InrFormatter.money(deposit.added)} added. '
            'Balance ${InrFormatter.money(deposit.balance)}',
          ),
        ),
      );
  }
  return deposit;
}

class AddFundsSheet extends StatelessWidget {
  const AddFundsSheet({super.key});

  static const List<Money> quickAmounts = [
    Money.rupees(10000),
    Money.rupees(50000),
    Money.rupees(100000),
  ];

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AddFundsCubit>();
    final scheme = Theme.of(context).colorScheme;
    return BlocConsumer<AddFundsCubit, AddFundsState>(
      listenWhen: (previous, current) =>
          previous.completed == null && current.completed != null,
      listener: (context, state) => Navigator.of(context).pop(state.completed),
      builder: (context, state) {
        final error = state.error;
        final amount = state.amount;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Add funds',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Current balance ${InrFormatter.money(state.balance)}',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              _AmountField(
                value: state.rawAmount,
                errorText: error?.message,
                onChanged: cubit.amountChanged,
                onSubmitted: cubit.submit,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final quick in quickAmounts)
                    ActionChip(
                      label: Text(
                        '+₹${InrFormatter.groupIndian(quick.paise ~/ 100)}',
                      ),
                      onPressed: () => cubit.addQuick(quick),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('add-funds-submit'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: state.canSubmit ? cubit.submit : null,
                child: state.submitting
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(
                        amount == null
                            ? 'Add funds'
                            : 'Add ₹${InrFormatter.groupIndian(amount.paise ~/ 100)}',
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Amount input. Stateful only to own the controller (chips change the
/// value from the cubit; synced in [didUpdateWidget], no `setState`).
class _AmountField extends StatefulWidget {
  const _AmountField({
    required this.value,
    required this.onChanged,
    required this.onSubmitted,
    this.errorText,
  });

  final String value;
  final String? errorText;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  State<_AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<_AmountField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(_AmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('add-funds-amount'),
      controller: _controller,
      autofocus: true,
      keyboardType: TextInputType.number,
      onChanged: widget.onChanged,
      onSubmitted: (_) => widget.onSubmitted(),
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        prefixText: '₹ ',
        border: const OutlineInputBorder(),
        helperText:
            'Minimum ₹${InrFormatter.groupIndian(FundsPolicy.minimum.paise ~/ 100)}',
        errorText: widget.errorText,
      ),
    );
  }
}
