import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/portfolio/domain/failures/funds_failure.dart';
import 'package:trading_app/features/portfolio/domain/services/funds_policy.dart';
import 'package:trading_app/features/portfolio/domain/usecases/add_funds.dart';

/// A completed deposit: what was added and the balance after it.
typedef Deposit = ({Money added, Money balance});

final class AddFundsState extends Equatable {
  factory AddFundsState({
    required String rawAmount,
    required Money balance,
    bool submitting = false,
    FundsFailure? submitError,
    Deposit? completed,
  }) {
    return AddFundsState._(
      rawAmount: rawAmount,
      balance: balance,
      validation: FundsPolicy.validate(rawAmount, balance),
      submitting: submitting,
      submitError: submitError,
      completed: completed,
    );
  }

  const AddFundsState._({
    required this.rawAmount,
    required this.balance,
    required this.validation,
    required this.submitting,
    required this.submitError,
    required this.completed,
  });

  final String rawAmount;
  final Money balance;
  final Result<Money, FundsFailure> validation;
  final bool submitting;
  final FundsFailure? submitError;

  /// Set once the deposit is saved; the sheet closes with it.
  final Deposit? completed;

  Money? get amount => validation.valueOrNull;

  /// The inline error. An empty field is not an error yet: the helper text
  /// ("Minimum ₹100") is shown instead.
  FundsFailure? get error {
    final failure = submitError ?? validation.failureOrNull;
    return failure is AmountEmpty ? null : failure;
  }

  bool get canSubmit => !submitting && completed == null && amount != null;

  @override
  List<Object?> get props => [
    rawAmount,
    balance,
    submitting,
    submitError,
    completed,
  ];
}

/// The add-funds sheet (PRD F5): live validation, quick-add chips, submit.
class AddFundsCubit extends Cubit<AddFundsState> {
  AddFundsCubit({required this._addFunds, required Money balance})
    : super(AddFundsState(rawAmount: '', balance: balance));

  final AddFunds _addFunds;

  void amountChanged(String raw) {
    if (state.submitting) return;
    emit(AddFundsState(rawAmount: raw, balance: state.balance));
  }

  /// Quick chips add to whatever is typed (an invalid entry counts as 0).
  void addQuick(Money amount) {
    final digits = state.rawAmount.replaceAll(',', '').trim();
    final current = digits.length <= 9 ? int.tryParse(digits) ?? 0 : 0;
    final rupees = (current < 0 ? 0 : current) + amount.paise ~/ 100;
    amountChanged('$rupees');
  }

  Future<void> submit() async {
    if (!state.canSubmit) return;
    final amount = state.amount!;
    emit(
      AddFundsState(
        rawAmount: state.rawAmount,
        balance: state.balance,
        submitting: true,
      ),
    );
    final result = await _addFunds(state.rawAmount);
    if (isClosed) return;
    switch (result) {
      case Ok(value: final balance):
        emit(
          AddFundsState(
            rawAmount: state.rawAmount,
            balance: balance,
            completed: (added: amount, balance: balance),
          ),
        );
      case Err(:final failure):
        emit(
          AddFundsState(
            rawAmount: state.rawAmount,
            balance: state.balance,
            submitError: failure,
          ),
        );
    }
  }
}
