/// Provider-agnostic domain models for Viñeta.
class MangaSummary {
  const MangaSummary({
    required this.id,
    required this.source,
    required this.title,
    this.coverFileName,
    this.status = 'unknown',
    this.contentRating = 'safe',
    this.year,
    this.description = '',
    this.tags = const [],
    this.authors = const [],
  });

  final String id;
  final String source;
  final String title;
  final String? coverFileName;
  final String status;
  final String contentRating;
  final int? year;
  final String description;
  final List<String> tags;
  final List<String> authors;

  String? coverUrl({int size = 256}) {
    final file = coverFileName;
    if (file == null || file.isEmpty) return null;
    final suffix = size <= 256 ? '.256.jpg' : (size <= 512 ? '.512.jpg' : '');
    return 'https://uploads.mangadex.org/covers/$id/$file$suffix';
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

  bool get isExternal => externalUrl != null && externalUrl!.isNotEmpty;
}

class ChapterPages {
  const ChapterPages({
    required this.chapterId,
    required this.baseUrl,
    required this.hash,
    required this.dataFiles,
    required this.dataSaverFiles,
    required this.fetchedAt,
  });

  final String chapterId;
  final String baseUrl;
  final String hash;
  final List<String> dataFiles;
  final List<String> dataSaverFiles;
  final DateTime fetchedAt;

  List<String> urlsFor({required bool dataSaver}) {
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

  bool get hasMore => offset + items.length < total;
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

  Future<MangaSummary> getMangaDetails(String mangaId);

  Future<PagedResult<ChapterSummary>> getMangaFeed(
    String mangaId, {
    int limit = 100,
    int offset = 0,
    List<String> languages,
    bool descending = true,
  });

  Future<ChapterPages> getChapterPages(String chapterId);
}
