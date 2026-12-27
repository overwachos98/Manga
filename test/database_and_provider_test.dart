import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vineta/core/database/app_database.dart';
import 'package:vineta/core/network/rate_limiter.dart';
import 'package:vineta/data/providers/manga_provider.dart';

void main() {
  group('AppDatabase (Drift schema v1)', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('library entries, favorites, progress, history, cache, and settings', () async {
      final now = DateTime.utc(2026, 12, 27, 12);

      // Library & favorites toggle
      await db.toggleFavorite('manga-1');
      var favs = await db.watchLibrary(favoritesOnly: true).first;
      expect(favs.length, 1);
      expect(favs.first.mangaId, 'manga-1');
      expect(favs.first.isFavorite, isTrue);

      await db.toggleFavorite('manga-1');
      favs = await db.watchLibrary(favoritesOnly: true).first;
      expect(favs, isEmpty);

      // Reading progress & history
      await db.saveReadingProgress(
        ReadingProgressCompanion.insert(
          chapterId: 'ch-1',
          mangaId: 'manga-1',
          pageIndex: const Value(7),
          totalPages: const Value(24),
          scrollOffset: const Value(1450.5),
          updatedAt: now,
        ),
      );
      final progress = await db.watchChapterProgress('ch-1').first;
      expect(progress, isNotNull);
      expect(progress!.pageIndex, 7);
      expect(progress.totalPages, 24);
      expect(progress.scrollOffset, closeTo(1450.5, 0.01));

      await db.recordHistory(
        ReadingHistoryCompanion.insert(
          mangaId: 'manga-1',
          chapterId: 'ch-1',
          pageIndex: const Value(7),
          totalPages: const Value(24),
          readAt: now,
        ),
      );
      final history = await db.watchHistory().first;
      expect(history.length, 1);
      expect(history.first.chapterId, 'ch-1');

      // Per-manga reader prefs
      await db.saveReaderPrefs(
        MangaReaderPrefsCompanion.insert(
          mangaId: 'manga-1',
          readerMode: const Value('paginated'),
          direction: const Value('ltr'),
          quality: const Value('data-saver'),
        ),
      );
      final prefs = await db.getReaderPrefs('manga-1');
      expect(prefs?.readerMode, 'paginated');
      expect(prefs?.direction, 'ltr');
      expect(prefs?.quality, 'data-saver');

      // Offline cache tables
      await db.upsertCachedChapter(
        CachedChaptersCompanion.insert(
          chapterId: 'ch-1',
          mangaId: 'manga-1',
          status: const Value('completed'),
          downloadedPages: const Value(1),
          totalPages: const Value(1),
          bytesSize: const Value(2048),
          createdAt: now,
        ),
      );
      await db.upsertCachedPage(
        CachedPagesCompanion.insert(
          chapterId: 'ch-1',
          pageIndex: 0,
          fileName: '01.jpg',
          localPath: '/app/offline/ch-1/01.jpg',
          bytesSize: const Value(2048),
        ),
      );
      final pages = await db.getCachedPages('ch-1');
      expect(pages.length, 1);
      await db.deleteCachedChapter('ch-1');
      expect(await db.getCachedPages('ch-1'), isEmpty);
      expect(await db.watchCachedChapters().first, isEmpty);

      // Search history & settings
      await db.recordSearchQuery('Vagabond');
      final searches = await db.watchSearchHistory().first;
      expect(searches.map((e) => e.query), contains('Vagabond'));

      await db.setSetting('reader.default_mode', '"vertical"');
      expect(await db.getSetting('reader.default_mode'), '"vertical"');
    });
  });

  group('MangaDex domain helpers', () {
    test('builds cover URLs and opaque At-Home page URLs correctly', () {
      const manga = MangaSummary(
        id: 'abc-123',
        source: 'mangadex',
        title: 'Test',
        coverFileName: 'cover.png',
      );
      expect(
        manga.coverUrl(size: 256),
        'https://uploads.mangadex.org/covers/abc-123/cover.png.256.jpg',
      );
      expect(
        manga.coverUrl(size: 512),
        'https://uploads.mangadex.org/covers/abc-123/cover.png.512.jpg',
      );

      final chapter = ChapterPages(
        chapterId: 'ch-1',
        baseUrl: 'https://node.example:443/token/',
        hash: 'deadbeef',
        dataFiles: const ['1.png', '2.png'],
        dataSaverFiles: const ['1.jpg'],
        fetchedAt: DateTime.utc(2026, 12, 27),
      );
      expect(chapter.urlsFor(dataSaver: false), [
        'https://node.example:443/token/data/deadbeef/1.png',
        'https://node.example:443/token/data/deadbeef/2.png',
      ]);
      expect(chapter.urlsFor(dataSaver: true), [
        'https://node.example:443/token/data-saver/deadbeef/1.jpg',
      ]);
    });

    test('SlidingWindowRateLimiter allows configured burst', () async {
      final limiter = SlidingWindowRateLimiter(
        maxRequests: 3,
        window: const Duration(milliseconds: 500),
      );
      await limiter.acquire();
      await limiter.acquire();
      await limiter.acquire();
    });
  });
}
