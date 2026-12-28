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
import '../favorites/favorites_view.dart';
import '../history/history_screen.dart';
import '../library/library_screen.dart';
import '../settings/settings_providers.dart';

/// Most recent `reading_progress` row keyed by `mangaId` for Home list view.
final latestProgressByMangaProvider =
    StreamProvider.autoDispose<Map<String, ReadingProgressData>>((ref) {
      return ref.watch(appDatabaseProvider).watchAllProgress().map((rows) {
        final map = <String, ReadingProgressData>{};
        for (final row in rows) {
          map.putIfAbsent(row.mangaId, () => row);
        }
        return map;
      });
    });

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettingsState();
    final isGrid = settings.isHomeGrid;

    final favoritesAsync = ref.watch(favoritesProvider);
    final progressMap =
        ref.watch(latestProgressByMangaProvider).value ??
        const <String, ReadingProgressData>{};
    final historyAsync = ref.watch(historyProvider);
    final titles =
        ref.watch(mangaTitleMapProvider).value ?? const <String, String>{};
    final latest = historyAsync.value?.firstOrNull;
    final newAsync = ref.watch(newMangaProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            tooltip: l10n.homeHistoryTooltip,
            icon: const Icon(Icons.history_rounded),
            onPressed: () => context.push('/history'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final currentFavorites = favoritesAsync.value ?? const <LibraryEntry>[];
          for (final entry in currentFavorites) {
            ref.invalidate(mangaDetailsProvider(entry.mangaId));
          }
          ref.invalidate(newMangaProvider);
          await ref.read(newMangaProvider.future).catchError(
            (_) => const PagedResult<MangaSummary>(
              items: [],
              total: 0,
              offset: 0,
              limit: 0,
            ),
          );
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            VinetaSectionHeader(
              title: l10n.favoritesTitle,
              trailing: _HomeViewModeToggle(
                isGrid: isGrid,
                onChanged: (mode) =>
                    ref.read(appSettingsProvider.notifier).setHomeViewMode(mode),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            favoritesAsync.when(
              loading: () => const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => VinetaSurfaceCard(
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.error),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        localizeAppError(error, l10n),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return VinetaSurfaceCard(
                    onTap: () => context.go('/explore'),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.favorite_border_rounded,
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.favoritesEmptyTitle,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.favoritesEmptySubtitle,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  );
                }

                if (isGrid) {
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: AppSpacing.md,
                          crossAxisSpacing: AppSpacing.md,
                          childAspectRatio: 0.56,
                        ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final entry = items[index];
                      return _FavoriteGridItem(
                        entry: entry,
                        fallbackTitle: titles[entry.mangaId] ?? entry.mangaId,
                      );
                    },
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final entry = items[index];
                    return _FavoriteListItem(
                      entry: entry,
                      fallbackTitle: titles[entry.mangaId] ?? entry.mangaId,
                      progress: progressMap[entry.mangaId],
                    );
                  },
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            VinetaSectionHeader(
              title: l10n.homeContinueReading,
              trailing: latest != null
                  ? TextButton(
                      onPressed: () => context.push('/history'),
                      child: Text(l10n.historyTitle),
                    )
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            if (latest != null)
              VinetaSurfaceCard(
                onTap: () => context.push(
                  '/reader/${latest.chapterId}?mangaId=${latest.mangaId}&startPage=${latest.pageIndex}',
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titles[latest.mangaId] ?? latest.mangaId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Página ${latest.pageIndex + 1}${latest.totalPages > 0 ? ' / ${latest.totalPages}' : ''}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              )
            else
              VinetaSurfaceCard(
                onTap: () => context.go('/explore'),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.auto_stories_outlined,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.homeEmptyTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.homeEmptySubtitle,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.xl),
            MangaFeedCarouselSection(
              title: l10n.homeNewTitles,
              items: newAsync.value?.items,
              isLoading: newAsync.isLoading,
              error: newAsync.error,
              onRetry: () => ref.invalidate(newMangaProvider),
              onTapManga: (manga) => context.push('/manga/${manga.id}'),
              trailing: TextButton(
                onPressed: () {
                  ref
                      .read(exploreQueryProvider.notifier)
                      .update(
                        ref
                            .read(exploreQueryProvider)
                            .copyWith(
                              clearQuery: true,
                              sort: MangaSort.createdAt,
                              offset: 0,
                            ),
                      );
                  context.go('/explore');
                },
                child: Text(l10n.exploreTitle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeViewModeToggle extends StatelessWidget {
  const _HomeViewModeToggle({required this.isGrid, required this.onChanged});

  final bool isGrid;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.chipRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeIconButton(
            tooltip: 'Cuadrícula',
            icon: Icons.grid_view_rounded,
            selected: isGrid,
            onTap: () => onChanged('grid'),
          ),
          _ModeIconButton(
            tooltip: 'Lista',
            icon: Icons.view_list_rounded,
            selected: !isGrid,
            onTap: () => onChanged('list'),
          ),
        ],
      ),
    );
  }
}

class _ModeIconButton extends StatelessWidget {
  const _ModeIconButton({
    required this.tooltip,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.chipRadius - 1),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.accent.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSpacing.chipRadius - 1),
          ),
          child: Icon(
            icon,
            size: 18,
            color: selected ? AppColors.accent : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _FavoriteGridItem extends ConsumerWidget {
  const _FavoriteGridItem({
    required this.entry,
    required this.fallbackTitle,
  });

  final LibraryEntry entry;
  final String fallbackTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(mangaDetailsProvider(entry.mangaId)).value;
    final manga =
        details ??
        MangaSummary(
          id: entry.mangaId,
          source: 'mangadex',
          title: fallbackTitle,
        );
    return VinetaMangaCard(
      manga: manga,
      onTap: () => context.push('/manga/${entry.mangaId}'),
    );
  }
}

class _FavoriteListItem extends ConsumerWidget {
  const _FavoriteListItem({
    required this.entry,
    required this.fallbackTitle,
    required this.progress,
  });

  final LibraryEntry entry;
  final String fallbackTitle;
  final ReadingProgressData? progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final details = ref.watch(mangaDetailsProvider(entry.mangaId)).value;
    final title = details?.title ?? fallbackTitle;
    final coverUrl = details?.coverUrl(size: 256);

    final progressText = _formatProgress(l10n, entry, progress);
    final ratio =
        (progress != null && progress!.totalPages > 0)
            ? ((progress!.pageIndex + 1) / progress!.totalPages).clamp(0.0, 1.0)
            : null;

    return VinetaSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      onTap: () => context.push('/manga/${entry.mangaId}'),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            height: 74,
            child: VinetaCoverImage(
              url: coverUrl,
              borderRadius: AppSpacing.chipRadius,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  progressText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (ratio != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 3,
                      backgroundColor: AppColors.border,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (entry.lastChapterId != null)
            IconButton(
              tooltip: l10n.mangaDetailsResume,
              icon: const Icon(
                Icons.play_arrow_rounded,
                color: AppColors.accent,
              ),
              onPressed: () => context.push(
                '/reader/${entry.lastChapterId}?mangaId=${entry.mangaId}',
              ),
            )
          else
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
        ],
      ),
    );
  }

  String _formatProgress(
    AppLocalizations l10n,
    LibraryEntry entry,
    ReadingProgressData? progress,
  ) {
    if (progress != null) {
      final pageLabel =
          'Página ${progress.pageIndex + 1}${progress.totalPages > 0 ? ' / ${progress.totalPages}' : ''}';
      return progress.isCompleted ? '$pageLabel · Completado' : pageLabel;
    }
    if (entry.lastChapterId != null) {
      return 'En progreso';
    }
    return switch (entry.status) {
      'reading' => l10n.libraryStatusReading,
      'plan_to_read' => l10n.libraryStatusPlanToRead,
      'completed' => l10n.libraryStatusCompleted,
      'on_hold' => l10n.libraryStatusOnHold,
      'dropped' => l10n.libraryStatusDropped,
      _ => entry.status,
    };
  }
}
