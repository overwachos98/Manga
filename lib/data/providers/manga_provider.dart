import '../../core/constants/app_constants.dart';

/// Provider-agnostic domain models for Viñeta.
class MangaTag {
  const MangaTag({
    required this.id,
    required this.name,
    required this.group,
  });

  final String id;
  final String name;
  final String group;
}

class MangaStatistics {
  const MangaStatistics({
    required this.mangaId,
    this.ratingAverage,
    this.ratingBayesian,
    this.follows = 0,
  });

  final String mangaId;
  final double? ratingAverage;
  final double? ratingBayesian;
  final int follows;
}

enum MangaSort {
  followedCount('followedCount'),
  relevance('relevance'),
  latestUploadedChapter('latestUploadedChapter'),
  createdAt('createdAt'),
  updatedAt('updatedAt'),
  rating('rating'),
  year('year'),
  title('title');

  const MangaSort(this.apiKey);
  final String apiKey;
}

/// Search and filter parameters for catalog discovery (Explore/Home).
class MangaQuery {
  const MangaQuery({
    this.query,
    this.includedTags = const [],
    this.excludedTags = const [],
    this.statuses = const [],
    this.demographics = const [],
    this.contentRatings = ApiConstants.defaultContentRatings,
    this.languages = ApiConstants.defaultChapterLanguages,
    this.year,
    this.sort = MangaSort.followedCount,
    this.descending = true,
    this.limit = ApiConstants.defaultPageLimit,
    this.offset = 0,
  });

  final String? query;
  final List<String> includedTags;
  final List<String> excludedTags;
  final List<String> statuses;
  final List<String> demographics;
  final List<String> contentRatings;
  final List<String> languages;
  final int? year;
  final MangaSort sort;
  final bool descending;
  final int limit;
  final int offset;

  MangaQuery copyWith({
    String? query,
    bool clearQuery = false,
    List<String>? includedTags,
    List<String>? excludedTags,
    List<String>? statuses,
    List<String>? demographics,
    List<String>? contentRatings,
    List<String>? languages,
    int? year,
    bool clearYear = false,
    MangaSort? sort,
    bool? descending,
    int? limit,
    int? offset,
  }) {
    return MangaQuery(
      query: clearQuery ? null : (query ?? this.query),
      includedTags: includedTags ?? this.includedTags,
      excludedTags: excludedTags ?? this.excludedTags,
      statuses: statuses ?? this.statuses,
      demographics: demographics ?? this.demographics,
      contentRatings: contentRatings ?? this.contentRatings,
      languages: languages ?? this.languages,
      year: clearYear ? null : (year ?? this.year),
      sort: sort ?? this.sort,
      descending: descending ?? this.descending,
      limit: limit ?? this.limit,
      offset: offset ?? this.offset,
    );
  }
}

class MangaSummary {
  const MangaSummary({
    required this.id,
    required this.source,
    required this.title,
    this.altTitles = const [],
    this.coverFileName,
    this.coverImageUrl,
    this.status = 'unknown',
    this.contentRating = 'safe',
    this.demographic,
    this.year,
    this.description = '',
    this.tags = const [],
    this.authors = const [],
    this.lastChapter,
    this.updatedAt,
  });

  final String id;
  final String source;
  final String title;
  final List<String> altTitles;
  final String? coverFileName;
  final String? coverImageUrl;
  final String status;
  final String contentRating;
  final String? demographic;
  final int? year;
  final String description;
  final List<String> tags;
  final List<String> authors;
  final String? lastChapter;
  final DateTime? updatedAt;

  String? coverUrl({int size = 256}) {
    final resolved = coverImageUrl;
    if (resolved != null && resolved.isNotEmpty) return resolved;
    final file = coverFileName;
    if (source != 'mangadex' || file == null || file.isEmpty) return null;
    final suffix = size <= 256 ? '.256.jpg' : (size <= 512 ? '.512.jpg' : '');
    return '${ApiConstants.mangaDexUploadsUrl}/covers/$id/$file$suffix';
  }
}

