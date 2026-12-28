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
import 'chapter_download_service.dart';

final cachedChaptersProvider = StreamProvider.autoDispose<List<CachedChapter>>((
  ref,
) {
  return ref.watch(appDatabaseProvider).watchCachedChapters();
});

final cachedChaptersByIdProvider =
    Provider.autoDispose<Map<String, CachedChapter>>((ref) {
      final rows = ref.watch(cachedChaptersProvider).value ?? const [];
      return {for (final r in rows) r.chapterId: r};
    });

String _statusLabel(String status) => switch (status) {
  'completed' => 'Completado',
  'downloading' => 'Descargando',
  'failed' => 'Error',
  'queued' => 'En cola',
  _ => status,
};

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cachedAsync = ref.watch(cachedChaptersProvider);
    final tempBytesAsync = ref.watch(tempCacheSizeBytesProvider);
    final downloader = ref.read(chapterDownloadServiceProvider);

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
                    final isDownloading = entry.status == 'downloading';
                    final isCompleted = entry.status == 'completed';
                    final isFailed = entry.status == 'failed';
                    final progress = entry.totalPages > 0
                        ? (entry.downloadedPages / entry.totalPages).clamp(
                            0.0,
                            1.0,
                          )
                        : null;
                    final statusText = _statusLabel(entry.status);
                    final subtitleText = isFailed && entry.errorMessage != null
                        ? '${entry.downloadedPages}/${entry.totalPages} · $statusText · ${entry.errorMessage}'
                        : '${entry.downloadedPages}/${entry.totalPages} · $statusText · ${formatStorageBytes(entry.bytesSize)}';

                    return VinetaSurfaceCard(
                      padding: EdgeInsets.zero,
                      onTap: isCompleted
                          ? () => context.push(
                              '/reader/${entry.chapterId}?mangaId=${entry.mangaId}&isOffline=true',
                            )
                          : null,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListTile(
                            leading: Icon(
                              isCompleted
                                  ? Icons.offline_pin_outlined
                                  : isFailed
                                  ? Icons.error_outline_rounded
                                  : Icons.downloading_rounded,
                              color: isFailed
                                  ? AppColors.warning
                                  : AppColors.accent,
                            ),
                            title: Text(
                              entry.chapterId,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              subtitleText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              tooltip: isDownloading ? 'Cancelar' : 'Eliminar',
                              icon: Icon(
                                isDownloading
                                    ? Icons.close_rounded
                                    : Icons.delete_outline_rounded,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: () => isDownloading
                                  ? downloader.cancelDownload(entry.chapterId)
                                  : downloader.deleteDownload(entry.chapterId),
                            ),
                          ),
                          if (isDownloading)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                0,
                                AppSpacing.lg,
                                AppSpacing.sm,
                              ),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 3,
                                backgroundColor: AppColors.border,
                                valueColor: const AlwaysStoppedAnimation(
                                  AppColors.accent,
                                ),
                              ),
                            ),
                        ],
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
