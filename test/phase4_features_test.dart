import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:vineta/core/constants/app_constants.dart';
import 'package:vineta/core/database/app_database.dart';
import 'package:vineta/core/network/mangadex_http_client.dart';
import 'package:vineta/core/network/rate_limiter.dart';
import 'package:vineta/core/storage/image_cache_service.dart';
import 'package:vineta/features/reader/reader_providers.dart';
import 'package:vineta/features/settings/settings_providers.dart';

class _BytesAdapter implements HttpClientAdapter {
  _BytesAdapter(this.payload);

  final List<int> payload;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromBytes(
      payload,
      200,
      headers: {
        'X-Cache': ['HIT'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('ImageCacheService', () {
    late Directory tempDir;
    late _BytesAdapter mediaAdapter;
    late MangaDexHttpClient client;
    late ImageCacheService cache;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('vineta_cache_test_');
      mediaAdapter = _BytesAdapter([1, 2, 3, 4, 5, 6, 7, 8]);
      final mediaDio = Dio()..httpClientAdapter = mediaAdapter;
      final reportDio = Dio()
        ..httpClientAdapter = _BytesAdapter(utf8.encode('{}'));
      client = MangaDexHttpClient(
        mediaDio: mediaDio,
        reportDio: reportDio,
        globalLimiter: SlidingWindowRateLimiter(
          maxRequests: 100,
          window: const Duration(seconds: 1),
        ),
        atHomeLimiter: SlidingWindowRateLimiter(
          maxRequests: 100,
          window: const Duration(minutes: 1),
        ),
      );
      cache = ImageCacheService(
        client,
        cacheDirectoryProvider: () async => tempDir,
        maxCacheBytes: 12,
      );
    });

    tearDown(() async {
      client.dispose();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('downloads, caches with .nomedia, serves offline, evicts LRU, clears', () async {
      const url1 = 'https://node.mangadex.network/data/h/1.png';
      const url2 = 'https://node.mangadex.network/data/h/2.png';

      final first = await cache.getImageBytes(url1);
      expect(first, hasLength(8));
      expect(mediaAdapter.calls, 1);

      final nomedia = File(p.join(tempDir.path, 'img_cache', '.nomedia'));
      expect(await nomedia.exists(), isTrue);

      // Second read hits disk cache (no extra HTTP request)
      final second = await cache.getImageBytes(url1);
      expect(second, first);
      expect(mediaAdapter.calls, 1);

      // Offline local file short-circuits network
      final offlineFile = File(p.join(tempDir.path, 'offline_page.jpg'));
      await offlineFile.writeAsBytes([9, 9, 9]);
      final offlineBytes = await cache.getImageBytes(
        'https://unused.example/p.jpg',
        offlineLocalPath: offlineFile.path,
      );
      expect(offlineBytes, [9, 9, 9]);
      expect(mediaAdapter.calls, 1);

      // Second remote image triggers LRU eviction (8 + 8 > 12 bytes)
      await cache.getImageBytes(url2);
      await cache.evictIfNeeded();
      expect(await cache.getCacheSizeBytes(), lessThanOrEqualTo(12));

      await cache.clearCache();
      expect(await cache.getCacheSizeBytes(), 0);
      expect(await nomedia.exists(), isTrue);
    });

    test('formats storage bytes cleanly', () {
      expect(formatStorageBytes(512), '512 B');
      expect(formatStorageBytes(2048), '2 KB');
      expect(formatStorageBytes(5 * 1024 * 1024), '5.0 MB');
      expect(formatStorageBytes(2 * 1024 * 1024 * 1024), '2.00 GB');
    });
  });

  group('Settings & Reading Progress', () {
    test('AppSettingsState.fromMap handles valid values and malformed JSON', () {
      final state = AppSettingsState.fromMap({
        SettingsKeys.defaultReaderMode: '"paginated"',
        SettingsKeys.defaultDirection: '"ltr"',
        SettingsKeys.imageQuality: '"data-saver"',
        SettingsKeys.tempCacheLimitMb: '1024',
        SettingsKeys.chapterLanguages: '["es-la","es"]',
        SettingsKeys.keepScreenAwake: 'not-json',
      });
      expect(state.isVertical, isFalse);
      expect(state.isRtl, isFalse);
      expect(state.isDataSaver, isTrue);
      expect(state.tempCacheLimitMb, 1024);
      expect(state.chapterLanguages, ['es-la', 'es']);
      expect(state.keepScreenAwake, isTrue);
    });

    test('persistReadingState updates progress, completion, history, and library', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await db.upsertLibraryEntry(
        LibraryEntriesCompanion.insert(
          mangaId: 'm-1',
          addedAt: DateTime.utc(2026, 12, 27),
        ),
      );

      await persistReadingState(
        db,
        chapterId: 'ch-10',
        mangaId: 'm-1',
        pageIndex: 19,
        totalPages: 20,
        scrollOffset: 3200,
      );

      final progress = await db.watchChapterProgress('ch-10').first;
      expect(progress, isNotNull);
      expect(progress!.pageIndex, 19);
      expect(progress.isCompleted, isTrue);
      expect(progress.scrollOffset, closeTo(3200, 0.01));

      final history = await db.watchHistory().first;
      expect(history, hasLength(1));
      expect(history.first.chapterId, 'ch-10');

      final lib = await db.watchLibrary().first;
      expect(lib.single.lastChapterId, 'ch-10');
      expect(lib.single.lastReadAt, isNotNull);
    });
  });
}
