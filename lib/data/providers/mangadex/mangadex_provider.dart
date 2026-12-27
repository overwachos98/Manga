import '../../../core/constants/app_constants.dart';
import '../../../core/network/mangadex_http_client.dart';
import '../manga_provider.dart';

/// MangaDex v5.13.1 provider skeleton ready for Phase 3/4 feature wiring.
class MangaDexProvider implements MangaProvider {
  MangaDexProvider(this._client);

  final MangaDexHttpClient _client;

  @override
  String get id => 'mangadex';

  @override
  Future<PagedResult<MangaSummary>> searchManga({
    String? query,
    int limit = ApiConstants.defaultPageLimit,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    List<String> contentRatings = ApiConstants.defaultContentRatings,
  }) async {
    final safeLimit = limit.clamp(1, 100);
    final safeOffset = offset.clamp(0, ApiConstants.maxOffsetPlusLimit - safeLimit);

    final response = await _client.apiDio.get<Map<String, Object?>>(
      '/manga',
      queryParameters: <String, Object?>{
        if (query != null && query.trim().isNotEmpty) 'title': query.trim(),
        'limit': safeLimit,
        'offset': safeOffset,
        'includes[]': const ['cover_art', 'author', 'artist'],
        'availableTranslatedLanguage[]': languages,
        'contentRating[]': contentRatings,
        'hasAvailableChapters': 'true',
      },
    );

    final json = response.data ?? const {};
    final data = (json['data'] as List<Object?>? ?? const []);
    final items = data
        .whereType<Map<String, Object?>>()
        .map(_mapManga)
        .toList(growable: false);

    return PagedResult(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      offset: (json['offset'] as num?)?.toInt() ?? safeOffset,
      limit: (json['limit'] as num?)?.toInt() ?? safeLimit,
    );
  }

  @override
  Future<MangaSummary> getMangaDetails(String mangaId) async {
    final response = await _client.apiDio.get<Map<String, Object?>>(
      '/manga/$mangaId',
      queryParameters: const <String, Object?>{
        'includes[]': ['cover_art', 'author', 'artist'],
      },
    );
    final data = response.data?['data'] as Map<String, Object?>?;
    if (data == null) {
      throw const FormatException('Missing manga payload.');
    }
    return _mapManga(data);
  }

  @override
  Future<PagedResult<ChapterSummary>> getMangaFeed(
    String mangaId, {
    int limit = 100,
    int offset = 0,
    List<String> languages = ApiConstants.defaultChapterLanguages,
    bool descending = true,
  }) async {
    final safeLimit = limit.clamp(1, 500);
    final safeOffset = offset.clamp(0, ApiConstants.maxOffsetPlusLimit - safeLimit);

    final response = await _client.apiDio.get<Map<String, Object?>>(
      '/manga/$mangaId/feed',
      queryParameters: <String, Object?>{
        'limit': safeLimit,
        'offset': safeOffset,
        'translatedLanguage[]': languages,
        'includes[]': const ['scanlation_group'],
        'order[chapter]': descending ? 'desc' : 'asc',
      },
    );

    final json = response.data ?? const {};
    final data = (json['data'] as List<Object?>? ?? const []);
    final items = data
        .whereType<Map<String, Object?>>()
        .map((raw) => _mapChapter(mangaId, raw))
        .toList(growable: false);

    return PagedResult(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      offset: (json['offset'] as num?)?.toInt() ?? safeOffset,
      limit: (json['limit'] as num?)?.toInt() ?? safeLimit,
    );
  }

  @override
  Future<ChapterPages> getChapterPages(String chapterId) async {
    final response = await _client.apiDio.get<Map<String, Object?>>(
      '/at-home/server/$chapterId',
    );
    final json = response.data ?? const {};
    final baseUrl = json['baseUrl'] as String?;
    final chapter = json['chapter'] as Map<String, Object?>?;
    final hash = chapter?['hash'] as String?;
    if (baseUrl == null || chapter == null || hash == null) {
      throw const FormatException('Invalid at-home server payload.');
    }
    return ChapterPages(
      chapterId: chapterId,
      baseUrl: baseUrl,
      hash: hash,
      dataFiles: _stringList(chapter['data']),
      dataSaverFiles: _stringList(chapter['dataSaver']),
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  MangaSummary _mapManga(Map<String, Object?> raw) {
    final id = raw['id'] as String? ?? '';
    final attributes = raw['attributes'] as Map<String, Object?>? ?? const {};
    final relationships = (raw['relationships'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>();

    String? coverFile;
    final authors = <String>[];
    for (final rel in relationships) {
      final type = rel['type'] as String?;
      final relAttrs = rel['attributes'] as Map<String, Object?>?;
      if (type == 'cover_art') {
        coverFile = relAttrs?['fileName'] as String?;
      } else if (type == 'author' || type == 'artist') {
        final name = relAttrs?['name'] as String?;
        if (name != null && name.isNotEmpty && !authors.contains(name)) {
          authors.add(name);
        }
      }
    }

    final tags = (attributes['tags'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map((t) {
          final tagAttrs = t['attributes'] as Map<String, Object?>? ?? const {};
          return _pickLocalizedText(tagAttrs['name']);
        })
        .where((s) => s.isNotEmpty)
        .toList(growable: false);

    return MangaSummary(
      id: id,
      source: this.id,
      title: _pickLocalizedText(attributes['title']),
      coverFileName: coverFile,
      status: attributes['status'] as String? ?? 'unknown',
      contentRating: attributes['contentRating'] as String? ?? 'safe',
      year: (attributes['year'] as num?)?.toInt(),
      description: _pickLocalizedText(attributes['description']),
      tags: tags,
      authors: authors,
    );
  }

  ChapterSummary _mapChapter(String mangaId, Map<String, Object?> raw) {
    final attributes = raw['attributes'] as Map<String, Object?>? ?? const {};
    final relationships = (raw['relationships'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>();

    String? groupName;
    String? groupId;
    for (final rel in relationships) {
      if (rel['type'] == 'scanlation_group') {
        groupId = rel['id'] as String?;
        final relAttrs = rel['attributes'] as Map<String, Object?>?;
        groupName = relAttrs?['name'] as String?;
        break;
      }
    }

    final publishRaw = attributes['publishAt'] as String?;
    return ChapterSummary(
      id: raw['id'] as String? ?? '',
      mangaId: mangaId,
      language: attributes['translatedLanguage'] as String? ?? 'es-la',
      volume: attributes['volume'] as String?,
      chapterNumber: attributes['chapter'] as String?,
      title: attributes['title'] as String?,
      scanlationGroup: groupName,
      scanlationGroupId: groupId,
      externalUrl: attributes['externalUrl'] as String?,
      publishAt: publishRaw == null ? null : DateTime.tryParse(publishRaw),
      pagesCount: (attributes['pages'] as num?)?.toInt() ?? 0,
    );
  }

  String _pickLocalizedText(Object? field) {
    if (field is! Map) return '';
    for (final lang in ApiConstants.metadataLanguageFallback) {
      final value = field[lang];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    for (final value in field.values) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '';
  }

  List<String> _stringList(Object? value) {
    if (value is! List) return const [];
    return value.whereType<String>().toList(growable: false);
  }
}
