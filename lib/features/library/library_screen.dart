import 'package:drift/drift.dart' show Value;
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
import '../downloads/downloads_screen.dart';
import '../favorites/favorites_view.dart';
import '../settings/settings_providers.dart';

final libraryEntriesProvider = StreamProvider.autoDispose<List<LibraryEntry>>((
  ref,
) {
  return ref.watch(appDatabaseProvider).watchLibrary();
});

/// Cached manga titles lookup (mangaId -> title) for Library/Favorites/History.
final mangaTitleMapProvider = StreamProvider.autoDispose<Map<String, String>>((
  ref,
) {
  final db = ref.watch(appDatabaseProvider);
  return db
      .select(db.mangaCache)
      .watch()
      .map((rows) => {for (final r in rows) r.id: r.title});
});

/// Completed chapter IDs keyed by `mangaId` derived from `reading_progress`.
final completedChaptersByMangaProvider =
    StreamProvider.autoDispose<Map<String, Set<String>>>((ref) {
      return ref.watch(appDatabaseProvider).watchAllProgress().map((rows) {
        final map = <String, Set<String>>{};
        for (final row in rows) {
          if (!row.isCompleted) continue;
          map.putIfAbsent(row.mangaId, () => <String>{}).add(row.chapterId);
        }
        return map;
      });
    });

/// Completed offline chapter counts keyed by `mangaId` from `cached_chapters`.
/// Temporary image cache (`img_cache/`) is never counted as downloaded.
final downloadedChapterCountsByMangaProvider =
    Provider.autoDispose<Map<String, int>>((ref) {
      final chapters =
          ref.watch(cachedChaptersProvider).value ?? const <CachedChapter>[];
      final counts = <String, int>{};
      for (final chapter in chapters) {
        if (chapter.status != 'completed') continue;
        counts[chapter.mangaId] = (counts[chapter.mangaId] ?? 0) + 1;
      }
      return counts;
    });

/// Computes chapters read versus total available chapters for a manga.
({int read, int total, double ratio, int percent})?
calculateMangaReadingProgress(
  Set<String> completedIds,
  MangaChapterListResult chapters,
) {
  final total = chapters.availableChapters.length;
  if (total <= 0) return null;

  final completedNumbers = <double>{};
  for (final chapter in chapters.rawChapters) {
    if (!completedIds.contains(chapter.id)) continue;
    final numVal = parseChapterNumber(chapter.chapterNumber);
    if (numVal != null) completedNumbers.add(numVal);
  }

  var read = 0;
  for (final chapter in chapters.availableChapters) {
    final numVal = parseChapterNumber(chapter.chapterNumber);
    if (completedIds.contains(chapter.id) ||
        (numVal != null && completedNumbers.contains(numVal))) {
      read++;
    }
  }

  final ratio = (read / total).clamp(0.0, 1.0);
  return (
    read: read,
    total: total,
    ratio: ratio,
    percent: (ratio * 100).round(),
  );
}

enum LibrarySort { recentlyAdded, title, progress, recentlyRead }

/// Sorts library entries according to [sort] using cached titles and optional
/// per-manga reading progress ratios (0.0–1.0).
List<LibraryEntry> sortLibraryEntries(
  List<LibraryEntry> entries, {
  required LibrarySort sort,
  required Map<String, String> titles,
  Map<String, double> progressByManga = const {},
}) {
  int compareTitle(LibraryEntry a, LibraryEntry b) {
    final aTitle = (titles[a.mangaId] ?? a.mangaId).toLowerCase();
    final bTitle = (titles[b.mangaId] ?? b.mangaId).toLowerCase();
    return aTitle.compareTo(bTitle);
  }

  final sorted = List<LibraryEntry>.of(entries);
  sorted.sort((a, b) => switch (sort) {
    LibrarySort.recentlyAdded => () {
      final cmp = b.addedAt.compareTo(a.addedAt);
      return cmp != 0 ? cmp : compareTitle(a, b);
    }(),
    LibrarySort.title => compareTitle(a, b),
    LibrarySort.progress => () {
      final aRatio = progressByManga[a.mangaId] ?? -1.0;
      final bRatio = progressByManga[b.mangaId] ?? -1.0;
      final cmp = bRatio.compareTo(aRatio);
      return cmp != 0 ? cmp : compareTitle(a, b);
    }(),
    LibrarySort.recentlyRead => () {
      final aRead = a.lastReadAt;
      final bRead = b.lastReadAt;
      if (aRead != null && bRead != null) {
        final cmp = bRead.compareTo(aRead);
        return cmp != 0 ? cmp : compareTitle(a, b);
      }
      if (aRead != null) return -1;
      if (bRead != null) return 1;
      final cmp = b.addedAt.compareTo(a.addedAt);
      return cmp != 0 ? cmp : compareTitle(a, b);
    }(),
  });
  return sorted;
}

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.libraryTitle),
          actions: [
            IconButton(
              tooltip: l10n.downloadsTitle,
              icon: const Icon(Icons.download_for_offline_outlined),
              onPressed: () => context.push('/downloads'),
            ),
            IconButton(
              tooltip: l10n.historyTitle,
              icon: const Icon(Icons.history_rounded),
              onPressed: () => context.push('/history'),
            ),
          ],
          bottom: TabBar(
            indicatorColor: AppColors.accent,
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.textSecondary,
            dividerColor: AppColors.border,
            tabs: [
              Tab(text: l10n.libraryTabAll),
              Tab(text: l10n.libraryTabFavorites),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AllLibraryTab(l10n: l10n),
            const FavoritesView(),
          ],
        ),
      ),
    );
  }
}

