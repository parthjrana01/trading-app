import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/features/market/domain/entities/feed_config.dart';
import 'package:trading_app/features/market/presentation/cubit/feed_settings_cubit.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_chip.dart';

/// Debug screen for the mock feed: pause, tick rate presets and slider,
/// performance overlay and price reset.
class FeedSettingsPage extends StatelessWidget {
  const FeedSettingsPage({super.key});

  static const _presets = [
    ('Normal', FeedConfig.normalRate),
    ('Busy', FeedConfig.busyRate),
    ('Stress', FeedConfig.stressRate),
  ];

  static const _stressNote =
      'Stress level: turn on the performance overlay to check frame times.';
  static const _normalNote = 'Realistic rate for a live market screen.';

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FeedSettingsCubit>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Market feed settings',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
      body: BlocBuilder<FeedSettingsCubit, FeedSettingsState>(
        builder: (context, state) {
          final config = state.config;
          final rate = config.ticksPerSecondPerStock;
          final total = config.totalRate(10);
          final stress = rate >= FeedConfig.busyRate;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card.outlined(
                child: SwitchListTile(
                  title: const Text('Feed running'),
                  subtitle: Text(
                    config.paused
                        ? 'Paused · prices frozen'
                        : 'Live · emitting ticks',
                  ),
                  value: !config.paused,
                  onChanged: (running) => cubit.setPaused(paused: !running),
                ),
              ),
              const SizedBox(height: 16),
              Card.outlined(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel('TICK RATE PER STOCK'),
                      const SizedBox(height: 12),
                      SegmentedButton<double>(
                        showSelectedIcon: false,
                        emptySelectionAllowed: true,
                        segments: [
                          for (final (label, value) in _presets)
                            ButtonSegment(
                              value: value,
                              label: Text(
                                '$label\n${FeedStatusChip.rateLabel(value)}',
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                        selected: {
                          for (final (_, value) in _presets)
                            if (value == rate) value,
                        },
                        onSelectionChanged: (selection) {
                          if (selection.isNotEmpty) {
                            cubit.setRate(selection.first);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Text('Custom'),
                          Expanded(
                            child: Slider(
                              value: rate,
                              min: FeedConfig.minRate,
                              max: FeedConfig.maxRate,
                              divisions: 39,
                              label: FeedStatusChip.rateLabel(rate),
                              onChanged: (value) =>
                                  cubit.setRate(value, persist: false),
                              onChangeEnd: cubit.setRate,
                            ),
                          ),
                          SizedBox(
                            width: 48,
                            child: Text(
                              FeedStatusChip.rateLabel(rate),
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: stress
                              ? scheme.tertiaryContainer
                              : scheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '≈ ${total.round()} ticks/sec across 10 stocks. '
                          '${stress ? _stressNote : _normalNote}',
                          style: TextStyle(
                            height: 1.45,
                            color: stress
                                ? scheme.onTertiaryContainer
                                : scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card.outlined(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Show performance overlay'),
                      value: state.showPerformanceOverlay,
                      onChanged: (visible) =>
                          cubit.setPerformanceOverlay(visible: visible),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: Text(
                        'Reset prices to base',
                        style: TextStyle(color: scheme.error),
                      ),
                      trailing: const Icon(Icons.restart_alt),
                      onTap: () async {
                        await cubit.resetPrices();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Prices reset to previous close'),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Ticks are staggered per stock. Prices move in ₹0.05 steps '
                'within ±20% of previous close.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
