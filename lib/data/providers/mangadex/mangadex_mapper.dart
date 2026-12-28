import '../../../core/constants/app_constants.dart';
import '../manga_provider.dart';

/// Pure JSON → domain mapper for MangaDex v5.13.1 responses.
///
/// Prioritizes Spanish Latin American (`es-la`) → Spanish (`es`) → English (`en`)
/// before falling back to the first available string.
class MangaDexMapper {
  const MangaDexMapper({this.sourceId = 'mangadex'});

  final String sourceId;

  MangaSummary mapManga(Map<String, Object?> raw) {
    final id = raw['id'] as String? ?? '';
    final attributes = raw['attributes'] as Map<String, Object?>? ?? const {};
    final relationships = _maps(raw['relationships']);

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

    final tags = _maps(attributes['tags'])
        .map((t) => pickLocalizedText((t['attributes'] as Map?)?['name']))
        .where((s) => s.isNotEmpty)
        .toList(growable: false);

    final primaryTitle = pickLocalizedText(attributes['title']);
    final altTitles = mapAltTitles(
      attributes['altTitles'],
      exclude: primaryTitle,
    );
    final updatedRaw = attributes['updatedAt'] as String?;

    return MangaSummary(
      id: id,
      source: sourceId,
      title: primaryTitle,
      altTitles: altTitles,
      coverFileName: coverFile,
      status: attributes['status'] as String? ?? 'unknown',
      contentRating: attributes['contentRating'] as String? ?? 'safe',
      demographic: attributes['publicationDemographic'] as String?,
      year: (attributes['year'] as num?)?.toInt(),
      description: pickLocalizedText(attributes['description']),
      tags: tags,
      authors: authors,
      lastChapter: attributes['lastChapter'] as String?,
      updatedAt: updatedRaw == null ? null : DateTime.tryParse(updatedRaw),
    );
  }

  MangaTag mapTag(Map<String, Object?> raw) {
    final attributes = raw['attributes'] as Map<String, Object?>? ?? const {};
    return MangaTag(
      id: raw['id'] as String? ?? '',
      name: pickLocalizedText(attributes['name']),
      group: attributes['group'] as String? ?? 'genre',
    );
  }

  MangaStatistics mapStatistics(String mangaId, Map<String, Object?> json) {
    final statsMap = json['statistics'] as Map?;
    final entry = statsMap?[mangaId] as Map?;
    final rating = entry?['rating'] as Map?;
    return MangaStatistics(
      mangaId: mangaId,
      ratingAverage: (rating?['average'] as num?)?.toDouble(),
      ratingBayesian: (rating?['bayesian'] as num?)?.toDouble(),
      follows: (entry?['follows'] as num?)?.toInt() ?? 0,
    );
  }

  ChapterSummary mapChapter(Map<String, Object?> raw, {String? mangaId}) {
    final attributes = raw['attributes'] as Map<String, Object?>? ?? const {};
    final relationships = _maps(raw['relationships']);

    String? resolvedMangaId = mangaId;
    String? groupName;
    String? groupId;
    for (final rel in relationships) {
      final type = rel['type'] as String?;
      if (type == 'scanlation_group' && groupId == null) {
        groupId = rel['id'] as String?;
        groupName = (rel['attributes'] as Map?)?['name'] as String?;
      } else if (type == 'manga' && resolvedMangaId == null) {
        resolvedMangaId = rel['id'] as String?;
      }
    }

    final publishRaw = attributes['publishAt'] as String?;
    return ChapterSummary(
      id: raw['id'] as String? ?? '',
      mangaId: resolvedMangaId ?? '',
      language: attributes['translatedLanguage'] as String? ?? 'unknown',
      volume: attributes['volume'] as String?,
      chapterNumber: attributes['chapter'] as String?,
      title: attributes['title'] as String?,
      scanlationGroup: groupName,
      scanlationGroupId: groupId,
      externalUrl: attributes['externalUrl'] as String?,
      publishAt: publishRaw == null ? null : DateTime.tryParse(publishRaw),
      pagesCount: (attributes['pages'] as num?)?.toInt() ?? 0,
      isUnavailable: attributes['isUnavailable'] == true,
    );
  }

