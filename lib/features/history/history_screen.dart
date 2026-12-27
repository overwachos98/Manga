import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';

final historyProvider = StreamProvider.autoDispose<List<ReadingHistoryData>>((
  ref,
) {
  return ref.watch(appDatabaseProvider).watchHistory();
});

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final historyAsync = ref.watch(historyProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyTitle)),
      body: historyAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return VinetaEmptyState(
              icon: Icons.history_rounded,
              title: l10n.historyEmptyTitle,
              subtitle: l10n.historyEmptySubtitle,
            );
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final entry = items[index];
              return ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(entry.mangaId),
                subtitle: Text('${entry.pageIndex}/${entry.totalPages}'),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => VinetaEmptyState(
          icon: Icons.error_outline_rounded,
          title: l10n.errorGeneric,
          subtitle: '$err',
        ),
      ),
    );
  }
}
