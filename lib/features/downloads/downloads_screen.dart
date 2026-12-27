import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';

final cachedChaptersProvider = StreamProvider.autoDispose<List<CachedChapter>>((
  ref,
) {
  return ref.watch(appDatabaseProvider).watchCachedChapters();
});

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cachedAsync = ref.watch(cachedChaptersProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.downloadsTitle)),
      body: cachedAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return VinetaEmptyState(
              icon: Icons.download_for_offline_outlined,
              title: l10n.downloadsEmptyTitle,
              subtitle: l10n.downloadsEmptySubtitle,
            );
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final entry = items[index];
              return ListTile(
                leading: const Icon(Icons.offline_pin_outlined),
                title: Text(entry.chapterId),
                subtitle: Text(
                  '${entry.downloadedPages}/${entry.totalPages} · ${entry.status}',
                ),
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