class ChapterSummary {
  const ChapterSummary({
    required this.id,
    required this.mangaId,
    required this.language,
    this.volume,
    this.chapterNumber,
    this.title,
    this.scanlationGroup,
    this.scanlationGroupId,
    this.externalUrl,
    this.publishAt,
    this.pagesCount = 0,
    this.isUnavailable = false,
  });

  final String id;
  final String mangaId;
  final String language;
  final String? volume;
  final String? chapterNumber;
  final String? title;
  final String? scanlationGroup;
  final String? scanlationGroupId;
  final String? externalUrl;
  final DateTime? publishAt;
  final int pagesCount;
  final bool isUnavailable;

  bool get isExternal => externalUrl != null && externalUrl!.isNotEmpty;
}

class RecentChapterUpdate {
  const RecentChapterUpdate({
    required this.chapter,
    this.source = 'mangadex',
    this.mangaTitle,
    this.coverFileName,
    this.coverImageUrl,
  });

  final ChapterSummary chapter;
  final String source;
  final String? mangaTitle;
  final String? coverFileName;
  final String? coverImageUrl;

  String? coverUrl({int size = 256}) {
    final resolved = coverImageUrl;
    if (resolved != null && resolved.isNotEmpty) return resolved;
    final file = coverFileName;
    if (source != 'mangadex' || file == null || file.isEmpty) return null;
    final suffix = size <= 256 ? '.256.jpg' : (size <= 512 ? '.512.jpg' : '');
    return '${ApiConstants.mangaDexUploadsUrl}/covers/${chapter.mangaId}/$file$suffix';
  }
}

class ChapterPages {
  const ChapterPages({
    required this.chapterId,
    required this.baseUrl,
    required this.hash,
    required this.dataFiles,
    required this.dataSaverFiles,
    required this.fetchedAt,
    this.directUrls,
  });

  final String chapterId;
  final String baseUrl;
  final String hash;
  final List<String> dataFiles;
  final List<String> dataSaverFiles;
  final DateTime fetchedAt;

  /// Optional pre-resolved absolute page URLs for non-MangaDex sources.
  final List<String>? directUrls;

  bool isExpired({
    DateTime? now,
    Duration ttl = ApiConstants.atHomeBaseUrlTtl,
  }) {
    final current = (now ?? DateTime.now().toUtc());
    return current.difference(fetchedAt) >= ttl;
  }

  List<String> urlsFor({required bool dataSaver}) {
    final resolved = directUrls;
    if (resolved != null) return resolved;
    final quality = dataSaver ? 'data-saver' : 'data';
    final files = dataSaver ? dataSaverFiles : dataFiles;
    // Always treat baseUrl from /at-home/server/{id} as an opaque string as-is.
    final normalizedBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return [for (final file in files) '$normalizedBase/$quality/$hash/$file'];
  }
}

class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.total,
    required this.offset,
    required this.limit,
  });

  final List<T> items;
  final int total;
  final int offset;
  final int limit;

  bool get hasMore =>
      items.isNotEmpty &&
      offset + items.length < total &&
      offset + items.length < ApiConstants.maxOffsetPlusLimit;
}

/// Abstract manga source contract (ADR-007).
abstract interface class MangaProvider {
  String get id;

  Future<PagedResult<MangaSummary>> searchManga({
    String? query,
    int limit = 24,
    int offset = 0,
    List<String> languages,
    List<String> contentRatings,
  });

  Future<PagedResult<MangaSummary>> queryManga(MangaQuery query);

  Future<PagedResult<MangaSummary>> getPopularManga({
    int limit = 24,
    int offset = 0,
    List<String> languages,
    List<String> contentRatings,
  });

  Future<PagedResult<MangaSummary>> getRecentlyUpdatedManga({
    int limit = 24,
    int offset = 0,
    List<String> languages,
    List<String> contentRatings,
  });

