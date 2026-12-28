import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../data/providers/manga_provider.dart';
import '../settings/settings_providers.dart';

typedef ReaderPageImageArgs = ({
  String url,
  String? offlineLocalPath,
  bool forceNetwork,
});

/// Fetches a single manga page through the Dio-backed LRU cache & offline fallback.
final readerPageBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, ReaderPageImageArgs>((ref, args) async {
      final cache = ref.watch(imageCacheServiceProvider);
      final bytes = await cache.getImageBytes(
        args.url,
        offlineLocalPath: args.offlineLocalPath,
        forceNetwork: args.forceNetwork,
      );
      return Uint8List.fromList(bytes);
    });

/// Resolves offline cached page map (pageIndex → localPath) for a chapter.
final offlineChapterPagesProvider = FutureProvider.autoDispose
    .family<Map<int, String>, String>((ref, chapterId) async {
      final rows = await ref.watch(appDatabaseProvider).getCachedPages(chapterId);
      return {for (final r in rows) r.pageIndex: r.localPath};
    });

/// Loads chapter pages (supports explicit `forceRefresh` for expired/failed At-Home nodes).
final readerChapterPagesProvider = FutureProvider.autoDispose
    .family<ChapterPages, ({String chapterId, bool forceRefresh})>((
      ref,
      args,
    ) {
      return ref
          .watch(mangaProvider)
          .getChapterPages(args.chapterId, forceRefresh: args.forceRefresh);
    });

/// Sibling previous / next chapter references resolved from cached or remote feed.
typedef ChapterSiblings = ({ChapterSummary? previous, ChapterSummary? next});

final chapterSiblingsProvider = FutureProvider.autoDispose
    .family<ChapterSiblings, ({String mangaId, String chapterId})>((
      ref,
      args,
    ) async {
      if (args.mangaId.isEmpty) return (previous: null, next: null);
      final settings = await ref.watch(appSettingsProvider.future);
      try {
        final feed = await ref
            .watch(mangaProvider)
            .getMangaFeed(
              args.mangaId,
              limit: 500,
              languages: settings.chapterLanguages,
              descending: false,
            );
        final list = feed.items;
        final idx = list.indexWhere((c) => c.id == args.chapterId);
        if (idx == -1) return (previous: null, next: null);
        return (
          previous: idx > 0 ? list[idx - 1] : null,
          next: idx + 1 < list.length ? list[idx + 1] : null,
        );
      } on Object {
        return (previous: null, next: null);
      }
    });

/// Persists reading progress, history entry, and library `lastReadAt` atomically.
Future<void> persistReadingState(
  AppDatabase db, {
  required String chapterId,
  required String mangaId,
  required int pageIndex,
  required int totalPages,
  double scrollOffset = 0,
  bool recordHistory = true,
}) async {
  final now = DateTime.now().toUtc();
  final safePage = totalPages > 0 ? pageIndex.clamp(0, totalPages - 1) : 0;
  final completed = totalPages > 0 && safePage >= totalPages - 1;

  await db.saveReadingProgress(
    ReadingProgressCompanion.insert(
      chapterId: chapterId,
      mangaId: mangaId,
      pageIndex: Value(safePage),
      totalPages: Value(totalPages),
      scrollOffset: Value(scrollOffset),
      isCompleted: Value(completed),
      updatedAt: now,
    ),
  );

  if (recordHistory) {
    await db.recordHistory(
      ReadingHistoryCompanion.insert(
        mangaId: mangaId,
        chapterId: chapterId,
        pageIndex: Value(safePage),
        totalPages: Value(totalPages),
        readAt: now,
      ),
    );
  }

  if (mangaId.isNotEmpty) {
    final existing = await (db.select(
      db.libraryEntries,
    )..where((t) => t.mangaId.equals(mangaId))).getSingleOrNull();
    if (existing != null) {
      await (db.update(
        db.libraryEntries,
      )..where((t) => t.mangaId.equals(mangaId))).write(
        LibraryEntriesCompanion(
          lastReadAt: Value(now),
          lastChapterId: Value(chapterId),
        ),
      );
    }
  }
}
