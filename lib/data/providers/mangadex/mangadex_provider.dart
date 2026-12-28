import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/network/app_exception.dart';
import '../../../core/network/mangadex_http_client.dart';
import '../manga_provider.dart';
import 'mangadex_cache.dart';
import 'mangadex_mapper.dart';

/// Complete MangaDex v5.13.1 provider implementing discovery, filters,
/// Spanish-first (`es-la → es → en`) prioritization, details, statistics,
/// chapter feeds, At-Home image URL resolution, TTL caching, and `429` backoff.
class MangaDexProvider implements MangaProvider {
  MangaDexProvider(
    this._client, {
    MangaDexMapper? mapper,
    DateTime Function()? now,
    Future<void> Function(Duration)? delay,
    this.maxRateLimitRetries = 1,
    this.maxRetryWait = const Duration(seconds: 10),
  }) : _mapper = mapper ?? const MangaDexMapper(),
       _now = now ?? (() => DateTime.now().toUtc()),
       _delay = delay ?? Future<void>.delayed,
       _tagsCache = TtlMemoryCache<String, List<MangaTag>>(
         maxEntries: 1,
         now: now,
       ),
       _detailsCache = TtlMemoryCache<String, MangaSummary>(
         maxEntries: 64,
         now: now,
       ),
       _statsCache = TtlMemoryCache<String, MangaStatistics>(
         maxEntries: 64,
         now: now,
       ),
       _atHomeCache = TtlMemoryCache<String, ChapterPages>(
         maxEntries: 32,
         now: now,
       );

  final MangaDexHttpClient _client;
  final MangaDexMapper _mapper;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _delay;
  final int maxRateLimitRetries;
  final Duration maxRetryWait;

  final TtlMemoryCache<String, List<MangaTag>> _tagsCache;
  final TtlMemoryCache<String, MangaSummary> _detailsCache;
  final TtlMemoryCache<String, MangaStatistics> _statsCache;
  final TtlMemoryCache<String, ChapterPages> _atHomeCache;

  static const Duration _tagsTtl = Duration(days: 7);
  static const Duration _detailsTtl = Duration(minutes: 15);
  static const Duration _statsTtl = Duration(minutes: 15);

  @override
  String get id => 'mangadex';