  RecentChapterUpdate mapRecentChapter(Map<String, Object?> raw) {
    final chapter = mapChapter(raw);
    String? mangaTitle;
    String? coverFileName;
    for (final rel in _maps(raw['relationships'])) {
      if (rel['type'] == 'manga') {
        final attrs = rel['attributes'] as Map<String, Object?>?;
        if (attrs != null) {
          mangaTitle = pickLocalizedText(attrs['title']);
          for (final subRel in _maps(attrs['relationships'])) {
            if (subRel['type'] == 'cover_art') {
              coverFileName =
                  (subRel['attributes'] as Map?)?['fileName'] as String?;
            }
          }
        }
      } else if (rel['type'] == 'cover_art' && coverFileName == null) {
        coverFileName = (rel['attributes'] as Map?)?['fileName'] as String?;
      }
    }
    return RecentChapterUpdate(
      chapter: chapter,
      mangaTitle: (mangaTitle == null || mangaTitle.isEmpty) ? null : mangaTitle,
      coverFileName: coverFileName,
    );
  }

  ChapterPages mapChapterPages(
    String chapterId,
    Map<String, Object?> json, {
    DateTime? fetchedAt,
  }) {
    final baseUrl = json['baseUrl'] as String?;
    final chapter = json['chapter'] as Map<String, Object?>?;
    final hash = chapter?['hash'] as String?;
    if (baseUrl == null || baseUrl.isEmpty || chapter == null || hash == null) {
      throw const FormatException('Invalid at-home server payload.');
    }
    return ChapterPages(
      chapterId: chapterId,
      baseUrl: baseUrl,
      hash: hash,
      dataFiles: _strings(chapter['data']),
      dataSaverFiles: _strings(chapter['dataSaver']),
      fetchedAt: fetchedAt ?? DateTime.now().toUtc(),
    );
  }

  /// Picks localized text with priority: `es-la` → `es` → `en` → first non-empty.
  String pickLocalizedText(Object? field) {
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

  /// Extracts unique alternative titles prioritized by `es-la` → `es` → `en`.
  List<String> mapAltTitles(Object? field, {String? exclude}) {
    if (field is! List) return const [];
    final preferred = <String>[];
    final others = <String>[];
    final seen = <String>{
      if (exclude != null && exclude.isNotEmpty) exclude.toLowerCase(),
    };

    for (final item in field) {
      if (item is! Map) continue;
      for (final lang in ApiConstants.metadataLanguageFallback) {
        final value = item[lang];
        if (value is String && value.trim().isNotEmpty) {
          final clean = value.trim();
          if (seen.add(clean.toLowerCase())) preferred.add(clean);
        }
      }
      for (final value in item.values) {
        if (value is String && value.trim().isNotEmpty) {
          final clean = value.trim();
          if (seen.add(clean.toLowerCase())) others.add(clean);
        }
      }
    }
    return [...preferred, ...others];
  }

  /// Orders chapter language codes according to `es-la` → `es` → `en`.
  List<String> prioritizeLanguages(Iterable<String> languages) {
    final unique = languages.toSet();
    final ordered = <String>[];
    for (final lang in ApiConstants.metadataLanguageFallback) {
      if (unique.remove(lang)) ordered.add(lang);
    }
    ordered.addAll(unique);
    return ordered;
  }

  Iterable<Map<String, Object?>> _maps(Object? value) {
    if (value is! List) return const [];
    return value.whereType<Map<String, Object?>>();
  }

  List<String> _strings(Object? value) {
    if (value is! List) return const [];
    return value.whereType<String>().toList(growable: false);
  }
}
