import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/presentation/cubit/watchlist_cubit.dart';

/// Horizontal chips, one per watchlist, plus a "new watchlist" button.
class WatchlistTabs extends StatelessWidget {
  const WatchlistTabs({required this.onCreate, super.key});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return BlocSelector<WatchlistCubit, WatchlistState, WatchlistCollection>(
      selector: (state) => state.collection,
      builder: (context, collection) {
        return SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              for (final list in collection.lists) ...[
                ChoiceChip(
                  key: ValueKey(list.id),
                  label: Text(list.name),
                  selected: list.id == collection.selectedId,
                  showCheckmark: false,
                  onSelected: (_) =>
                      context.read<WatchlistCubit>().select(list.id),
                ),
                const SizedBox(width: 8),
              ],
              IconButton.outlined(
                tooltip: 'New watchlist',
                onPressed: onCreate,
                icon: const Icon(Icons.add, size: 18),
                style: IconButton.styleFrom(
                  side: BorderSide(color: scheme.outline),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