  @override
  Future<PagedResult<MangaSummary>> searchManga({
    String? query,
    int limit = ApiConstants.defaultPageLimit,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) {
    final trimmed = query?.trim();
    return queryManga(
      MangaQuery(
        query: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
        limit: limit,
        offset: offset,
        languages: languages,
        contentRatings: contentRatings,
        sort: (trimmed == null || trimmed.isEmpty)
            ? MangaSort.followedCount
            : MangaSort.relevance,
      ),
    );
  }

  @override
  Future<PagedResult<MangaSummary>> queryManga(MangaQuery query) async {
    final safeLimit = query.limit.clamp(1, 100);
    final safeOffset = query.offset.clamp(
      0,
      ApiConstants.maxOffsetPlusLimit - safeLimit,
    );
    final orderedLanguages = _mapper.prioritizeLanguages(query.languages);
    final direction = query.descending ? 'desc' : 'asc';
    final trimmedTitle = query.query?.trim();

    final params = <String, Object?>{
      if (trimmedTitle != null && trimmedTitle.isNotEmpty)
        'title': trimmedTitle,
      if (query.includedTags.isNotEmpty) 'includedTags[]': query.includedTags,
      if (query.excludedTags.isNotEmpty) 'excludedTags[]': query.excludedTags,
      if (query.statuses.isNotEmpty) 'status[]': query.statuses,
      if (query.demographics.isNotEmpty)
        'publicationDemographic[]': query.demographics,
      if (query.year != null) 'year': query.year,
      'contentRating[]': query.contentRatings,
      if (orderedLanguages.isNotEmpty)
        'availableTranslatedLanguage[]': orderedLanguages,
      'hasAvailableChapters': 'true',
      'includes[]': const ['cover_art', 'author', 'artist'],
      'order[${query.sort.apiKey}]': direction,
      'limit': safeLimit,
      'offset': safeOffset,
    };

    final json = await _getJson('/manga', queryParameters: params);
    final items = (json['data'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(_mapper.mapManga)
        .toList(growable: false);

    return PagedResult(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      offset: (json['offset'] as num?)?.toInt() ?? safeOffset,
      limit: (json['limit'] as num?)?.toInt() ?? safeLimit,
    );
  }

  @override
  Future<PagedResult<MangaSummary>> getPopularManga({
    int limit = ApiConstants.defaultPageLimit,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) {
    return queryManga(
      MangaQuery(
        limit: limit,
        offset: offset,
        languages: languages,
        contentRatings: contentRatings,
        sort: MangaSort.followedCount,
      ),
    );
  }

  @override
  Future<PagedResult<MangaSummary>> getRecentlyUpdatedManga({
    int limit = ApiConstants.defaultPageLimit,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) {
    return queryManga(
      MangaQuery(
        limit: limit,
        offset: offset,
        languages: languages,
        contentRatings: contentRatings,
        sort: MangaSort.latestUploadedChapter,
      ),
    );
  }

  @override
  Future<PagedResult<MangaSummary>> getNewManga({
    int limit = ApiConstants.defaultPageLimit,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) {
    return queryManga(
      MangaQuery(
        limit: limit,
        offset: offset,
        languages: languages,
        contentRatings: contentRatings,
        sort: MangaSort.createdAt,
      ),
    );
  }

  @override
  Future<PagedResult<RecentChapterUpdate>> getRecentChapters({
    int limit = ApiConstants.defaultPageLimit,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) async {
    final safeLimit = limit.clamp(1, 100);
    final safeOffset = offset.clamp(
      0,
      ApiConstants.maxOffsetPlusLimit - safeLimit,
    );
    final orderedLanguages = _mapper.prioritizeLanguages(languages);

    final json = await _getJson(
      '/chapter',
      queryParameters: <String, Object?>{
        'limit': safeLimit,
        'offset': safeOffset,
        if (orderedLanguages.isNotEmpty)
          'translatedLanguage[]': orderedLanguages,
        'contentRating[]': contentRatings,
        'includes[]': const ['manga', 'scanlation_group'],
        'order[publishAt]': 'desc',
        'includeFutureUpdates': '0',
        'includeEmptyPages': '0',
      },
    );

    final items = (json['data'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(_mapper.mapRecentChapter)
        .toList(growable: false);

    return PagedResult(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      offset: (json['offset'] as num?)?.toInt() ?? safeOffset,
      limit: (json['limit'] as num?)?.toInt() ?? safeLimit,
    );
  }

  @override
  Future<List<MangaTag>> getTags() async {
    final cached = _tagsCache.get('all');
    if (cached != null) return cached;

    final json = await _getJson('/manga/tag');
    final tags = (json['data'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(_mapper.mapTag)
        .where((t) => t.id.isNotEmpty && t.name.isNotEmpty)
        .toList(growable: false);

    _tagsCache.set('all', tags, ttl: _tagsTtl);
    return tags;
  }

  @override
  Future<MangaSummary> getMangaDetails(String mangaId) async {
    final cached = _detailsCache.get(mangaId);
    if (cached != null) return cached;

    final json = await _getJson(
      '/manga/$mangaId',
      queryParameters: const <String, Object?>{
        'includes[]': ['cover_art', 'author', 'artist'],
      },
    );
    final data = json['data'] as Map<String, Object?>?;
    if (data == null) {
      throw const FormatException('Missing manga payload.');
    }
    final summary = _mapper.mapManga(data);
    _detailsCache.set(mangaId, summary, ttl: _detailsTtl);
    return summary;
  }

  @override
  Future<MangaStatistics> getMangaStatistics(String mangaId) async {
    final cached = _statsCache.get(mangaId);
    if (cached != null) return cached;

    final json = await _getJson('/statistics/manga/$mangaId');
    final stats = _mapper.mapStatistics(mangaId, json);
    _statsCache.set(mangaId, stats, ttl: _statsTtl);
    return stats;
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
    final safeLimit = limit.clamp(1, 500);
    final safeOffset = offset.clamp(
      0,
      ApiConstants.maxOffsetPlusLimit - safeLimit,
    );
    final orderedLanguages = _mapper.prioritizeLanguages(languages);

    final json = await _getJson(
      '/manga/$mangaId/feed',
      queryParameters: <String, Object?>{
        'limit': safeLimit,
        'offset': safeOffset,
        if (orderedLanguages.isNotEmpty)
          'translatedLanguage[]': orderedLanguages,
        if (contentRatings.isNotEmpty) 'contentRating[]': contentRatings,
        'includeUnavailable': includeUnavailable ? '1' : '0',
        'includes[]': const ['scanlation_group'],
        'order[chapter]': descending ? 'desc' : 'asc',
      },
    );

    final items = (json['data'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map((raw) => _mapper.mapChapter(raw, mangaId: mangaId))
        .toList(growable: false);

    return PagedResult(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      offset: (json['offset'] as num?)?.toInt() ?? safeOffset,
      limit: (json['limit'] as num?)?.toInt() ?? safeLimit,
    );
  }

  @override
  Future<ChapterPages> getChapterPages(
    String chapterId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = _atHomeCache.get(chapterId);
      if (cached != null && !cached.isExpired(now: _now())) {
        return cached;
      }
    } else {
      _atHomeCache.remove(chapterId);
    }

    final json = await _getJson('/at-home/server/$chapterId');
    final pages = _mapper.mapChapterPages(
      chapterId,
      json,
      fetchedAt: _now(),
    );
    _atHomeCache.set(chapterId, pages, ttl: ApiConstants.atHomeBaseUrlTtl);
    return pages;
  }

  /// Reports an image fetch outcome for non-`mangadex.org` At-Home nodes.
  Future<void> reportImageResult({
    required String url,
    required bool success,
    required bool cached,
    required int bytes,
    required int durationMs,
  }) {
    return _client.reportAtHomeResult(
      url: url,
      success: success,
      cached: cached,
      bytes: bytes,
      durationMs: durationMs,
    );
  }

  /// Performs a GET request with bounded `429` retry respecting `Retry-After`.
  /// Never retries `403` cooldown responses to protect IP reputation.
  Future<Map<String, Object?>> _getJson(
    String path, {
    Map<String, Object?>? queryParameters,
  }) async {
    var attempt = 0;
    while (true) {
      try {
        final response = await _client.apiDio.get<Map<String, Object?>>(
          path,
          queryParameters: queryParameters,
        );
        return response.data ?? const {};
      } on DioException catch (err) {
        final error = err.error;
        if (error is RateLimitException && attempt < maxRateLimitRetries) {
          attempt++;
          final wait = _computeRetryDelay(error.retryAfter, attempt);
          await _delay(wait);
          continue;
        }
        if (error is AppException) throw error;
        rethrow;
      }
    }
  }

  Duration _computeRetryDelay(DateTime? retryAfter, int attempt) {
    if (retryAfter != null) {
      final delta = retryAfter.difference(_now());
      if (delta > Duration.zero) {
        return delta > maxRetryWait ? maxRetryWait : delta;
      }
    }
    final fallback = Duration(seconds: 2 * attempt);
    return fallback > maxRetryWait ? maxRetryWait : fallback;
  }
}