class _AllLibraryTab extends ConsumerStatefulWidget {
  const _AllLibraryTab({required this.l10n});

  final AppLocalizations l10n;

  @override
  ConsumerState<_AllLibraryTab> createState() => _AllLibraryTabState();
}

class _AllLibraryTabState extends ConsumerState<_AllLibraryTab> {
  String? _selectedStatus; // null = all
  LibrarySort _sort = LibrarySort.recentlyAdded;
  String _search = '';

  String _statusLabel(String value) {
    return switch (value) {
      'reading' => widget.l10n.libraryStatusReading,
      'plan_to_read' => widget.l10n.libraryStatusPlanToRead,
      'completed' => widget.l10n.libraryStatusCompleted,
      'on_hold' => widget.l10n.libraryStatusOnHold,
      'dropped' => widget.l10n.libraryStatusDropped,
      _ => value,
    };
  }

  Future<void> _showEntryActions(LibraryEntry entry, String title) async {
    final db = ref.read(appDatabaseProvider);
    final statuses = [
      LibraryStatus.reading,
      LibraryStatus.planToRead,
      LibraryStatus.completed,
      LibraryStatus.onHold,
      LibraryStatus.dropped,
    ];

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
              ),
              const Divider(),
              for (final s in statuses)
                ListTile(
                  leading: Icon(
                    entry.status == s.value
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: entry.status == s.value
                        ? AppColors.accent
                        : AppColors.textSecondary,
                  ),
                  title: Text(_statusLabel(s.value)),
                  onTap: () async {
                    await db.upsertLibraryEntry(
                      LibraryEntriesCompanion(
                        mangaId: Value(entry.mangaId),
                        status: Value(s.value),
                        isFavorite: Value(entry.isFavorite),
                        addedAt: Value(entry.addedAt),
                        lastReadAt: Value(entry.lastReadAt),
                        lastChapterId: Value(entry.lastChapterId),
                        unreadCount: Value(entry.unreadCount),
                      ),
                    );
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                  },
                ),
              const Divider(),
              ListTile(
                leading: Icon(
                  entry.isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: entry.isFavorite
                      ? AppColors.accent
                      : AppColors.textSecondary,
                ),
                title: Text(
                  entry.isFavorite
                      ? 'Quitar de favoritos'
                      : 'Agregar a favoritos',
                ),
                onTap: () async {
                  await db.toggleFavorite(entry.mangaId);
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                ),
                title: const Text(
                  'Quitar de la colección',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () async {
                  await db.deleteLibraryEntry(entry.mangaId);
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(libraryEntriesProvider);
    final titles =
        ref.watch(mangaTitleMapProvider).value ?? const <String, String>{};
    final isGrid =
        (ref.watch(appSettingsProvider).value ?? const AppSettingsState())
            .isLibraryGrid;

    final filters = <(String?, String)>[
      (null, widget.l10n.libraryTabAll),
      ('reading', widget.l10n.libraryStatusReading),
      ('plan_to_read', widget.l10n.libraryStatusPlanToRead),
      ('completed', widget.l10n.libraryStatusCompleted),
      ('on_hold', widget.l10n.libraryStatusOnHold),
      ('dropped', widget.l10n.libraryStatusDropped),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    isDense: true,
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    hintText: 'Filtrar en colección...',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _LibraryViewModeToggle(
                isGrid: isGrid,
                onChanged: (mode) => ref
                    .read(appSettingsProvider.notifier)
                    .setLibraryViewMode(mode),
              ),
              const SizedBox(width: AppSpacing.xs),
              PopupMenuButton<LibrarySort>(
                tooltip: 'Ordenar',
                initialValue: _sort,
                color: AppColors.surface,
                icon: const Icon(
                  Icons.sort_rounded,
                  color: AppColors.textSecondary,
                ),
                onSelected: (value) => setState(() => _sort = value),
                itemBuilder: (_) => [
                  CheckedPopupMenuItem(
                    value: LibrarySort.recentlyAdded,
                    checked: _sort == LibrarySort.recentlyAdded,
                    child: const Text('Recién agregado'),
                  ),
                  CheckedPopupMenuItem(
                    value: LibrarySort.title,
                    checked: _sort == LibrarySort.title,
                    child: const Text('Título (A–Z)'),
                  ),
                  CheckedPopupMenuItem(
                    value: LibrarySort.progress,
                    checked: _sort == LibrarySort.progress,
                    child: const Text('Progreso de lectura'),
                  ),
                  CheckedPopupMenuItem(
                    value: LibrarySort.recentlyRead,
                    checked: _sort == LibrarySort.recentlyRead,
                    child: const Text('Leído recientemente'),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            itemCount: filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final (value, label) = filters[index];
              final selected = _selectedStatus == value;
              return FilterChip(
                label: Text(label),
                selected: selected,
                onSelected: (_) => setState(() => _selectedStatus = value),
              );
            },
          ),
        ),
        Expanded(
          child: entriesAsync.when(
            data: (items) {
              final filtered = items.where((e) {
                if (_selectedStatus != null && e.status != _selectedStatus) {
                  return false;
                }
                if (_search.isNotEmpty) {
                  final title = (titles[e.mangaId] ?? e.mangaId).toLowerCase();
                  return title.contains(_search);
                }
                return true;
              }).toList();

              final progressByManga = <String, double>{};
              if (_sort == LibrarySort.progress) {
                final settings =
                    ref.watch(appSettingsProvider).value ??
                    const AppSettingsState();
                final completedMap =
                    ref.watch(completedChaptersByMangaProvider).value ??
                    const <String, Set<String>>{};
                final languagesKey = settings.chapterLanguages.join(',');
                final ratingsKey = settings.contentRatings.join(',');
                for (final entry in filtered) {
                  final chapters = ref
                      .watch(
                        mangaAllChaptersProvider((
                          mangaId: entry.mangaId,
                          languagesKey: languagesKey,
                          ratingsKey: ratingsKey,
                          includeUnavailable: true,
                        )),
                      )
                      .value;
                  if (chapters == null) continue;
                  final progress = calculateMangaReadingProgress(
                    completedMap[entry.mangaId] ?? const <String>{},
                    chapters,
                  );
                  if (progress != null) {
                    progressByManga[entry.mangaId] = progress.ratio;
                  }
                }
              }

              final sorted = sortLibraryEntries(
                filtered,
                sort: _sort,
                titles: titles,
                progressByManga: progressByManga,
              );

              if (sorted.isEmpty) {
                return VinetaEmptyState(
                  icon: Icons.collections_bookmark_outlined,
                  title: widget.l10n.libraryEmptyTitle,
                  subtitle: widget.l10n.libraryEmptySubtitle,
                );
              }

              if (isGrid) {
                return GridView.builder(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: AppSpacing.md,
                        crossAxisSpacing: AppSpacing.md,
                        childAspectRatio: 0.56,
                      ),
                  itemCount: sorted.length,
                  itemBuilder: (context, index) {
                    final entry = sorted[index];
                    final title = titles[entry.mangaId] ?? entry.mangaId;
                    return _LibraryGridItem(
                      entry: entry,
                      fallbackTitle: title,
                      onTap: () => context.push('/manga/${entry.mangaId}'),
                      onLongPress: () => _showEntryActions(entry, title),
                    );
                  },
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: sorted.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final entry = sorted[index];
                  final title = titles[entry.mangaId] ?? entry.mangaId;
                  return VinetaSurfaceCard(
                    padding: EdgeInsets.zero,
                    onTap: () => context.push('/manga/${entry.mangaId}'),
                    child: ListTile(
                      leading: Icon(
                        entry.isFavorite
                            ? Icons.favorite_rounded
                            : Icons.book_outlined,
                        color: entry.isFavorite
                            ? AppColors.accent
                            : AppColors.textSecondary,
                      ),
                      title: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: _LibraryEntryProgressSubtitle(
                        mangaId: entry.mangaId,
                        statusLabel: _statusLabel(entry.status),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (entry.unreadCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              margin: const EdgeInsets.only(right: 4),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${entry.unreadCount}',
                                style: const TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          if (entry.lastChapterId != null)
                            IconButton(
                              tooltip: widget.l10n.mangaDetailsResume,
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                color: AppColors.accent,
                              ),
                              onPressed: () => context.push(
                                '/reader/${entry.lastChapterId}?mangaId=${entry.mangaId}',
                              ),
                            ),
                          IconButton(
                            icon: const Icon(Icons.more_vert_rounded),
                            onPressed: () => _showEntryActions(entry, title),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => VinetaEmptyState(
              icon: Icons.error_outline_rounded,
              title: widget.l10n.errorGeneric,
              subtitle: '$err',
            ),
          ),
        ),
      ],
    );
  }
}

class _LibraryEntryProgressSubtitle extends ConsumerWidget {
  const _LibraryEntryProgressSubtitle({
    required this.mangaId,
    required this.statusLabel,
  });

  final String mangaId;
  final String statusLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettingsState();
    final completedIds =
        ref.watch(completedChaptersByMangaProvider).value?[mangaId] ??
        const <String>{};
    final downloadedCount =
        ref.watch(downloadedChapterCountsByMangaProvider)[mangaId] ?? 0;
    final chapters = ref
        .watch(
          mangaAllChaptersProvider((
            mangaId: mangaId,
            languagesKey: settings.chapterLanguages.join(','),
            ratingsKey: settings.contentRatings.join(','),
            includeUnavailable: true,
          )),
        )
        .value;
    final progress = chapters == null
        ? null
        : calculateMangaReadingProgress(completedIds, chapters);

    final offlineBadge = downloadedCount > 0
        ? Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.offline_pin_rounded,
                  size: 14,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    downloadedCount == 1
                        ? '1 cap. descargado'
                        : '$downloadedCount cap. descargados',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          )
        : null;

    if (progress == null && offlineBadge == null) {
      return Text(statusLabel);
    }

    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (progress == null)
            Text(statusLabel, maxLines: 1, overflow: TextOverflow.ellipsis)
          else ...[
            Text(
              '$statusLabel · ${progress.read}/${progress.total} (${progress.percent}%)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: progress.ratio,
                minHeight: 3,
                backgroundColor: AppColors.border,
                color: AppColors.accent,
              ),
            ),
          ],
          ?offlineBadge,
        ],
      ),
    );
  }
}

class _LibraryViewModeToggle extends StatelessWidget {
  const _LibraryViewModeToggle({required this.isGrid, required this.onChanged});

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
          _LibraryModeIconButton(
            tooltip: 'Cuadrícula',
            icon: Icons.grid_view_rounded,
            selected: isGrid,
            onTap: () => onChanged('grid'),
          ),
          _LibraryModeIconButton(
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

class _LibraryModeIconButton extends StatelessWidget {
  const _LibraryModeIconButton({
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

class _LibraryGridItem extends ConsumerWidget {
  const _LibraryGridItem({
    required this.entry,
    required this.fallbackTitle,
    required this.onTap,
    required this.onLongPress,
  });

  final LibraryEntry entry;
  final String fallbackTitle;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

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
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettingsState();
    final completedIds =
        ref.watch(completedChaptersByMangaProvider).value?[entry.mangaId] ??
        const <String>{};
    final downloadedCount =
        ref.watch(downloadedChapterCountsByMangaProvider)[entry.mangaId] ?? 0;
    final chapters = ref
        .watch(
          mangaAllChaptersProvider((
            mangaId: entry.mangaId,
            languagesKey: settings.chapterLanguages.join(','),
            ratingsKey: settings.contentRatings.join(','),
            includeUnavailable: true,
          )),
        )
        .value;
    final progress = chapters == null
        ? null
        : calculateMangaReadingProgress(completedIds, chapters);

    return GestureDetector(
      onLongPress: onLongPress,
      child: Stack(
        children: [
          VinetaMangaCard(manga: manga, onTap: onTap),
          if (progress != null || downloadedCount > 0)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: IgnorePointer(
                child: AspectRatio(
                  aspectRatio: 0.7,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    child: Stack(
                      children: [
                        if (progress != null)
                          Positioned(
                            top: AppSpacing.xs,
                            left: AppSpacing.xs,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.background.withValues(
                                  alpha: 0.84,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${progress.percent}%',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        if (downloadedCount > 0)
                          Positioned(
                            top: AppSpacing.xs,
                            right: AppSpacing.xs,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.background.withValues(
                                  alpha: 0.84,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.offline_pin_rounded,
                                    size: 12,
                                    color: AppColors.accent,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '$downloadedCount',
                                    style: const TextStyle(
                                      color: AppColors.accent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (progress != null)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: LinearProgressIndicator(
                              value: progress.ratio,
                              minHeight: 3,
                              backgroundColor: AppColors.background.withValues(
                                alpha: 0.72,
                              ),
                              color: AppColors.accent,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
