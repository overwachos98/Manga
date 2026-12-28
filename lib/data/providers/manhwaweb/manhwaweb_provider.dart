import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/network/app_exception.dart';
import '../../../core/network/rate_limiter.dart';
import '../manga_provider.dart';
import '../source_registry.dart';

/// ManhwaWeb Spanish catalog provider backed by `https://api.manhwaweb.com`.
///
/// Adapted from the ManhwaWeb source model (popular/latest/library/see/chapters)
/// using the current public API host and chapter endpoint (`/chapters/see_new/`).
class ManhwaWebProvider implements MangaProvider {
  ManhwaWebProvider({
    Dio? dio,
    SlidingWindowRateLimiter? rateLimiter,
    DateTime Function()? clock,
    this.cacheTtl = const Duration(minutes: 5),
  }) : _dio = dio ?? _buildDefaultDio(),
       _rateLimiter =
           rateLimiter ??
           SlidingWindowRateLimiter(
             maxRequests: 2,
             window: const Duration(seconds: 1),
           ),
       _clock = clock ?? DateTime.now;

  static const String sourceId = 'manhwaweb';
  static const String baseUrl = 'https://manhwaweb.com';
  static const String apiUrl = 'https://api.manhwaweb.com';
  static const int _libraryPageSize = 30;
  static const Map<String, String> refererHeaders = {
    'Referer': '$baseUrl/',
  };

  static final RegExp _mwImageHostPattern = RegExp(r'^img\d*mw\.xyz$');

  static const List<MangaTag> _genreTags = [
    MangaTag(id: '3', name: 'Acción', group: 'genre'),
    MangaTag(id: '29', name: 'Aventura', group: 'genre'),
    MangaTag(id: '18', name: 'Comedia', group: 'genre'),
    MangaTag(id: '1', name: 'Drama', group: 'genre'),
    MangaTag(id: '42', name: 'Recuentos de la vida', group: 'genre'),
    MangaTag(id: '2', name: 'Romance', group: 'genre'),
    MangaTag(id: '5', name: 'Venganza', group: 'genre'),
    MangaTag(id: '6', name: 'Harem', group: 'genre'),
    MangaTag(id: '23', name: 'Fantasía', group: 'genre'),
    MangaTag(id: '31', name: 'Sobrenatural', group: 'genre'),
    MangaTag(id: '25', name: 'Tragedia', group: 'genre'),
    MangaTag(id: '43', name: 'Psicológico', group: 'genre'),
    MangaTag(id: '32', name: 'Horror', group: 'genre'),
    MangaTag(id: '44', name: 'Thriller', group: 'genre'),
    MangaTag(id: '28', name: 'Historias cortas', group: 'genre'),
    MangaTag(id: '30', name: 'Ecchi', group: 'genre'),
    MangaTag(id: '34', name: 'Gore', group: 'genre'),
    MangaTag(id: '27', name: 'Girls love', group: 'genre'),
    MangaTag(id: '45', name: 'Boys love', group: 'genre'),
    MangaTag(id: '41', name: 'Reencarnación', group: 'genre'),
    MangaTag(id: '37', name: 'Sistema de niveles', group: 'genre'),
    MangaTag(id: '33', name: 'Ciencia ficción', group: 'genre'),
    MangaTag(id: '38', name: 'Apocalíptico', group: 'genre'),
    MangaTag(id: '39', name: 'Artes Marciales', group: 'genre'),
    MangaTag(id: '40', name: 'Superpoderes', group: 'genre'),
    MangaTag(id: '35', name: 'Cultivación (cultivo)', group: 'genre'),
    MangaTag(id: '8', name: 'Milf', group: 'genre'),
  ];

  final Dio _dio;
  final SlidingWindowRateLimiter _rateLimiter;
  final DateTime Function() _clock;
  final Duration cacheTtl;
  final Map<String, ({Map<String, dynamic> data, DateTime storedAt})> _cache =
      {};

  static Dio _buildDefaultDio() {
    return Dio(
      BaseOptions(
        baseUrl: apiUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: const {
          'User-Agent': ApiConstants.userAgent,
          'Accept': 'application/json',
          'Referer': '$baseUrl/',
        },
      ),
    );
  }

