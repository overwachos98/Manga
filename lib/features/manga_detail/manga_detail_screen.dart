import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/providers/core_providers.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../data/providers/manga_provider.dart';
import '../../l10n/app_localizations.dart';
import '../catalog/catalog_providers.dart';
import '../settings/settings_providers.dart';

class MangaDetailScreen extends ConsumerWidget {
  const MangaDetailScreen({super.key, required this.mangaId});

  final String mangaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettingsState();
    final detailsAsync = ref.watch(mangaDetailsProvider(mangaId));
    final feedArgs = (
      mangaId: mangaId,
      languages: settings.chapterLanguages,
      descending: true,
      offset: 0,
    );
    final feedAsync = ref.watch(mangaFeedProvider(feedArgs));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.mangaDetailsTitle),
        actions: [
          IconButton(
            tooltip: l10n.favoritesTitle,
            icon: const Icon(Icons.favorite_border_rounded),
            onPressed: () async {
              await ref.read(appDatabaseProvider).toggleFavorite(mangaId);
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
            onPressed: () => ref.invalidate(mangaDetailsProvider(mangaId)),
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
            VinetaSectionHeader(title: l10n.mangaDetailsChapters),
            const SizedBox(height: AppSpacing.md),
            feedAsync.when(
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
                          ref.invalidate(mangaFeedProvider(feedArgs)),
                      child: Text(l10n.commonRetry),
                    ),
                  ],
                ),
              ),
              data: (page) {
                if (page.items.isEmpty) {
                  return VinetaSurfaceCard(
                    child: Text(
                      'No hay capítulos en los idiomas seleccionados.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final chapter in page.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _ChapterTile(
                          chapter: chapter,
                          onTap: () {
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
                              '/reader/${chapter.id}?mangaId=$mangaId',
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
  const _ChapterTile({required this.chapter, required this.onTap});

  final ChapterSummary chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final number = chapter.chapterNumber ?? '?';
    final titleSuffix =
        chapter.title != null && chapter.title!.trim().isNotEmpty
        ? ' · ${chapter.title!.trim()}'
        : '';
    return VinetaSurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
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
                  '${chapter.language} · ${chapter.scanlationGroup ?? 'Sin grupo'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Icon(
            chapter.isExternal
                ? Icons.open_in_new_rounded
                : Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
            size: 20,
          ),
        ],
      ),
    );
  }
}
