import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../data/providers/manga_provider.dart';
import '../../l10n/app_localizations.dart';
import '../catalog/catalog_providers.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      ref.read(exploreQueryProvider.notifier).setSearch(value);
    });
  }

  void _openFilters() {
    final current = ref.read(exploreQueryProvider);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _ExploreFilterSheet(
        initialQuery: current,
        onApply: (next) {
          ref.read(exploreQueryProvider.notifier).update(next);
        },
        onReset: () {
          _searchController.clear();
          ref.read(exploreQueryProvider.notifier).reset();
          setState(() {});
        },
      ),
    );
  }

  int _activeFilterCount(MangaQuery q) {
    var count = 0;
    if (q.includedTags.isNotEmpty) count += q.includedTags.length;
    if (q.statuses.isNotEmpty) count += q.statuses.length;
    if (q.sort != MangaSort.followedCount && q.sort != MangaSort.relevance) {
      count += 1;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = ref.watch(exploreQueryProvider);
    final resultsAsync = ref.watch(exploreResultsProvider);
    final filterCount = _activeFilterCount(query);
    final showDiscoverySections =
        (query.query == null || query.query!.trim().isEmpty) &&
        query.offset == 0;
    final recentAsync = showDiscoverySections
        ? ref.watch(recentlyUpdatedMangaProvider)
        : null;
    final popularAsync = showDiscoverySections
        ? ref.watch(popularMangaProvider)
        : null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.exploreTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchChanged,
                    onSubmitted: (value) {
                      _debounce?.cancel();
                      ref.read(exploreQueryProvider.notifier).setSearch(value);
                    },
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _debounce?.cancel();
                                _searchController.clear();
                                ref
                                    .read(exploreQueryProvider.notifier)
                                    .setSearch('');
                                setState(() {});
                              },
                            )
                          : null,
                      hintText: l10n.exploreSearchHint,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                VinetaSurfaceCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  onTap: _openFilters,
                  child: Badge(
                    isLabelVisible: filterCount > 0,
                    label: Text('$filterCount'),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: AppColors.textPrimary,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: resultsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => VinetaEmptyState(
                icon: Icons.error_outline_rounded,
                title: l10n.exploreTitle,
                subtitle: localizeAppError(error, l10n),
                action: FilledButton.icon(
                  onPressed: () => ref.invalidate(exploreResultsProvider),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(l10n.commonRetry),
                ),
              ),
              data: (page) {
                if (page.items.isEmpty) {
                  return VinetaEmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Sin resultados',
                    subtitle: l10n.exploreEmptySubtitle,
                    action: TextButton(
                      onPressed: () {
                        _debounce?.cancel();
                        _searchController.clear();
                        ref.read(exploreQueryProvider.notifier).reset();
                        setState(() {});
                      },
                      child: const Text('Limpiar filtros'),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(exploreResultsProvider);
                    final futures = <Future<Object?>>[
                      ref.read(exploreResultsProvider.future).catchError(
                        (_) => const PagedResult<MangaSummary>(
                          items: [],
                          total: 0,
                          offset: 0,
                          limit: 0,
                        ),
                      ),
                    ];
                    if (showDiscoverySections) {
                      ref.invalidate(recentlyUpdatedMangaProvider);
                      ref.invalidate(popularMangaProvider);
                      futures.addAll([
                        ref
                            .read(recentlyUpdatedMangaProvider.future)
                            .catchError(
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
                      ]);
                    }
                    await Future.wait<Object?>(futures);
                  },
                  child: CustomScrollView(
                    slivers: [
                      if (showDiscoverySections &&
                          recentAsync != null &&
                          popularAsync != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              0,
                              AppSpacing.lg,
                              AppSpacing.lg,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MangaFeedCarouselSection(
                                  title: l10n.homeRecentUpdates,
                                  items: recentAsync.value?.items,
                                  isLoading: recentAsync.isLoading,
                                  error: recentAsync.error,
                                  onRetry: () => ref.invalidate(
                                    recentlyUpdatedMangaProvider,
                                  ),
                                  onTapManga: (manga) =>
                                      context.push('/manga/${manga.id}'),
                                  trailing: TextButton(
                                    onPressed: () {
                                      ref
                                          .read(exploreQueryProvider.notifier)
                                          .update(
                                            query.copyWith(
                                              clearQuery: true,
                                              sort: MangaSort
                                                  .latestUploadedChapter,
                                              offset: 0,
                                            ),
                                          );
                                    },
                                    child: const Text('Ordenar'),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                MangaFeedCarouselSection(
                                  title: l10n.homePopular,
                                  items: popularAsync.value?.items,
                                  isLoading: popularAsync.isLoading,
                                  error: popularAsync.error,
                                  onRetry: () =>
                                      ref.invalidate(popularMangaProvider),
                                  onTapManga: (manga) =>
                                      context.push('/manga/${manga.id}'),
                                  trailing: TextButton(
                                    onPressed: () {
                                      ref
                                          .read(exploreQueryProvider.notifier)
                                          .update(
                                            query.copyWith(
                                              clearQuery: true,
                                              sort: MangaSort.followedCount,
                                              offset: 0,
                                            ),
                                          );
                                    },
                                    child: const Text('Ordenar'),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                VinetaSectionHeader(title: l10n.exploreTitle),
                              ],
                            ),
                          ),
                        ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        sliver: SliverGrid.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: AppSpacing.md,
                                crossAxisSpacing: AppSpacing.md,
                                childAspectRatio: 0.56,
                              ),
                          itemCount: page.items.length,
                          itemBuilder: (context, index) {
                            final manga = page.items[index];
                            return VinetaMangaCard(
                              manga: manga,
                              onTap: () => context.push('/manga/${manga.id}'),
                            );
                          },
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              OutlinedButton(
                                onPressed: query.offset > 0
                                    ? () {
                                        final prev =
                                            (query.offset - query.limit).clamp(
                                              0,
                                              ApiConstants.maxOffsetPlusLimit,
                                            );
                                        ref
                                            .read(exploreQueryProvider.notifier)
                                            .setOffset(prev);
                                      }
                                    : null,
                                child: const Text('Anterior'),
                              ),
                              Text(
                                '${query.offset + 1}–${query.offset + page.items.length} / ${page.total}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              OutlinedButton(
                                onPressed: page.hasMore
                                    ? () {
                                        ref
                                            .read(exploreQueryProvider.notifier)
                                            .setOffset(
                                              query.offset + page.limit,
                                            );
                                      }
                                    : null,
                                child: const Text('Siguiente'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreFilterSheet extends ConsumerStatefulWidget {
  const _ExploreFilterSheet({
    required this.initialQuery,
    required this.onApply,
    required this.onReset,
  });

  final MangaQuery initialQuery;
  final ValueChanged<MangaQuery> onApply;
  final VoidCallback onReset;

  @override
  ConsumerState<_ExploreFilterSheet> createState() =>
      _ExploreFilterSheetState();
}

class _ExploreFilterSheetState extends ConsumerState<_ExploreFilterSheet> {
  late MangaSort _sort;
  late Set<String> _statuses;
  late Set<String> _ratings;
  late Set<String> _languages;
  late Set<String> _includedTags;

  @override
  void initState() {
    super.initState();
    _sort = widget.initialQuery.sort;
    _statuses = widget.initialQuery.statuses.toSet();
    _ratings = widget.initialQuery.contentRatings.toSet();
    _languages = widget.initialQuery.languages.toSet();
    _includedTags = widget.initialQuery.includedTags.toSet();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tagsAsync = ref.watch(mangaTagsProvider);

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        minChildSize: 0.45,
        builder: (context, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.exploreFilters,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        widget.onReset();
                        Navigator.of(context).pop();
                      },
                      child: const Text('Restablecer'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Text('Ordenar por', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final option in const [
                          (MangaSort.followedCount, 'Populares'),
                          (MangaSort.latestUploadedChapter, 'Recientes'),
                          (MangaSort.createdAt, 'Nuevos'),
                          (MangaSort.rating, 'Calificación'),
                          (MangaSort.year, 'Año'),
                          (MangaSort.title, 'Título'),
                        ])
                          ChoiceChip(
                            label: Text(option.$2),
                            selected: _sort == option.$1,
                            onSelected: (_) => setState(() => _sort = option.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Estado', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final option in const [
                          ('ongoing', 'En curso'),
                          ('completed', 'Completado'),
                          ('hiatus', 'En pausa'),
                          ('cancelled', 'Cancelado'),
                        ])
                          FilterChip(
                            label: Text(option.$2),
                            selected: _statuses.contains(option.$1),
                            onSelected: (selected) => setState(() {
                              if (selected) {
                                _statuses.add(option.$1);
                              } else {
                                _statuses.remove(option.$1);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.settingsContentRatings,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final option in const [
                          ('safe', 'Seguro'),
                          ('suggestive', 'Sugerente'),
                          ('erotica', 'Erótico'),
                        ])
                          FilterChip(
                            label: Text(option.$2),
                            selected: _ratings.contains(option.$1),
                            onSelected: (selected) => setState(() {
                              if (selected) {
                                _ratings.add(option.$1);
                              } else if (_ratings.length > 1) {
                                _ratings.remove(option.$1);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.settingsChapterLanguages,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final option in const [
                          ('es-la', 'Español (LA)'),
                          ('es', 'Español (ES)'),
                          ('en', 'English'),
                        ])
                          FilterChip(
                            label: Text(option.$2),
                            selected: _languages.contains(option.$1),
                            onSelected: (selected) => setState(() {
                              if (selected) {
                                _languages.add(option.$1);
                              } else if (_languages.length > 1) {
                                _languages.remove(option.$1);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Géneros', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    tagsAsync.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, _) => Text(
                        l10n.errorGeneric,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      data: (tags) {
                        final genres = tags
                            .where((t) => t.group == 'genre')
                            .toList(growable: false);
                        return Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final tag in genres)
                              FilterChip(
                                label: Text(tag.name),
                                selected: _includedTags.contains(tag.id),
                                onSelected: (selected) => setState(() {
                                  if (selected) {
                                    _includedTags.add(tag.id);
                                  } else {
                                    _includedTags.remove(tag.id);
                                  }
                                }),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      widget.onApply(
                        widget.initialQuery.copyWith(
                          sort: _sort,
                          statuses: _statuses.toList(growable: false),
                          contentRatings: _ratings.isEmpty
                              ? ApiConstants.defaultContentRatings
                              : _ratings.toList(growable: false),
                          languages: _languages.isEmpty
                              ? ApiConstants.defaultChapterLanguages
                              : _languages.toList(growable: false),
                          includedTags: _includedTags.toList(growable: false),
                          offset: 0,
                        ),
                      );
                      Navigator.of(context).pop();
                    },
                    child: const Text('Aplicar filtros'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