  /// Returns hotlink-compliance `Referer` header only for ManhwaWeb image hosts.
  static Map<String, String> imageHeadersForUrl(String url) {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    if (host == 'manhwaweb.com' ||
        host.endsWith('.manhwaweb.com') ||
        _mwImageHostPattern.hasMatch(host)) {
      return refererHeaders;
    }
    return const {};
  }

  @override
  String get id => sourceId;

  void dispose() {
    _dio.close(force: false);
  }

  Future<Map<String, dynamic>> _getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool useCache = false,
    bool forceRefresh = false,
  }) async {
    final cacheKey = queryParameters == null
        ? path
        : '$path?${Uri(queryParameters: queryParameters.map((k, v) => MapEntry(k, '$v'))).query}';
    if (useCache && !forceRefresh) {
      final cached = _cache[cacheKey];
      if (cached != null && _clock().difference(cached.storedAt) < cacheTtl) {
        return cached.data;
      }
    }

    await _rateLimiter.acquire();
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      final body = response.data;
      if (body is! Map) {
        throw const ApiException('Respuesta inválida de ManhwaWeb.');
      }
      final map = Map<String, dynamic>.from(body);
      if (useCache) {
        _cache[cacheKey] = (data: map, storedAt: _clock());
      }
      return map;
    } on DioException catch (err) {
      final status = err.response?.statusCode;
      if (status == 429) {
        throw RateLimitException(
          'ManhwaWeb limitó las solicitudes temporalmente.',
          cause: err,
        );
      }
      if (status == 403) {
        throw ApiException(
          'Acceso denegado por ManhwaWeb (403).',
          statusCode: 403,
          cause: err,
        );
      }
      if (err.type == DioExceptionType.connectionTimeout ||
          err.type == DioExceptionType.receiveTimeout ||
          err.type == DioExceptionType.sendTimeout ||
          err.type == DioExceptionType.connectionError) {
        throw NetworkException(
          'No se pudo conectar con ManhwaWeb.',
          cause: err,
        );
      }
      throw ApiException(
        'Error de ManhwaWeb${status != null ? ' ($status)' : ''}.',
        statusCode: status,
        cause: err,
      );
    }
  }

  static String _ns(String nativeId) =>
      SourceRegistry.namespacedId(sourceId, nativeId);

  static String _native(String id) => SourceRegistry.parseNamespacedId(id).nativeId;

  static String _extractSlug(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final cleaned = raw.split('?').first.replaceAll(RegExp(r'/+$'), '');
    final idx = cleaned.lastIndexOf('/');
    return idx >= 0 ? cleaned.substring(idx + 1) : cleaned;
  }

  static String _mapStatus(String? raw) => switch (raw) {
    'publicandose' => 'ongoing',
    'finalizado' => 'completed',
    _ => 'unknown',
  };

  static String _mapContentRating(String? erotico) =>
      erotico == 'si' ? 'erotica' : 'safe';

  static DateTime? _parseEpochMs(dynamic value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    return null;
  }

  static String _formatChapterNumber(dynamic raw) {
    if (raw is int) return '$raw';
    if (raw is num) {
      final d = raw.toDouble();
      if (d == d.truncateToDouble()) return '${d.toInt()}';
      return '$d';
    }
    return '${raw ?? ''}'.trim();
  }

  static List<Map<String, dynamic>> _mapList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false);
  }

  PagedResult<MangaSummary> _slice(
    List<MangaSummary> items, {
    required int offset,
    required int limit,
  }) {
    final safeOffset = offset < 0 ? 0 : offset;
    final safeLimit = limit <= 0 ? ApiConstants.defaultPageLimit : limit;
    if (safeOffset >= items.length) {
      return PagedResult(
        items: const [],
        total: items.length,
        offset: safeOffset,
        limit: safeLimit,
      );
    }
    final end = (safeOffset + safeLimit).clamp(0, items.length);
    return PagedResult(
      items: items.sublist(safeOffset, end),
      total: items.length,
      offset: safeOffset,
      limit: safeLimit,
    );
  }

  @override
  Future<PagedResult<MangaSummary>> searchManga({
    String? query,
    int limit = 24,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) {
    return queryManga(
      MangaQuery(
        query: query,
        limit: limit,
        offset: offset,
        languages: languages,
        contentRatings: contentRatings,
        sort: (query ?? '').trim().isEmpty
            ? MangaSort.followedCount
            : MangaSort.relevance,
      ),
    );
  }

  @override
  Future<PagedResult<MangaSummary>> queryManga(MangaQuery query) async {
    final page = (query.offset < 0 ? 0 : query.offset) ~/ _libraryPageSize;
    final erotico = query.contentRatings.contains('erotica') ? '' : 'no';
    final statusParam = _encodeStatus(query.statuses);
    final demoParam = _encodeDemographic(query.demographics);
    final genreIds = query.includedTags
        .where((t) => int.tryParse(t) != null)
        .join('a');
    final orderItem = switch (query.sort) {
      MangaSort.title => 'alfabetico',
      MangaSort.createdAt || MangaSort.year => 'creacion',
      _ => 'num_chapter',
    };

    final json = await _getJson(
      '/manhwa/library',
      queryParameters: {
        'buscar': query.query?.trim() ?? '',
        'estado': statusParam,
        'tipo': '',
        'erotico': erotico,
        'demografia': demoParam,
        'generes': genreIds,
        'order_item': orderItem,
        'order_dir': query.descending ? 'desc' : 'asc',
        'page': '$page',
      },
    );

    final rawItems = _mapList(json['data']);
    final hasNext = json['next'] == true;
    final items = rawItems.map(_mapLibraryItem).where((m) => m.id.isNotEmpty).toList();
    final total = hasNext
        ? query.offset + items.length + _libraryPageSize
        : query.offset + items.length;
    return PagedResult(
      items: items,
      total: total,
      offset: query.offset,
      limit: _libraryPageSize,
    );
  }

  static String _encodeStatus(List<String> statuses) {
    if (statuses.length != 1) return '';
    return switch (statuses.first) {
      'ongoing' => 'publicandose',
      'completed' => 'finalizado',
      _ => '',
    };
  }

  static String _encodeDemographic(List<String> demographics) {
    if (demographics.length != 1) return '';
    return switch (demographics.first) {
      'shounen' => 'shonen',
      'shoujo' => 'shojo',
      'seinen' => 'seinen',
      'josei' => 'josei',
      _ => '',
    };
  }

  MangaSummary _mapLibraryItem(Map<String, dynamic> raw) {
    final slug = '${raw['real_id'] ?? raw['_id'] ?? ''}'.trim();
    final title = '${raw['name_esp'] ?? raw['the_real_name'] ?? ''}'.trim();
    final alt = '${raw['the_real_name'] ?? ''}'.trim();
    final lastCap = raw['_numero_cap'];
    return MangaSummary(
      id: slug.isEmpty ? '' : _ns(slug),
      source: sourceId,
      title: title.isEmpty ? slug : title,
      altTitles: alt.isNotEmpty && alt != title ? [alt] : const [],
      coverImageUrl: raw['_imagen'] as String?,
      status: _mapStatus(raw['_status'] as String?),
      contentRating: _mapContentRating(raw['_erotico'] as String?),
      demographic: raw['_demografi'] as String?,
      lastChapter: lastCap == null ? null : _formatChapterNumber(lastCap),
    );
  }

  @override
  Future<PagedResult<MangaSummary>> getPopularManga({
    int limit = 24,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) async {
    final json = await _getJson('/manhwa/nuevos', useCache: true);
    final top = json['top'] is Map
        ? Map<String, dynamic>.from(json['top'] as Map)
        : const <String, dynamic>{};
    final combined = <Map<String, dynamic>>[
      ..._mapList(top['manhwas_esp']),
      ..._mapList(top['manhwas_raw']),
    ];

    final bySlug = <String, Map<String, dynamic>>{};
    for (final item in combined) {
      final slug = _extractSlug(item['link'] as String?);
      if (slug.isEmpty) continue;
      final existing = bySlug[slug];
      final views = (item['numero'] as num?)?.toInt() ?? 0;
      final existingViews = (existing?['numero'] as num?)?.toInt() ?? -1;
      if (existing == null || views > existingViews) {
        bySlug[slug] = item;
      }
    }

    final sorted = bySlug.entries.toList()
      ..sort(
        (a, b) => ((b.value['numero'] as num?)?.toInt() ?? 0).compareTo(
          (a.value['numero'] as num?)?.toInt() ?? 0,
        ),
      );

    final items = sorted
        .map((e) {
          final raw = e.value;
          return MangaSummary(
            id: _ns(e.key),
            source: sourceId,
            title: '${raw['name'] ?? e.key}'.trim(),
            coverImageUrl: raw['imagen'] as String?,
            status: _mapStatus(raw['_status'] as String?),
            lastChapter: raw['caps'] == null
                ? null
                : _formatChapterNumber(raw['caps']),
          );
        })
        .toList(growable: false);

    return _slice(items, offset: offset, limit: limit);
  }

  @override
  Future<PagedResult<MangaSummary>> getRecentlyUpdatedManga({
    int limit = 24,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) async {
    final json = await _getJson('/latest/new-manhwa', useCache: true);
    final manhwas = json['manhwas'] is Map
        ? Map<String, dynamic>.from(json['manhwas'] as Map)
        : const <String, dynamic>{};
    final allowErotica = contentRatings.contains('erotica');
    final combined = <Map<String, dynamic>>[
      ..._mapList(manhwas['manhwas_esp']),
      if (allowErotica) ..._mapList(manhwas['_manhwas']),
      if (allowErotica) ..._mapList(manhwas['manhwas_raw']),
    ];

    final bySlug = <String, Map<String, dynamic>>{};
    for (final item in combined) {
      final slug = '${item['id_rel'] ?? item['id_manhwa'] ?? ''}'.trim();
      if (slug.isEmpty) continue;
      final existing = bySlug[slug];
      final ts = (item['create'] as num?)?.toInt() ?? 0;
      final existingTs = (existing?['create'] as num?)?.toInt() ?? -1;
      if (existing == null || ts > existingTs) {
        bySlug[slug] = item;
      }
    }

    final sorted = bySlug.entries.toList()
      ..sort(
        (a, b) => ((b.value['create'] as num?)?.toInt() ?? 0).compareTo(
          (a.value['create'] as num?)?.toInt() ?? 0,
        ),
      );

    final items = sorted
        .map((e) {
          final raw = e.value;
          return MangaSummary(
            id: _ns(e.key),
            source: sourceId,
            title: '${raw['name_manhwa'] ?? e.key}'.trim(),
            coverImageUrl: raw['img'] as String?,
            demographic: raw['_demografi'] as String?,
            lastChapter: raw['chapter'] == null
                ? null
                : _formatChapterNumber(raw['chapter']),
            updatedAt: _parseEpochMs(raw['create']),
          );
        })
        .toList(growable: false);

    return _slice(items, offset: offset, limit: limit);
  }

  @override
  Future<PagedResult<MangaSummary>> getNewManga({
    int limit = 24,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) async {
    final json = await _getJson('/manhwa/nuevos', useCache: true);
    final allowErotica = contentRatings.contains('erotica');
    final rawItems = <Map<String, dynamic>>[
      ..._mapList(json['utimos_mangas_creados']),
      if (allowErotica) ..._mapList(json['utimos_mangas_creados_18']),
    ];

    final seen = <String>{};
    final items = <MangaSummary>[];
    for (final raw in rawItems) {
      final manga = _mapLibraryItem(raw);
      if (manga.id.isEmpty || !seen.add(manga.id)) continue;
      items.add(manga);
    }

    return _slice(items, offset: offset, limit: limit);
  }

  @override
  Future<PagedResult<RecentChapterUpdate>> getRecentChapters({
    int limit = 24,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) async {
    final json = await _getJson('/latest/new-manhwa', useCache: true);
    final manhwas = json['manhwas'] is Map
        ? Map<String, dynamic>.from(json['manhwas'] as Map)
        : const <String, dynamic>{};
    final allowErotica = contentRatings.contains('erotica');
    final combined = <Map<String, dynamic>>[
      ..._mapList(manhwas['manhwas_esp']),
      if (allowErotica) ..._mapList(manhwas['_manhwas']),
    ]..sort(
        (a, b) => ((b['create'] as num?)?.toInt() ?? 0).compareTo(
          (a['create'] as num?)?.toInt() ?? 0,
        ),
      );

    final updates = combined
        .where((raw) => '${raw['id_rel'] ?? ''}'.trim().isNotEmpty)
        .map((raw) {
          final slug = '${raw['id_rel']}'.trim();
          final chNum = _formatChapterNumber(raw['chapter']);
          final mangaId = _ns(slug);
          return RecentChapterUpdate(
            source: sourceId,
            mangaTitle: '${raw['name_manhwa'] ?? slug}'.trim(),
            coverImageUrl: raw['img'] as String?,
            chapter: ChapterSummary(
              id: _ns('$slug-$chNum'),
              mangaId: mangaId,
              language: 'es',
              chapterNumber: chNum,
              scanlationGroup: raw['gru_name'] as String?,
              publishAt: _parseEpochMs(raw['create']),
            ),
          );
        })
        .toList(growable: false);

    final safeOffset = offset < 0 ? 0 : offset;
    final safeLimit = limit <= 0 ? ApiConstants.defaultPageLimit : limit;
    final end = (safeOffset + safeLimit).clamp(0, updates.length);
    final pageItems = safeOffset >= updates.length
        ? const <RecentChapterUpdate>[]
        : updates.sublist(safeOffset, end);
    return PagedResult(
      items: pageItems,
      total: updates.length,
      offset: safeOffset,
      limit: safeLimit,
    );
  }

  @override
  Future<List<MangaTag>> getTags() async => _genreTags;

  @override
  Future<MangaSummary> getMangaDetails(String mangaId) async {
    final slug = _native(mangaId);
    final json = await _getJson('/manhwa/see/$slug', useCache: true);

    final realId = '${json['real_id'] ?? json['_id'] ?? slug}'.trim();
    final title = '${json['name_esp'] ?? json['_name'] ?? slug}'.trim();
    final altTitle = '${json['_name'] ?? ''}'.trim();
    final categories = <String>[];
    for (final entry in _mapList(json['_categoris'])) {
      if (entry.isNotEmpty) {
        final label = '${entry.values.first}'.trim();
        if (label.isNotEmpty) categories.add(label);
      }
    }
    final extras = json['_extras'] is Map
        ? Map<String, dynamic>.from(json['_extras'] as Map)
        : const <String, dynamic>{};
    final authors = extras['autores'] is List
        ? (extras['autores'] as List)
              .map((e) => '$e'.trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    final chapters = _mapList(json['chapters']);
    double? maxChapter;
    for (final ch in chapters) {
      final espUrl = ch['link'] as String?;
      final rawUrl = ch['link_raw'] as String?;
      if (ch['create'] == null ||
          ((espUrl == null || espUrl.isEmpty) &&
              (rawUrl == null || rawUrl.isEmpty))) {
        continue;
      }
      final n = (ch['chapter'] as num?)?.toDouble();
      if (n != null && (maxChapter == null || n > maxChapter)) {
        maxChapter = n;
      }
    }

    return MangaSummary(
      id: _ns(realId.isEmpty ? slug : realId),
      source: sourceId,
      title: title,
      altTitles: altTitle.isNotEmpty && altTitle != title ? [altTitle] : const [],
      coverImageUrl: json['_imagen'] as String?,
      status: _mapStatus(json['_status'] as String?),
      contentRating: _mapContentRating(json['_erotico'] as String?),
      demographic: json['_demografi'] as String?,
      description: '${json['_sinopsis'] ?? ''}'.trim(),
      tags: categories,
      authors: authors,
      lastChapter: maxChapter == null ? null : _formatChapterNumber(maxChapter),
    );
  }

  @override
  Future<MangaStatistics> getMangaStatistics(String mangaId) async {
    return MangaStatistics(mangaId: _ns(_native(mangaId)));
  }

  @override
  Future<PagedResult<ChapterSummary>> getMangaFeed(
    String mangaId, {
    int limit = 100,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
    bool includeUnavailable = false,
    bool descending = true,
  }) async {
    final slug = _native(mangaId);
    final json = await _getJson('/manhwa/see/$slug', useCache: true);
    final rawId = '${json['_id'] ?? slug}';
    final realId = '${json['real_id'] ?? rawId}';
    final namespacedMangaId = _ns(realId);

    final chapters = <ChapterSummary>[];
    for (final ch in _mapList(json['chapters'])) {
      final createdAt = ch['create'];
      final espUrl = ch['link'] as String?;
      final rawUrl = ch['link_raw'] as String?;
      if (createdAt == null ||
          ((espUrl == null || espUrl.isEmpty) &&
              (rawUrl == null || rawUrl.isEmpty))) {
        continue;
      }
      final preferredUrl = (espUrl != null && espUrl.isNotEmpty)
          ? espUrl
          : rawUrl!;
      final normalizedUrl = rawId.isNotEmpty && realId.isNotEmpty
          ? preferredUrl.replaceAll(rawId, realId)
          : preferredUrl;
      final chapterSlug = _extractSlug(normalizedUrl);
      if (chapterSlug.isEmpty) continue;

      final isEsp = espUrl != null && espUrl.isNotEmpty;
      final scanlator = _extractScanlator(ch) ?? (isEsp ? 'Esp' : 'Raw');
      final numberText = _formatChapterNumber(ch['chapter']);
      final previewImgs = ch['img'] is List ? (ch['img'] as List).length : 0;

      chapters.add(
        ChapterSummary(
          id: _ns(chapterSlug),
          mangaId: namespacedMangaId,
          language: isEsp ? 'es' : 'raw',
          chapterNumber: numberText,
          title: numberText.isEmpty ? null : 'Capítulo $numberText',
          scanlationGroup: scanlator,
          publishAt: _parseEpochMs(createdAt),
          pagesCount: previewImgs,
        ),
      );
    }

    chapters.sort((a, b) {
      final na = parseChapterNumber(a.chapterNumber) ?? 0;
      final nb = parseChapterNumber(b.chapterNumber) ?? 0;
      final cmp = na.compareTo(nb);
      return descending ? -cmp : cmp;
    });

    final safeOffset = offset < 0 ? 0 : offset;
    final safeLimit = limit <= 0 ? 100 : limit;
    final end = (safeOffset + safeLimit).clamp(0, chapters.length);
    final slice = safeOffset >= chapters.length
        ? const <ChapterSummary>[]
        : chapters.sublist(safeOffset, end);

    return PagedResult(
      items: slice,
      total: chapters.length,
      offset: safeOffset,
      limit: safeLimit,
    );
  }

  static String? _extractScanlator(Map<String, dynamic> ch) {
    final versions = _mapList(ch['versions']);
    if (versions.isEmpty) return null;
    final joints = _mapList(versions.first['joint']);
    if (joints.isEmpty) return null;
    final name = '${joints.first['name'] ?? ''}'.trim();
    return name.isEmpty ? null : name;
  }

  @override
  Future<ChapterPages> getChapterPages(
    String chapterId, {
    bool forceRefresh = false,
  }) async {
    final chapterSlug = _native(chapterId);
    final json = await _getJson(
      '/chapters/see_new/$chapterSlug',
      useCache: true,
      forceRefresh: forceRefresh,
    );
    final rawImages = json['img'];
    final urls = rawImages is List
        ? rawImages
              .map((e) => '$e'.trim())
              .where((u) => u.startsWith('http://') || u.startsWith('https://'))
              .toList(growable: false)
        : const <String>[];

    return ChapterPages(
      chapterId: _ns(chapterSlug),
      baseUrl: baseUrl,
      hash: chapterSlug,
      dataFiles: const [],
      dataSaverFiles: const [],
      directUrls: urls,
      fetchedAt: _clock().toUtc(),
    );
  }
}
