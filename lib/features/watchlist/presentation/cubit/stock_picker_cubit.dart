import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StockPickerState extends Equatable {
  const StockPickerState({
    required this.alreadyAdded,
    this.selected = const [],
  });

  /// Symbols already in the watchlist (shown disabled).
  final Set<String> alreadyAdded;

  /// Newly picked symbols, in the order they were picked.
  final List<String> selected;

  bool isSelected(String symbol) => selected.contains(symbol);

  @override
  List<Object?> get props => [alreadyAdded, selected];
}

/// Multi-select state for the "add stocks" sheet.
class StockPickerCubit extends Cubit<StockPickerState> {
  StockPickerCubit({required Set<String> alreadyAdded})
    : super(StockPickerState(alreadyAdded: alreadyAdded));

  void toggle(String symbol) {
    if (state.alreadyAdded.contains(symbol)) return;
    final selected = state.isSelected(symbol)
        ? (List.of(state.selected)..remove(symbol))
        : [...state.selected, symbol];
    emit(
      StockPickerState(alreadyAdded: state.alreadyAdded, selected: selected),
    );
  }
}
