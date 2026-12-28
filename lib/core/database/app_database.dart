import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// Supported library reading statuses.
enum LibraryStatus {
  reading('reading'),
  planToRead('plan_to_read'),
  completed('completed'),
  onHold('on_hold'),
  dropped('dropped');

  const LibraryStatus(this.value);
  final String value;

  static LibraryStatus fromValue(String raw) => LibraryStatus.values.firstWhere(
    (s) => s.value == raw,
    orElse: () => LibraryStatus.reading,
  );
}

@DriftDatabase(
  tables: [
    MangaCache,
    ChaptersCache,
    LibraryEntries,
    ReadingProgress,
    ReadingHistory,
    MangaReaderPrefs,
    CachedChapters,
    CachedPages,
    SearchHistory,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_chapters_manga_id ON chapters_cache (manga_id)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_progress_manga_id ON reading_progress (manga_id)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_history_read_at ON reading_history (read_at DESC)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_cached_chapters_manga_id ON cached_chapters (manga_id)',
      );
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  // ---- Library & Favorites ----

  Stream<List<LibraryEntry>> watchLibrary({
    String? status,
    bool favoritesOnly = false,
  }) {
    final query = select(libraryEntries);
    if (status != null) {
      query.where((t) => t.status.equals(status));
    }
    if (favoritesOnly) {
      query.where((t) => t.isFavorite.equals(true));
    }
    query.orderBy([
      (t) => OrderingTerm.desc(t.lastReadAt),
      (t) => OrderingTerm.desc(t.addedAt),
    ]);
    return query.watch();
  }

  Future<void> upsertLibraryEntry(LibraryEntriesCompanion entry) =>
      into(libraryEntries).insertOnConflictUpdate(entry);

  Future<void> toggleFavorite(String mangaId) async {
    final existing = await (select(
      libraryEntries,
    )..where((t) => t.mangaId.equals(mangaId))).getSingleOrNull();
    if (existing == null) {
      await into(libraryEntries).insert(
        LibraryEntriesCompanion.insert(
          mangaId: mangaId,
          isFavorite: const Value(true),
          addedAt: DateTime.now().toUtc(),
        ),
      );
    } else {
      await (update(libraryEntries)..where((t) => t.mangaId.equals(mangaId)))
          .write(LibraryEntriesCompanion(isFavorite: Value(!existing.isFavorite)));
    }
  }

  Future<int> deleteLibraryEntry(String mangaId) =>
      (delete(libraryEntries)..where((t) => t.mangaId.equals(mangaId))).go();

  // ---- Reading Progress & History ----

  Stream<ReadingProgressData?> watchChapterProgress(String chapterId) =>
      (select(readingProgress)..where((t) => t.chapterId.equals(chapterId)))
          .watchSingleOrNull();

  Stream<List<ReadingProgressData>> watchMangaProgress(String mangaId) =>
      (select(readingProgress)..where((t) => t.mangaId.equals(mangaId))).watch();

  Stream<List<ReadingProgressData>> watchAllProgress() =>
      (select(readingProgress)
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .watch();

  Future<void> saveReadingProgress(ReadingProgressCompanion entry) =>
      into(readingProgress).insertOnConflictUpdate(entry);

  Future<void> recordHistory(ReadingHistoryCompanion entry) =>
      into(readingHistory).insert(entry);

  Stream<List<ReadingHistoryData>> watchHistory({int limit = 100}) =>
      (select(readingHistory)
            ..orderBy([(t) => OrderingTerm.desc(t.readAt)])
            ..limit(limit))
          .watch();

  Future<int> deleteHistoryEntry(int id) =>
      (delete(readingHistory)..where((t) => t.id.equals(id))).go();

  Future<int> clearHistory() => delete(readingHistory).go();

  // ---- Per-manga Reader Preferences ----

  Future<MangaReaderPref?> getReaderPrefs(String mangaId) =>
      (select(mangaReaderPrefs)..where((t) => t.mangaId.equals(mangaId)))
          .getSingleOrNull();

  Future<void> saveReaderPrefs(MangaReaderPrefsCompanion entry) =>
      into(mangaReaderPrefs).insertOnConflictUpdate(entry);

  // ---- Offline Cache ----

  Stream<List<CachedChapter>> watchCachedChapters() =>
      (select(cachedChapters)
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch();

  Future<void> upsertCachedChapter(CachedChaptersCompanion entry) =>
      into(cachedChapters).insertOnConflictUpdate(entry);

  Future<void> upsertCachedPage(CachedPagesCompanion entry) =>
      into(cachedPages).insertOnConflictUpdate(entry);

  Future<List<CachedPage>> getCachedPages(String chapterId) =>
      (select(cachedPages)
            ..where((t) => t.chapterId.equals(chapterId))
            ..orderBy([(t) => OrderingTerm.asc(t.pageIndex)]))
          .get();

  Future<void> deleteCachedChapter(String chapterId) async {
    await transaction(() async {
      await (delete(cachedPages)..where((t) => t.chapterId.equals(chapterId)))
          .go();
      await (delete(
        cachedChapters,
      )..where((t) => t.chapterId.equals(chapterId))).go();
    });
  }

  // ---- Search History ----

  Stream<List<SearchHistoryData>> watchSearchHistory({int limit = 15}) =>
      (select(searchHistory)
            ..orderBy([(t) => OrderingTerm.desc(t.searchedAt)])
            ..limit(limit))
          .watch();

  Future<void> recordSearchQuery(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    await into(searchHistory).insertOnConflictUpdate(
      SearchHistoryCompanion.insert(
        query: trimmed,
        searchedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<int> clearSearchHistory() => delete(searchHistory).go();

  // ---- Settings ----

  Future<String?> getSetting(String key) async {
    final row = await (select(
      appSettings,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.valueJson;
  }

  Stream<List<AppSetting>> watchAllSettings() => select(appSettings).watch();

  Future<void> setSetting(String key, String valueJson) =>
      into(appSettings).insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, valueJson: valueJson),
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    final file = File(p.join(dir.path, 'vineta.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