  Future<PagedResult<MangaSummary>> getNewManga({
    int limit = 24,
    int offset = 0,
    List<String> languages,
    List<String> contentRatings,
  });

  Future<PagedResult<RecentChapterUpdate>> getRecentChapters({
    int limit = 24,
    int offset = 0,
    List<String> languages,
    List<String> contentRatings,
  });

  Future<List<MangaTag>> getTags();

  Future<MangaSummary> getMangaDetails(String mangaId);

  Future<MangaStatistics> getMangaStatistics(String mangaId);

  Future<PagedResult<ChapterSummary>> getMangaFeed(
    String mangaId, {
    int limit = 100,
    int offset = 0,
    List<String> languages,
    List<String> contentRatings,
    bool includeUnavailable = false,
    bool descending = true,
  });

  Future<ChapterPages> getChapterPages(
    String chapterId, {
    bool forceRefresh = false,
  });
}

/// Complete, deduplicated chapter feed result with unavailable count tracking.
class MangaChapterListResult {
  const MangaChapterListResult({
    required this.chapters,
    required this.availableChapters,
    required this.rawTotal,
    required this.unavailableCount,
    this.rawChapters = const [],
    this.wasCapped = false,
  });

  final List<ChapterSummary> chapters;
  final List<ChapterSummary> availableChapters;
  final List<ChapterSummary> rawChapters;
  final int rawTotal;
  final int unavailableCount;
  final bool wasCapped;
}

/// Resolves adjacent distinct available chapters, including when [currentChapterId]
/// belongs to a non-winning duplicate scanlation group.
({ChapterSummary? previous, ChapterSummary? next}) resolveChapterSiblings(
  MangaChapterListResult result,
  String currentChapterId,
) {
  final list = result.availableChapters;
  var idx = list.indexWhere((c) => c.id == currentChapterId);
  if (idx == -1) {
    ChapterSummary? current;
    for (final c in result.rawChapters) {
      if (c.id == currentChapterId) {
        current = c;
        break;
      }
    }
    final numVal = parseChapterNumber(current?.chapterNumber);
    if (numVal != null) {
      idx = list.indexWhere((c) => parseChapterNumber(c.chapterNumber) == numVal);
    }
  }
  if (idx == -1) return (previous: null, next: null);
  return (
    previous: idx > 0 ? list[idx - 1] : null,
    next: idx + 1 < list.length ? list[idx + 1] : null,
  );
}

/// Parses numeric chapter strings (e.g. `"12"`, `"12.5"`, `"001"`) for sorting.
double? parseChapterNumber(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  return double.tryParse(trimmed);
}

