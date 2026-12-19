import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/presentation/cubit/quotes_cubit.dart';

/// Rebuilds [builder] only when the quote for [symbol] changes.
///
/// This is the one place widgets subscribe to live prices, so every price on
/// screen (market, watchlists, ticket, holdings) comes from the same feed.
class QuoteSelector extends StatelessWidget {
  const QuoteSelector({required this.symbol, required this.builder, super.key});

  final String symbol;
  final Widget Function(BuildContext context, Quote quote) builder;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<QuotesCubit, QuotesState, Quote>(
      selector: (state) => state.quotes[symbol]!,
      builder: builder,
    );
  }
}
