import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../data/providers/manga_provider.dart';
import '../../l10n/app_localizations.dart';
import '../catalog/catalog_providers.dart';
import '../downloads/chapter_download_service.dart';
import '../downloads/downloads_screen.dart';
import '../settings/settings_providers.dart';

class MangaDetailScreen extends ConsumerStatefulWidget {
  const MangaDetailScreen({super.key, required this.mangaId});

  final String mangaId;

  @override
  ConsumerState<MangaDetailScreen> createState() => _MangaDetailScreenState();
}

class _MangaDetailScreenState extends ConsumerState<MangaDetailScreen> {
  bool _descending = true;
  bool _showUnavailable = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettingsState();
    final detailsAsync = ref.watch(mangaDetailsProvider(widget.mangaId));
    final hasEsLa = settings.chapterLanguages.contains('es-la');
    final hasEs = settings.chapterLanguages.contains('es');
    final canEnableBothSpanish = hasEsLa && !hasEs;
    final feedArgs = (
      mangaId: widget.mangaId,
      languagesKey: settings.chapterLanguages.join(','),
      ratingsKey: settings.contentRatings.join(','),
      includeUnavailable: true,
    );
    final chaptersAsync = ref.watch(mangaAllChaptersProvider(feedArgs));

    Future<void> enableBothSpanish() async {
      final next = <String>{...settings.chapterLanguages, 'es-la', 'es'}
          .toList(growable: false);
      await ref.read(appSettingsProvider.notifier).setChapterLanguages(next);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.mangaDetailsTitle),
        actions: [
          IconButton(
            tooltip: l10n.favoritesTitle,
            icon: const Icon(Icons.favorite_border_rounded),
            onPressed: () async {
              await ref.read(appDatabaseProvider).toggleFavorite(widget.mangaId);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Actualizado en favoritos')),
              );
            },
          ),
        ],
      ),
      body: detailsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => VinetaEmptyState(
          icon: Icons.error_outline_rounded,
          title: l10n.mangaDetailsTitle,
          subtitle:
              '${localizeAppError(error, l10n)}\n\n${l10n.mangaDetailsAttribution}',
          action: FilledButton.icon(
            onPressed: () =>
                ref.invalidate(mangaDetailsProvider(widget.mangaId)),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(l10n.commonRetry),
          ),
        ),
        data: (manga) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 112,
                  child: AspectRatio(
                    aspectRatio: 0.7,
                    child: VinetaCoverImage(url: manga.coverUrl(size: 512)),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        manga.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (manga.authors.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          manga.authors.join(', '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          _MetaBadge(manga.status),
                          if (manga.year != null) _MetaBadge('${manga.year}'),
                          _MetaBadge(manga.contentRating),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (manga.description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                manga.description,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
            ],
            if (manga.tags.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final tag in manga.tags.take(10)) _MetaBadge(tag),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.mangaDetailsAttribution,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xl),
            VinetaSectionHeader(
              title: chaptersAsync.when(
                data: (res) =>
                    '${l10n.mangaDetailsChapters} (${res.availableChapters.length})',
                loading: () => l10n.mangaDetailsChapters,
                error: (_, _) => l10n.mangaDetailsChapters,
              ),
              trailing: IconButton(
                tooltip: _descending ? 'Más recientes primero' : 'Desde el inicio',
                icon: Icon(
                  _descending
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  size: 20,
                ),
                onPressed: () => setState(() => _descending = !_descending),
              ),
            ),
            if (canEnableBothSpanish) ...[
              const SizedBox(height: AppSpacing.sm),
              VinetaSurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.translate_rounded,
                      size: 18,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        '¿Faltan capítulos en es-la? Incluye también es.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    TextButton(
                      onPressed: enableBothSpanish,
                      child: const Text('Incluir es'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            chaptersAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => VinetaSurfaceCard(
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: Text(localizeAppError(error, l10n))),
                    TextButton(
                      onPressed: () =>
                          ref.invalidate(mangaAllChaptersProvider(feedArgs)),
                      child: Text(l10n.commonRetry),
                    ),
                  ],
                ),
              ),
              data: (result) {
                final sourceList = _showUnavailable
                    ? result.chapters
                    : result.availableChapters;
                final displayList = _descending
                    ? sourceList
                    : sourceList.reversed.toList(growable: false);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (result.unavailableCount > 0) ...[
                      VinetaSurfaceCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                '${result.unavailableCount} capítulo(s) no disponible(s) o retirado(s) en MangaDex.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            TextButton(
                              onPressed: () => setState(
                                () => _showUnavailable = !_showUnavailable,
                              ),
                              child: Text(
                                _showUnavailable ? 'Ocultar' : 'Ver',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (result.wasCapped) ...[
                      Text(
                        'Mostrando el límite máximo permitido por MangaDex (10,000 entradas).',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (displayList.isEmpty)
                      VinetaSurfaceCard(
                        child: Text(
                          'No hay capítulos disponibles en los idiomas seleccionados (${settings.chapterLanguages.join(', ')}).',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      )
                    else
                      for (final chapter in displayList)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _ChapterTile(
                            chapter: chapter,
                            download: ref.watch(
                              cachedChaptersByIdProvider.select(
                                (map) => map[chapter.id],
                              ),
                            ),
                            onDownload: () async {
                              try {
                                await ref
                                    .read(chapterDownloadServiceProvider)
                                    .downloadChapter(
                                      chapterId: chapter.id,
                                      mangaId: widget.mangaId,
                                      quality: settings.imageQuality,
                                      wifiOnly: settings.wifiOnlyDownloads,
                                    );
                              } on WifiRequiredException catch (err) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(err.toString())),
                                );
                              }
                            },
                            onCancel: () => ref
                                .read(chapterDownloadServiceProvider)
                                .cancelDownload(chapter.id),
                            onDelete: () => ref
                                .read(chapterDownloadServiceProvider)
                                .deleteDownload(chapter.id),
                            onTap: () {
                              if (chapter.isUnavailable) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Este capítulo fue retirado o no está disponible en MangaDex.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              if (chapter.isExternal) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Capítulo externo: ${chapter.externalUrl}',
                                    ),
                                  ),
                                );
                                return;
                              }
                              context.push(
                                '/reader/${chapter.id}?mangaId=${widget.mangaId}',
                              );
                            },
                          ),
                        ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.chipRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({
    required this.chapter,
    required this.download,
    required this.onDownload,
    required this.onCancel,
    required this.onDelete,
    required this.onTap,
  });

  final ChapterSummary chapter;
  final CachedChapter? download;
  final VoidCallback onDownload;
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final number = chapter.chapterNumber ?? '?';
    final titleSuffix =
        chapter.title != null && chapter.title!.trim().isNotEmpty
        ? ' · ${chapter.title!.trim()}'
        : '';
    final dl = download;
    final canDownload = !chapter.isUnavailable && !chapter.isExternal;
    final statusSuffix = chapter.isUnavailable
        ? ' · No disponible'
        : dl == null
        ? ''
        : dl.status == 'downloading'
        ? ' · Descargando ${dl.downloadedPages}/${dl.totalPages}'
        : dl.status == 'completed'
        ? ' · Descargado'
        : dl.status == 'failed'
        ? ' · Error al descargar'
        : '';
    final subtitleColor = chapter.isUnavailable || dl?.status == 'failed'
        ? AppColors.warning
        : dl?.status == 'completed'
        ? AppColors.accent
        : AppColors.textSecondary;

    final progress = dl != null && dl.totalPages > 0
        ? (dl.downloadedPages / dl.totalPages).clamp(0.0, 1.0)
        : null;

    return Opacity(
      opacity: chapter.isUnavailable ? 0.55 : 1.0,
      child: VinetaSurfaceCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cap. $number$titleSuffix',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${chapter.language} · ${chapter.scanlationGroup ?? 'Sin grupo'}$statusSuffix',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: subtitleColor),
                  ),
                ],
              ),
            ),
            if (!canDownload)
              Icon(
                chapter.isUnavailable
                    ? Icons.block_rounded
                    : Icons.open_in_new_rounded,
                color: chapter.isUnavailable
                    ? AppColors.warning
                    : AppColors.textSecondary,
                size: 20,
              )
            else if (dl?.status == 'downloading') ...[
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 2,
                  color: AppColors.accent,
                ),
              ),
              IconButton(
                tooltip: 'Cancelar descarga',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                onPressed: onCancel,
              ),
            ] else if (dl?.status == 'completed') ...[
              const Icon(
                Icons.offline_pin_rounded,
                color: AppColors.accent,
                size: 18,
              ),
              IconButton(
                tooltip: 'Eliminar descarga',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                onPressed: onDelete,
              ),
            ] else if (dl?.status == 'failed') ...[
              IconButton(
                tooltip: 'Reintentar descarga',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.warning,
                  size: 20,
                ),
                onPressed: onDownload,
              ),
              IconButton(
                tooltip: 'Eliminar descarga',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                onPressed: onDelete,
              ),
            ] else
              IconButton(
                tooltip: 'Descargar capítulo',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.download_outlined,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                onPressed: onDownload,
              ),
          ],
        ),
      ),
    );
  }
}
