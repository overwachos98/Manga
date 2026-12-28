import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vineta/core/network/app_exception.dart';
import 'package:vineta/core/network/rate_limiter.dart';
import 'package:vineta/data/providers/manga_provider.dart';
import 'package:vineta/data/providers/manhwaweb/manhwaweb_provider.dart';
import 'package:vineta/data/providers/source_registry.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);
}

ResponseBody _jsonResponse(Object body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

void main() {
  late List<RequestOptions> requests;
  late Map<String, Object> routes;
  late int Function(RequestOptions)? statusOverride;
  late ManhwaWebProvider provider;

  setUp(() {
    requests = [];
    routes = {};
    statusOverride = null;
    final dio = Dio(
      BaseOptions(
        baseUrl: ManhwaWebProvider.apiUrl,
        headers: const {'Referer': '${ManhwaWebProvider.baseUrl}/'},
      ),
    );
    dio.httpClientAdapter = _StubAdapter((options) async {
      requests.add(options);
      final code = statusOverride?.call(options) ?? 200;
      if (code != 200) {
        return _jsonResponse({'error': 'err'}, statusCode: code);
      }
      final payload = routes[options.path];
      if (payload == null) {
        return _jsonResponse({'error': 'not found'}, statusCode: 404);
      }
      return _jsonResponse(payload);
    });
    provider = ManhwaWebProvider(
      dio: dio,
      rateLimiter: SlidingWindowRateLimiter(
        maxRequests: 100,
        window: const Duration(seconds: 1),
      ),
    );
  });

  tearDown(() => provider.dispose());

  test('getPopularManga and getNewManga parse, dedupe, sort, and namespace IDs', () async {
    routes['/manhwa/nuevos'] = {
      'top': {
        'manhwas_esp': [
          {
            'link': '/manhwa/alpha_1',
            'numero': 100,
            'name': 'Alpha',
            'imagen': 'https://img1mw.xyz/alpha.webp',
            '_status': 'publicandose',
            'caps': 20,
          },
          {
            'link': '/manhwa/beta_2',
            'numero': 500,
            'name': 'Beta',
            'imagen': 'https://img2mw.xyz/beta.webp',
            '_status': 'finalizado',
            'caps': 42,
          },
        ],
        'manhwas_raw': [
          {
            'link': '/manhwa/alpha_1',
            'numero': 250,
            'name': 'Alpha',
            'imagen': 'https://img1mw.xyz/alpha.webp',
            '_status': 'publicandose',
            'caps': 20,
          },
        ],
      },
      'utimos_mangas_creados': [
        {
          'real_id': 'gamma_3',
          'the_real_name': 'Gamma',
          '_imagen': 'https://img1mw.xyz/gamma.webp',
          '_erotico': 'no',
          '_demografi': 'shonen',
        },
      ],
      'utimos_mangas_creados_18': [
        {
          'real_id': 'delta_4',
          'the_real_name': 'Delta 18',
          '_imagen': 'https://img2mw.xyz/delta.webp',
          '_erotico': 'si',
        },
      ],
    };

    final pop = await provider.getPopularManga(limit: 10);
    expect(pop.items.map((m) => m.id), ['manhwaweb:beta_2', 'manhwaweb:alpha_1']);
    expect(pop.items.first.status, 'completed');
    expect(pop.items.first.coverUrl(), 'https://img2mw.xyz/beta.webp');
    expect(pop.items.last.status, 'ongoing');

    final safeNew = await provider.getNewManga(contentRatings: const ['safe']);
    expect(safeNew.items.map((m) => m.id), ['manhwaweb:gamma_3']);

    final allNew = await provider.getNewManga(
      contentRatings: const ['safe', 'erotica'],
    );
    expect(allNew.items.map((m) => m.id), [
      'manhwaweb:gamma_3',
      'manhwaweb:delta_4',
    ]);
    // Both calls share cached /manhwa/nuevos payload.
    expect(requests.length, 1);
  });

  test('queryManga sends library filters, pagination, and handles next flag', () async {
    routes['/manhwa/library'] = {
      'next': true,
      'data': [
        {
          'real_id': 'ldlive_1',
          'name_esp': 'ēlDLIVE',
          'the_real_name': 'elDLIVE',
          '_imagen': 'https://img2mw.xyz/cover.webp',
          '_status': 'publicandose',
          '_erotico': 'no',
          '_demografi': 'shonen',
          '_numero_cap': 50,
        },
      ],
    };

    final result = await provider.queryManga(
      const MangaQuery(
        query: 'eld',
        includedTags: ['3', '29'],
        statuses: ['ongoing'],
        demographics: ['shounen'],
        contentRatings: ['safe'],
        sort: MangaSort.title,
        descending: false,
        offset: 30,
      ),
    );

    final q = requests.single.queryParameters;
    expect(requests.single.path, '/manhwa/library');
    expect(q['buscar'], 'eld');
    expect(q['generes'], '3a29');
    expect(q['estado'], 'publicandose');
    expect(q['demografia'], 'shonen');
    expect(q['erotico'], 'no');
    expect(q['order_item'], 'alfabetico');
    expect(q['order_dir'], 'asc');
    expect(q['page'], '1');
    expect(result.items.single.id, 'manhwaweb:ldlive_1');
    expect(result.items.single.altTitles, ['elDLIVE']);
    expect(result.hasMore, isTrue);
  });

  test('getMangaDetails and getMangaFeed reuse cache and filter invalid chapters', () async {
    routes['/manhwa/see/ldlive_1'] = {
      '_id': 'old_id',
      'real_id': 'ldlive_1',
      'name_esp': 'ēlDLIVE',
      '_name': 'elDLIVE',
      '_sinopsis': 'Sinopsis de prueba',
      '_status': 'publicandose',
      '_erotico': 'no',
      '_demografi': 'shonen',
      '_imagen': 'https://img2mw.xyz/cover.webp',
      '_categoris': [
        {'3': 'Accion'},
        {'18': 'Comedia'},
      ],
      '_extras': {
        'autores': ['Akira Amano'],
      },
      'chapters': [
        {
          'chapter': 1,
          'link': 'https://manhwaweb.com/leer/old_id-1_01',
          'create': 1700000000000,
          'img': ['https://img2mw.xyz/p1.webp'],
          'versions': [
            {
              'joint': [
                {'name': 'Grupo Uno'},
              ],
            },
          ],
        },
        {
          'chapter': 2.5,
          'link_raw': 'https://manhwaweb.com/leer/ldlive_1-2_5',
          'create': 1700000050000,
        },
        {
          'chapter': 3,
          'link': 'https://manhwaweb.com/leer/ldlive_1-3',
          'create': null,
        },
      ],
    };

    final details = await provider.getMangaDetails('manhwaweb:ldlive_1');
    expect(details.title, 'ēlDLIVE');
    expect(details.authors, ['Akira Amano']);
    expect(details.tags, ['Accion', 'Comedia']);
    expect(details.lastChapter, '2.5');

    final feed = await provider.getMangaFeed('manhwaweb:ldlive_1');
    expect(feed.items.map((c) => c.id), [
      'manhwaweb:ldlive_1-2_5',
      'manhwaweb:ldlive_1-1_01',
    ]);
    expect(feed.items.first.language, 'raw');
    expect(feed.items.last.language, 'es');
    expect(feed.items.last.scanlationGroup, 'Grupo Uno');
    expect(requests.length, 1);
  });

  test('getChapterPages uses /chapters/see_new and returns directUrls', () async {
    routes['/chapters/see_new/ldlive_1-1_01'] = {
      'img': [
        'https://img2mw.xyz/ch1/001.webp',
        'not-a-url',
        'https://img2mw.xyz/ch1/002.webp',
      ],
    };

    final pages = await provider.getChapterPages('manhwaweb:ldlive_1-1_01');
    expect(pages.chapterId, 'manhwaweb:ldlive_1-1_01');
    expect(pages.urlsFor(dataSaver: false), [
      'https://img2mw.xyz/ch1/001.webp',
      'https://img2mw.xyz/ch1/002.webp',
    ]);
    expect(pages.urlsFor(dataSaver: true), pages.urlsFor(dataSaver: false));
  });

  test('imageHeadersForUrl adds Referer only for ManhwaWeb hosts', () {
    expect(
      ManhwaWebProvider.imageHeadersForUrl('https://img2mw.xyz/a.webp'),
      {'Referer': 'https://manhwaweb.com/'},
    );
    expect(
      ManhwaWebProvider.imageHeadersForUrl('https://uploads.manhwaweb.com/c.webp'),
      {'Referer': 'https://manhwaweb.com/'},
    );
    expect(
      ManhwaWebProvider.imageHeadersForUrl('https://uploads.mangadex.org/a.jpg'),
      isEmpty,
    );
  });

  test('maps 429 and 403 responses to typed exceptions without bypass', () async {
    statusOverride = (_) => 429;
    await expectLater(
      provider.getPopularManga(),
      throwsA(isA<RateLimitException>()),
    );

    statusOverride = (_) => 403;
    await expectLater(
      provider.getMangaDetails('manhwaweb:test'),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
      ),
    );
  });

  test('SourceRegistry keeps namespaced IDs isolated to ManhwaWeb', () {
    final parsed = SourceRegistry.parseNamespacedId('manhwaweb:ldlive_1');
    expect(parsed.sourceId, 'manhwaweb');
    expect(parsed.nativeId, 'ldlive_1');
    expect(
      SourceRegistry.namespacedId('mangadex', 'uuid-123'),
      'uuid-123',
    );
  });
}
