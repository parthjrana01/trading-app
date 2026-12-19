import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/widgets/app_text_styles.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/live_quote_cell.dart';

/// A 64 px stock row: symbol and name on the left (static), live price and
/// change on the right. Shared by Market, Watchlist and the stock picker.
class QuoteRow extends StatelessWidget {
  const QuoteRow({
    required this.stock,
    this.onTap,
    this.leading,
    this.trailing,
    super.key,
  });

  static const double height = 64;

  final Stock stock;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: theme.dividerTheme.color ?? scheme.outlineVariant,
            ),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: leading == null ? 16 : 4,
            right: trailing == null ? 10 : 4,
          ),
          child: Row(
            children: [
              ?leading,
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stock.symbol, style: AppTextStyles.symbol),
                    const SizedBox(height: 2),
                    Text(
                      stock.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              LiveQuoteCell(symbol: stock.symbol),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
