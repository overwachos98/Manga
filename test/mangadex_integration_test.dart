import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vineta/core/constants/app_constants.dart';
import 'package:vineta/core/network/app_exception.dart';
import 'package:vineta/core/network/mangadex_http_client.dart';
import 'package:vineta/core/network/rate_limiter.dart';
import 'package:vineta/data/providers/manga_provider.dart';
import 'package:vineta/data/providers/mangadex/mangadex_mapper.dart';
import 'package:vineta/data/providers/mangadex/mangadex_provider.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(
  Object body, {
  int statusCode = 200,
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...?headers,
    },
  );
}

void main() {
  group('MangaDexMapper (es-la → es → en)', () {
    const mapper = MangaDexMapper();

    test('prioritizes es-la over es and en, then first available', () {
      expect(
        mapper.pickLocalizedText({'en': 'English', 'es': 'Castellano', 'es-la': 'Latam'}),
        'Latam',
      );
      expect(
        mapper.pickLocalizedText({'en': 'English', 'es': 'Castellano'}),
        'Castellano',
      );
      expect(
        mapper.pickLocalizedText({'ja-ro': 'Romaji', 'en': 'English'}),
        'English',
      );
      expect(
        mapper.pickLocalizedText({'ja-ro': 'Romaji'}),
        'Romaji',
      );
    });

    test('prioritizes language list order and altTitles', () {
      expect(
        mapper.prioritizeLanguages(['en', 'es', 'fr', 'es-la', 'es']),
        ['es-la', 'es', 'en', 'fr'],
      );
      final alts = mapper.mapAltTitles([
        {'en': 'Title EN'},
        {'ja': 'タイトル'},
        {'es-la': 'Título LATAM'},
        {'es': 'Título ES'},
      ], exclude: 'Título ES');
      expect(alts, ['Title EN', 'Título LATAM', 'タイトル']);
    });

    test('maps manga, statistics, chapter, and recent chapter payloads', () {
      final manga = mapper.mapManga({
        'id': 'm-1',
        'attributes': {
          'title': {'en': 'Blade', 'es-la': 'Hoja'},
          'description': {'es': 'Sinopsis ES', 'en': 'Synopsis EN'},
          'status': 'ongoing',
          'contentRating': 'safe',
          'publicationDemographic': 'seinen',
          'year': 2020,
          'lastChapter': '42',
          'updatedAt': '2026-12-20T10:00:00+00:00',
          'tags': [
            {
              'attributes': {
                'name': {'es-la': 'Acción', 'en': 'Action'},
              },
            },
          ],
        },
        'relationships': [
          {
            'type': 'cover_art',
            'attributes': {'fileName': 'cover.jpg'},
          },
          {
            'type': 'author',
            'attributes': {'name': 'Autor Uno'},
          },
          {
            'type': 'artist',
            'attributes': {'name': 'Autor Uno'},
          },
        ],
      });
      expect(manga.title, 'Hoja');
      expect(manga.description, 'Sinopsis ES');
      expect(manga.tags, ['Acción']);
      expect(manga.authors, ['Autor Uno']);
      expect(manga.demographic, 'seinen');
      expect(manga.lastChapter, '42');
      expect(
        manga.coverUrl(size: 512),
        'https://uploads.mangadex.org/covers/m-1/cover.jpg.512.jpg',
      );

      final stats = mapper.mapStatistics('m-1', {
        'statistics': {
          'm-1': {
            'rating': {'average': 8.9, 'bayesian': 8.5},
            'follows': 12345,
          },
        },
      });
      expect(stats.ratingAverage, 8.9);
      expect(stats.follows, 12345);

      final recent = mapper.mapRecentChapter({
        'id': 'c-1',
        'attributes': {
          'translatedLanguage': 'es-la',
          'chapter': '12',
          'externalUrl': 'https://example.com/official',
          'pages': 0,
        },
        'relationships': [
          {
            'type': 'manga',
            'id': 'm-1',
            'attributes': {
              'title': {'es-la': 'Hoja'},
            },
          },
          {
            'type': 'scanlation_group',
            'id': 'g-1',
            'attributes': {'name': 'Grupo Sur'},
          },
        ],
      });
      expect(recent.mangaTitle, 'Hoja');
      expect(recent.chapter.mangaId, 'm-1');
      expect(recent.chapter.scanlationGroup, 'Grupo Sur');
      expect(recent.chapter.isExternal, isTrue);
    });
  });

  group('MangaDexProvider & compliance', () {
    late DateTime clock;
    late _FakeAdapter apiAdapter;
    late _FakeAdapter mediaAdapter;
    late _FakeAdapter reportAdapter;
    late MangaDexHttpClient client;
    late MangaDexProvider provider;

    MangaDexProvider buildProvider({
      required ResponseBody Function(RequestOptions) onApi,
      ResponseBody Function(RequestOptions)? onReport,
    }) {
      clock = DateTime.utc(2026, 12, 27, 12);
      apiAdapter = _FakeAdapter(onApi);
      mediaAdapter = _FakeAdapter((_) => ResponseBody.fromBytes([1, 2, 3], 200));
      reportAdapter = _FakeAdapter(
        onReport ?? (_) => _jsonResponse({'result': 'ok'}),
      );

      final apiDio = Dio(BaseOptions(baseUrl: ApiConstants.mangaDexBaseUrl))
        ..httpClientAdapter = apiAdapter;
      final mediaDio = Dio()..httpClientAdapter = mediaAdapter;
      final reportDio = Dio(BaseOptions(baseUrl: ApiConstants.mangaDexReportUrl))
        ..httpClientAdapter = reportAdapter;

      client = MangaDexHttpClient(
        apiDio: apiDio,
        mediaDio: mediaDio,
        reportDio: reportDio,
        globalLimiter: SlidingWindowRateLimiter(
          maxRequests: 100,
          window: const Duration(seconds: 1),
          now: () => clock,
        ),
        atHomeLimiter: SlidingWindowRateLimiter(
          maxRequests: 100,
          window: const Duration(minutes: 1),
          now: () => clock,
        ),
      );
      return MangaDexProvider(
        client,
        now: () => clock,
        delay: (_) async {},
      );
    }

    tearDown(() => client.dispose());

    test('queryManga sends filters, prioritized languages, and pagination clamp', () async {
      provider = buildProvider(
        onApi: (_) => _jsonResponse({'data': [], 'total': 15000, 'offset': 9980, 'limit': 20}),
      );

      final result = await provider.queryManga(
        const MangaQuery(
          query: ' Berserk ',
          includedTags: ['tag-1'],
          excludedTags: ['tag-2'],
          statuses: ['ongoing'],
          demographics: ['seinen'],
          languages: ['en', 'es-la', 'es'],
          year: 1989,
          sort: MangaSort.rating,
          limit: 20,
          offset: 12000,
        ),
      );

      final req = apiAdapter.requests.single;
      expect(req.path, '/manga');
      expect(req.headers['User-Agent'], ApiConstants.userAgent);
      expect(req.queryParameters['title'], 'Berserk');
      expect(req.queryParameters['offset'], 9980);
      expect(req.queryParameters['limit'], 20);
      expect(req.queryParameters['order[rating]'], 'desc');
      expect(req.queryParameters['availableTranslatedLanguage[]'], ['es-la', 'es', 'en']);
      expect(result.hasMore, isFalse);
    });

    test('popular, updated, new feeds and recent chapters use expected orders', () async {
      provider = buildProvider(
        onApi: (_) => _jsonResponse({'data': [], 'total': 0, 'offset': 0, 'limit': 24}),
      );

      await provider.getPopularManga();
      await provider.getRecentlyUpdatedManga();
      await provider.getNewManga();
      await provider.getRecentChapters(languages: ['es', 'es-la']);

      expect(apiAdapter.requests[0].queryParameters['order[followedCount]'], 'desc');
      expect(apiAdapter.requests[1].queryParameters['order[latestUploadedChapter]'], 'desc');
      expect(apiAdapter.requests[2].queryParameters['order[createdAt]'], 'desc');
      expect(apiAdapter.requests[3].path, '/chapter');
      expect(apiAdapter.requests[3].queryParameters['translatedLanguage[]'], ['es-la', 'es']);
      expect(apiAdapter.requests[3].queryParameters['includes[]'], ['manga', 'scanlation_group']);
    });

    test('caches tags, details, statistics, and refreshes At-Home on expiry/force', () async {
      var atHomeCalls = 0;
      provider = buildProvider(
        onApi: (options) {
          if (options.path == '/manga/tag') {
            return _jsonResponse({
              'data': [
                {
                  'id': 't-1',
                  'attributes': {
                    'name': {'es-la': 'Fantasía', 'en': 'Fantasy'},
                    'group': 'genre',
                  },
                },
              ],
            });
          }
          if (options.path == '/manga/m-1') {
            return _jsonResponse({
              'data': {
                'id': 'm-1',
                'attributes': {
                  'title': {'es-la': 'Título'},
                },
              },
            });
          }
          if (options.path == '/statistics/manga/m-1') {
            return _jsonResponse({
              'statistics': {
                'm-1': {'follows': 7},
              },
            });
          }
          if (options.path == '/at-home/server/c-1') {
            atHomeCalls++;
            return _jsonResponse({
              'baseUrl': 'https://node$atHomeCalls.mangadex.network',
              'chapter': {
                'hash': 'h1',
                'data': ['1.png'],
                'dataSaver': ['1.jpg'],
              },
            });
          }
          return _jsonResponse({'data': []});
        },
      );

      final tags1 = await provider.getTags();
      final tags2 = await provider.getTags();
      expect(tags1.single.name, 'Fantasía');
      expect(tags2, hasLength(1));

      await provider.getMangaDetails('m-1');
      await provider.getMangaDetails('m-1');
      await provider.getMangaStatistics('m-1');
      await provider.getMangaStatistics('m-1');

      final p1 = await provider.getChapterPages('c-1');
      final p2 = await provider.getChapterPages('c-1');
      expect(p1.baseUrl, 'https://node1.mangadex.network');
      expect(p2.baseUrl, p1.baseUrl);
      expect(atHomeCalls, 1);

      clock = clock.add(ApiConstants.atHomeBaseUrlTtl);
      final p3 = await provider.getChapterPages('c-1');
      expect(p3.baseUrl, 'https://node2.mangadex.network');

      final p4 = await provider.getChapterPages('c-1', forceRefresh: true);
      expect(p4.baseUrl, 'https://node3.mangadex.network');
      expect(apiAdapter.requests.where((r) => r.path == '/manga/tag'), hasLength(1));
      expect(apiAdapter.requests.where((r) => r.path == '/manga/m-1'), hasLength(1));
      expect(apiAdapter.requests.where((r) => r.path == '/statistics/manga/m-1'), hasLength(1));
    });

    test('retries once on HTTP 429 and stops immediately on HTTP 403', () async {
      var calls = 0;
      provider = buildProvider(
        onApi: (_) {
          calls++;
          if (calls == 1) {
            return _jsonResponse(
              {'result': 'error'},
              statusCode: 429,
              headers: {
                'X-RateLimit-Retry-After': ['${clock.millisecondsSinceEpoch ~/ 1000 + 2}'],
              },
            );
          }
          return _jsonResponse({'data': []});
        },
      );

      final tags = await provider.getTags();
      expect(tags, isEmpty);
      expect(calls, 2);

      // HTTP 403 must NOT retry
      var forbiddenCalls = 0;
      provider = buildProvider(
        onApi: (_) {
          forbiddenCalls++;
          return _jsonResponse({'result': 'error'}, statusCode: 403);
        },
      );
      await expectLater(
        provider.getTags(),
        throwsA(isA<ForbiddenCooldownException>()),
      );
      expect(forbiddenCalls, 1);
    });

    test('strips Authorization/Via on media requests and reports only third-party nodes', () async {
      provider = buildProvider(onApi: (_) => _jsonResponse({'data': []}));

      await client.mediaDio.get<List<int>>(
        'https://node.mangadex.network/data/h/1.png',
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Authorization': 'Bearer secret', 'Via': '1.1 proxy'},
        ),
      );
      final mediaReq = mediaAdapter.requests.single;
      expect(mediaReq.headers.containsKey('Authorization'), isFalse);
      expect(mediaReq.headers.containsKey('Via'), isFalse);
      expect(mediaReq.headers['User-Agent'], ApiConstants.userAgent);

      await provider.reportImageResult(
        url: 'https://uploads.mangadex.org/data/h/1.png',
        success: true,
        cached: true,
        bytes: 100,
        durationMs: 25,
      );
      expect(reportAdapter.requests, isEmpty);

      await provider.reportImageResult(
        url: 'https://node.mangadex.network/data/h/1.png',
        success: true,
        cached: false,
        bytes: 4096,
        durationMs: 180,
      );
      expect(reportAdapter.requests, hasLength(1));
      final payload = reportAdapter.requests.single.data as Map<String, Object>;
      expect(payload['success'], isTrue);
      expect(payload['cached'], isFalse);
      expect(payload['bytes'], 4096);
      expect(payload['duration'], 180);
    });
  });
}
