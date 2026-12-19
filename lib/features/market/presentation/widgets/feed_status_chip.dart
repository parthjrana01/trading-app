import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme/trading_colors.dart';
import 'package:trading_app/features/market/domain/entities/feed_config.dart';
import 'package:trading_app/features/market/presentation/cubit/feed_settings_cubit.dart';

/// "● Live · 1/s" or "Paused". Tapping opens the feed settings.
class FeedStatusChip extends StatelessWidget {
  const FeedStatusChip({required this.onTap, super.key});

  final VoidCallback onTap;

  static String rateLabel(double rate) =>
      rate == rate.roundToDouble() ? '${rate.toInt()}/s' : '$rate/s';

  @override
  Widget build(BuildContext context) {
    final colors = TradingColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    return BlocSelector<FeedSettingsCubit, FeedSettingsState, FeedConfig>(
      selector: (state) => state.config,
      builder: (context, config) {
        final live = !config.paused;
        final foreground = live ? colors.gain : scheme.onSurfaceVariant;
        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: ActionChip(
            onPressed: onTap,
            tooltip: 'Market feed settings',
            backgroundColor: live
                ? colors.gainContainer
                : scheme.surfaceContainerHighest,
            side: BorderSide.none,
            shape: const StadiumBorder(),
            avatar: Icon(Icons.circle, size: 10, color: foreground),
            label: Text(
              live
                  ? 'Live · ${rateLabel(config.ticksPerSecondPerStock)}'
                  : 'Paused',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        );
      },
    );
  }
}