/// Deduplicates multi-group uploads for the same chapter number and sorts numerically.
///
/// Priority when picking the winner for a chapter number:
/// available > non-external > preferred language (`es-la → es → en`) > has pages > newest.
List<ChapterSummary> deduplicateAndSortChapters(
  Iterable<ChapterSummary> rawChapters, {
  List<String> preferredLanguages = ApiConstants.metadataLanguageFallback,
  bool descending = true,
}) {
  final langRank = <String, int>{
    for (var i = 0; i < preferredLanguages.length; i++) preferredLanguages[i]: i,
  };

  int rankLanguage(String lang) => langRank[lang] ?? preferredLanguages.length;

  bool isBetter(ChapterSummary candidate, ChapterSummary current) {
    if (candidate.isUnavailable != current.isUnavailable) {
      return !candidate.isUnavailable;
    }
    if (candidate.isExternal != current.isExternal) {
      return !candidate.isExternal;
    }
    final candLang = rankLanguage(candidate.language);
    final currLang = rankLanguage(current.language);
    if (candLang != currLang) {
      return candLang < currLang;
    }
    final candHasPages = candidate.pagesCount > 0;
    final currHasPages = current.pagesCount > 0;
    if (candHasPages != currHasPages) {
      return candHasPages;
    }
    final candDate = candidate.publishAt;
    final currDate = current.publishAt;
    if (candDate != null && currDate != null && candDate != currDate) {
      return candDate.isAfter(currDate);
    }
    if (candDate != null && currDate == null) return true;
    return false;
  }

  final byKey = <String, ChapterSummary>{};
  for (final chapter in rawChapters) {
    final parsed = parseChapterNumber(chapter.chapterNumber);
    final normalizedRaw = chapter.chapterNumber?.trim();
    final key = parsed != null
        ? 'n:$parsed'
        : (normalizedRaw != null && normalizedRaw.isNotEmpty)
        ? 's:${normalizedRaw.toLowerCase()}'
        : 'id:${chapter.id}';
    final existing = byKey[key];
    if (existing == null || isBetter(chapter, existing)) {
      byKey[key] = chapter;
    }
  }

  final sorted = byKey.values.toList(growable: false);
  sorted.sort((a, b) {
    final na = parseChapterNumber(a.chapterNumber);
    final nb = parseChapterNumber(b.chapterNumber);
    int cmp;
    if (na != null && nb != null) {
      cmp = na.compareTo(nb);
    } else if (na != null) {
      cmp = -1;
    } else if (nb != null) {
      cmp = 1;
    } else {
      cmp = (a.chapterNumber ?? '').compareTo(b.chapterNumber ?? '');
    }
    if (cmp == 0) {
      final da = a.publishAt;
      final db = b.publishAt;
      if (da != null && db != null) {
        cmp = da.compareTo(db);
      } else {
        cmp = a.id.compareTo(b.id);
      }
    }
    return descending ? -cmp : cmp;
  });

  return sorted;
}

/// Fetches every chapter page from [provider] up to `total` (or API 10,000 cap),
/// deduplicates scanlation groups, and sorts numerically.
Future<MangaChapterListResult> fetchAllMangaChapters(
  MangaProvider provider,
  String mangaId, {
  List<String> languages = ApiConstants.defaultChapterLanguages,
  List<String> contentRatings = ApiConstants.defaultContentRatings,
  bool includeUnavailable = true,
  bool descending = true,
  int pageSize = 500,
}) async {
  final safePageSize = pageSize.clamp(1, 500);
  final raw = <ChapterSummary>[];
  var offset = 0;
  var total = 0;
  var wasCapped = false;

  while (true) {
    final remainingCap = ApiConstants.maxOffsetPlusLimit - offset;
    if (remainingCap <= 0) {
      wasCapped = total > raw.length;
      break;
    }
    final batchLimit = safePageSize > remainingCap ? remainingCap : safePageSize;
    final page = await provider.getMangaFeed(
      mangaId,
      limit: batchLimit,
      offset: offset,
      languages: languages,
      contentRatings: contentRatings,
      includeUnavailable: includeUnavailable,
      descending: descending,
    );
    total = page.total;
    if (page.items.isEmpty) break;
    raw.addAll(page.items);
    offset += page.items.length;
    if (offset >= total) break;
    if (offset >= ApiConstants.maxOffsetPlusLimit) {
      wasCapped = total > raw.length;
      break;
    }
  }

  final preferred = <String>[
    ...ApiConstants.metadataLanguageFallback.where(languages.contains),
    ...languages.where((l) => !ApiConstants.metadataLanguageFallback.contains(l)),
  ];

  final deduplicated = deduplicateAndSortChapters(
    raw,
    preferredLanguages:
        preferred.isEmpty ? ApiConstants.metadataLanguageFallback : preferred,
    descending: descending,
  );
  final available = deduplicated
      .where((c) => !c.isUnavailable)
      .toList(growable: false);
  final unavailableCount =
      deduplicated.where((c) => c.isUnavailable).length;

  return MangaChapterListResult(
    chapters: deduplicated,
    availableChapters: available,
    rawChapters: List<ChapterSummary>.unmodifiable(raw),
    rawTotal: total,
    unavailableCount: unavailableCount,
    wasCapped: wasCapped,
  );
}
