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

enum _LibrarySort { recent, title, unread }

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
  _LibrarySort _sort = _LibrarySort.recent;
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
              PopupMenuButton<_LibrarySort>(
                tooltip: 'Ordenar',
                color: AppColors.surface,
                icon: const Icon(
                  Icons.sort_rounded,
                  color: AppColors.textSecondary,
                ),
                onSelected: (value) => setState(() => _sort = value),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: _LibrarySort.recent,
                    child: Text('Reciente'),
                  ),
                  PopupMenuItem(
                    value: _LibrarySort.title,
                    child: Text('Título'),
                  ),
                  PopupMenuItem(
                    value: _LibrarySort.unread,
                    child: Text('No leídos'),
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

              filtered.sort((a, b) => switch (_sort) {
                _LibrarySort.recent =>
                  (b.lastReadAt ?? b.addedAt).compareTo(a.lastReadAt ?? a.addedAt),
                _LibrarySort.title =>
                  (titles[a.mangaId] ?? a.mangaId).compareTo(titles[b.mangaId] ?? b.mangaId),
                _LibrarySort.unread => b.unreadCount.compareTo(a.unreadCount),
              });

              if (filtered.isEmpty) {
                return VinetaEmptyState(
                  icon: Icons.collections_bookmark_outlined,
                  title: widget.l10n.libraryEmptyTitle,
                  subtitle: widget.l10n.libraryEmptySubtitle,
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final entry = filtered[index];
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
