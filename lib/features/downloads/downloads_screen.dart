import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../core/storage/image_cache_service.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../settings/settings_providers.dart';

final cachedChaptersProvider = StreamProvider.autoDispose<List<CachedChapter>>((
  ref,
) {
  return ref.watch(appDatabaseProvider).watchCachedChapters();
});

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  Future<void> _deleteChapter(WidgetRef ref, String chapterId) async {
    final db = ref.read(appDatabaseProvider);
    final pages = await db.getCachedPages(chapterId);
    for (final page in pages) {
      try {
        final file = File(page.localPath);
        if (await file.exists()) await file.delete();
      } on Object {
        // Ignore missing/locked files.
      }
    }
    await db.deleteCachedChapter(chapterId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cachedAsync = ref.watch(cachedChaptersProvider);
    final tempBytesAsync = ref.watch(tempCacheSizeBytesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.downloadsTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: VinetaSurfaceCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.cleaning_services_outlined,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Caché temporal de lectura',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          tempBytesAsync.when(
                            data: formatStorageBytes,
                            loading: () => 'Calculando...',
                            error: (_, _) => '0 B',
                          ),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await ref.read(imageCacheServiceProvider).clearCache();
                      ref.invalidate(tempCacheSizeBytesProvider);
                    },
                    child: const Text('Limpiar'),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: cachedAsync.when(
              data: (items) {
                if (items.isEmpty) {
                  return VinetaEmptyState(
                    icon: Icons.download_for_offline_outlined,
                    title: l10n.downloadsEmptyTitle,
                    subtitle: l10n.downloadsEmptySubtitle,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final entry = items[index];
                    return VinetaSurfaceCard(
                      padding: EdgeInsets.zero,
                      onTap: entry.status == 'completed'
                          ? () => context.push(
                              '/reader/${entry.chapterId}?mangaId=${entry.mangaId}&isOffline=true',
                            )
                          : null,
                      child: ListTile(
                        leading: const Icon(
                          Icons.offline_pin_outlined,
                          color: AppColors.accent,
                        ),
                        title: Text(
                          entry.chapterId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${entry.downloadedPages}/${entry.totalPages} · ${entry.status} · ${formatStorageBytes(entry.bytesSize)}',
                        ),
                        trailing: IconButton(
                          tooltip: 'Eliminar',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () => _deleteChapter(ref, entry.chapterId),
                        ),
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
          ),
        ],
      ),
    );
  }
}
