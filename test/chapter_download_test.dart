import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:vineta/core/database/app_database.dart';
import 'package:vineta/core/providers/core_providers.dart';
import 'package:vineta/data/providers/manga_provider.dart';
import 'package:vineta/features/downloads/chapter_download_service.dart';
import 'package:vineta/features/reader/reader_providers.dart';

class _FakeProvider implements MangaProvider {
  _FakeProvider(this.pages);

  final ChapterPages pages;

  @override
  String get id => 'mangadex';

  @override
  Future<ChapterPages> getChapterPages(
    String chapterId, {
    bool forceRefresh = false,
  }) async => pages;

  @override
  Future<PagedResult<ChapterSummary>> getMangaFeed(
    String mangaId, {
    int limit = 100,
    int offset = 0,
    List<String> languages = const [],
    List<String> contentRatings = const [],
    bool includeUnavailable = false,
    bool descending = true,
  }) => throw UnimplementedError();

  @override
  Future<MangaSummary> getMangaDetails(String mangaId) =>
      throw UnimplementedError();

  @override
  Future<MangaStatistics> getMangaStatistics(String mangaId) =>
      throw UnimplementedError();

  @override
  Future<PagedResult<MangaSummary>> getNewManga({
    int limit = 24,
    int offset = 0,
    List<String> languages = const [],
    List<String> contentRatings = const [],
  }) => throw UnimplementedError();

  @override
  Future<PagedResult<MangaSummary>> getPopularManga({
    int limit = 24,
    int offset = 0,
    List<String> languages = const [],
    List<String> contentRatings = const [],
  }) => throw UnimplementedError();

  @override
  Future<PagedResult<RecentChapterUpdate>> getRecentChapters({
    int limit = 24,
    int offset = 0,
    List<String> languages = const [],
    List<String> contentRatings = const [],
  }) => throw UnimplementedError();

  @override
  Future<List<MangaTag>> getTags() => throw UnimplementedError();

  @override
  Future<PagedResult<MangaSummary>> getRecentlyUpdatedManga({
    int limit = 24,
    int offset = 0,
    List<String> languages = const [],
    List<String> contentRatings = const [],
  }) => throw UnimplementedError();

  @override
  Future<PagedResult<MangaSummary>> queryManga(MangaQuery query) =>
      throw UnimplementedError();

  @override
  Future<PagedResult<MangaSummary>> searchManga({
    String? query,
    int limit = 24,
    int offset = 0,
    List<String> languages = const [],
    List<String> contentRatings = const [],
  }) => throw UnimplementedError();
}

class _FakeMediaAdapter implements HttpClientAdapter {
  _FakeMediaAdapter({this.onRequest});

  final Future<ResponseBody> Function(RequestOptions options)? onRequest;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    final handler = onRequest;
    if (handler != null) {
      return handler(options);
    }
    return ResponseBody.fromBytes([1, 2, 3, 4], 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late _FakeMediaAdapter adapter;
  late Dio dio;
  late _FakeProvider provider;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('yomika_dl_test_');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    adapter = _FakeMediaAdapter();
    dio = Dio()..httpClientAdapter = adapter;
    provider = _FakeProvider(
      ChapterPages(
        chapterId: 'ch-1',
        baseUrl: 'https://cdn.example',
        hash: 'abc',
        dataFiles: const ['1.png', '2.png', '3.jpg'],
        dataSaverFiles: const ['1.jpg', '2.jpg', '3.jpg'],
        fetchedAt: DateTime.utc(2026, 12, 28),
      ),
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  ChapterDownloadService buildService({bool wifi = true}) {
    return ChapterDownloadService(
      db: db,
      providerForChapter: (_) => provider,
      mediaDio: dio,
      supportDirectoryProvider: () async => tempDir,
      isWifiConnected: () async => wifi,
    );
  }

  test('downloads complete chapter persistently and deletes cleanly', () async {
    final service = buildService(wifi: true);
    final statuses = <String>[];
    final sub = db.watchCachedChapters().listen((rows) {
      if (rows.isNotEmpty) {
        statuses.add('${rows.first.status}:${rows.first.downloadedPages}/${rows.first.totalPages}');
      }
    });

    await service.downloadChapter(
      chapterId: 'ch-1',
      mangaId: 'm-1',
      quality: 'data',
      wifiOnly: true,
    );
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    final chapters = await db.watchCachedChapters().first;
    expect(chapters, hasLength(1));
    expect(chapters.single.status, 'completed');
    expect(chapters.single.downloadedPages, 3);
    expect(chapters.single.totalPages, 3);
    expect(chapters.single.bytesSize, 12);
    expect(chapters.single.completedAt, isNotNull);
    expect(statuses, contains('downloading:1/3'));
    expect(statuses, contains('completed:3/3'));

    final nomedia = File(p.join(tempDir.path, 'offline_chapters', '.nomedia'));
    expect(await nomedia.exists(), isTrue);

    final pages = await db.getCachedPages('ch-1');
    expect(pages, hasLength(3));
    for (final page in pages) {
      expect(await File(page.localPath).exists(), isTrue);
      expect(await File(page.localPath).readAsBytes(), [1, 2, 3, 4]);
    }

    // offlineChapterPagesProvider serves existing files only.
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    final offlineMap = await container.read(
      offlineChapterPagesProvider('ch-1').future,
    );
    expect(offlineMap.length, 3);

    // Delete removes DB rows and files.
    await service.deleteDownload('ch-1');
    expect(await db.watchCachedChapters().first, isEmpty);
    expect(await db.getCachedPages('ch-1'), isEmpty);
    for (final page in pages) {
      expect(await File(page.localPath).exists(), isFalse);
    }
  });

  test('enforces Wi-Fi-only setting before downloading', () async {
    final service = buildService(wifi: false);

    await expectLater(
      service.downloadChapter(
        chapterId: 'ch-1',
        mangaId: 'm-1',
        quality: 'data',
        wifiOnly: true,
      ),
      throwsA(isA<WifiRequiredException>()),
    );
    expect(adapter.calls, 0);
    expect(await db.watchCachedChapters().first, isEmpty);

    // Allowed when Wi-Fi-only is disabled.
    await service.downloadChapter(
      chapterId: 'ch-1',
      mangaId: 'm-1',
      quality: 'data-saver',
      wifiOnly: false,
    );
    final row = (await db.watchCachedChapters().first).single;
    expect(row.status, 'completed');
    expect(row.quality, 'data-saver');
    expect(adapter.calls, 3);
  });

  test('cancels in-flight download and cleans up partial data', () async {
    final secondPageGate = Completer<void>();
    final secondStarted = Completer<void>();

    adapter = _FakeMediaAdapter(
      onRequest: (options) async {
        if (options.uri.path.endsWith('2.png')) {
          secondStarted.complete();
          await secondPageGate.future;
        }
        return ResponseBody.fromBytes([7, 8, 9], 200);
      },
    );
    dio = Dio()..httpClientAdapter = adapter;
    final service = buildService(wifi: true);

    final downloadFuture = service.downloadChapter(
      chapterId: 'ch-1',
      mangaId: 'm-1',
      quality: 'data',
      wifiOnly: true,
    );

    await secondStarted.future;
    await service.cancelDownload('ch-1');
    secondPageGate.complete();
    await downloadFuture;

    expect(await db.watchCachedChapters().first, isEmpty);
    expect(await db.getCachedPages('ch-1'), isEmpty);
    expect(adapter.calls, 2);
  });
}
