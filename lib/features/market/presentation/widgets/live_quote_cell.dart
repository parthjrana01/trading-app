import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/trading_colors.dart';
import 'package:trading_app/core/formatting/inr_formatter.dart';
import 'package:trading_app/core/widgets/app_text_styles.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/presentation/widgets/price_flash.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_selector.dart';

/// Right-hand column of a quote row: flashing LTP over change (change %).
///
/// Subscribes to its own symbol only and sits in a [RepaintBoundary], so a
/// tick repaints just this cell.
class LiveQuoteCell extends StatelessWidget {
  const LiveQuoteCell({required this.symbol, super.key});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: QuoteSelector(
        symbol: symbol,
        builder: (context, quote) => _QuoteCellContent(quote: quote),
      ),
    );
  }
}

class _QuoteCellContent extends StatelessWidget {
  const _QuoteCellContent({required this.quote});

  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final colors = TradingColors.of(context);
    final changeColor = colors.forSign(quote.change.paise.sign);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        PriceFlash(
          sequence: quote.sequence,
          direction: quote.direction,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              '₹${InrFormatter.price(quote.ltp)}',
              style: AppTextStyles.price,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Text(
            '${InrFormatter.signedPrice(quote.change)} '
            '(${InrFormatter.signedPercent(quote.changePercent)})',
            style: AppTextStyles.change.copyWith(color: changeColor),
          ),
        ),
      ],
    );
  }
}
