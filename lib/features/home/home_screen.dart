import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../data/providers/manga_provider.dart';
import '../../l10n/app_localizations.dart';
import '../catalog/catalog_providers.dart';
import '../history/history_screen.dart';
import '../library/library_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final historyAsync = ref.watch(historyProvider);
    final titles =
        ref.watch(mangaTitleMapProvider).value ?? const <String, String>{};
    final latest = historyAsync.value?.firstOrNull;

    final recentAsync = ref.watch(recentlyUpdatedMangaProvider);
    final popularAsync = ref.watch(popularMangaProvider);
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
          ref.invalidate(recentlyUpdatedMangaProvider);
          ref.invalidate(popularMangaProvider);
          ref.invalidate(newMangaProvider);
          await Future.wait<Object?>([
            ref.read(recentlyUpdatedMangaProvider.future).catchError(
              (_) => const PagedResult<MangaSummary>(
                items: [],
                total: 0,
                offset: 0,
                limit: 0,
              ),
            ),
            ref.read(popularMangaProvider.future).catchError(
              (_) => const PagedResult<MangaSummary>(
                items: [],
                total: 0,
                offset: 0,
                limit: 0,
              ),
            ),
            ref.read(newMangaProvider.future).catchError(
              (_) => const PagedResult<MangaSummary>(
                items: [],
                total: 0,
                offset: 0,
                limit: 0,
              ),
            ),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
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
            _HomeFeedSection(
              title: l10n.homeRecentUpdates,
              asyncData: recentAsync,
              onRetry: () => ref.invalidate(recentlyUpdatedMangaProvider),
              onSeeAll: () {
                ref
                    .read(exploreQueryProvider.notifier)
                    .update(
                      ref
                          .read(exploreQueryProvider)
                          .copyWith(
                            clearQuery: true,
                            sort: MangaSort.latestUploadedChapter,
                            offset: 0,
                          ),
                    );
                context.go('/explore');
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            _HomeFeedSection(
              title: l10n.homePopular,
              asyncData: popularAsync,
              onRetry: () => ref.invalidate(popularMangaProvider),
              onSeeAll: () {
                ref
                    .read(exploreQueryProvider.notifier)
                    .update(
                      ref
                          .read(exploreQueryProvider)
                          .copyWith(
                            clearQuery: true,
                            sort: MangaSort.followedCount,
                            offset: 0,
                          ),
                    );
                context.go('/explore');
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            _HomeFeedSection(
              title: l10n.homeNewTitles,
              asyncData: newAsync,
              onRetry: () => ref.invalidate(newMangaProvider),
              onSeeAll: () {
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
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeFeedSection extends StatelessWidget {
  const _HomeFeedSection({
    required this.title,
    required this.asyncData,
    required this.onRetry,
    required this.onSeeAll,
  });

  final String title;
  final AsyncValue<PagedResult<MangaSummary>> asyncData;
  final VoidCallback onRetry;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VinetaSectionHeader(
          title: title,
          trailing: TextButton(
            onPressed: onSeeAll,
            child: Text(l10n.exploreTitle),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        asyncData.when(
          loading: () => const SizedBox(
            height: 204,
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
                TextButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
              ],
            ),
          ),
          data: (page) {
            if (page.items.isEmpty) {
              return VinetaSurfaceCard(
                child: Row(
                  children: [
                    const Icon(
                      Icons.inbox_outlined,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Sin resultados disponibles en los idiomas configurados.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              );
            }
            return SizedBox(
              height: 204,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: page.items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, index) {
                  final manga = page.items[index];
                  return VinetaMangaCard(
                    manga: manga,
                    width: 112,
                    onTap: () => context.push('/manga/${manga.id}'),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}
