import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/core_providers.dart';
import '../../data/providers/manga_provider.dart';
import '../settings/settings_providers.dart';

/// Cached MangaDex tag catalog (genres, themes, formats).
final mangaTagsProvider = FutureProvider<List<MangaTag>>((ref) {
  return ref.watch(mangaProvider).getTags();
});

/// Home feed: popular manga prioritizing user-configured languages.
final popularMangaProvider =
    FutureProvider.autoDispose<PagedResult<MangaSummary>>((ref) {
      final settings =
          ref.watch(appSettingsProvider).value ?? const AppSettingsState();
      return ref
          .watch(mangaProvider)
          .getPopularManga(
            limit: 16,
            languages: settings.chapterLanguages,
            contentRatings: settings.contentRatings,
          );
    });

/// Home feed: manga with the latest uploaded chapters.
final recentlyUpdatedMangaProvider =
    FutureProvider.autoDispose<PagedResult<MangaSummary>>((ref) {
      final settings =
          ref.watch(appSettingsProvider).value ?? const AppSettingsState();
      return ref
          .watch(mangaProvider)
          .getRecentlyUpdatedManga(
            limit: 16,
            languages: settings.chapterLanguages,
            contentRatings: settings.contentRatings,
          );
    });

/// Home feed: newly added titles.
final newMangaProvider = FutureProvider.autoDispose<PagedResult<MangaSummary>>((
  ref,
) {
  final settings =
      ref.watch(appSettingsProvider).value ?? const AppSettingsState();
  return ref
      .watch(mangaProvider)
      .getNewManga(
        limit: 16,
        languages: settings.chapterLanguages,
        contentRatings: settings.contentRatings,
      );
});

/// Home feed: recent chapters stream with scanlation group attribution.
final recentChaptersProvider =
    FutureProvider.autoDispose<PagedResult<RecentChapterUpdate>>((ref) {
      final settings =
          ref.watch(appSettingsProvider).value ?? const AppSettingsState();
      return ref
          .watch(mangaProvider)
          .getRecentChapters(
            languages: settings.chapterLanguages,
            contentRatings: settings.contentRatings,
          );
    });

/// Explore query state controller (search text, filters, sort, pagination).
class ExploreQueryController extends Notifier<MangaQuery> {
  @override
  MangaQuery build() {
    final settings =
        ref.read(appSettingsProvider).value ?? const AppSettingsState();
    return MangaQuery(
      languages: settings.chapterLanguages,
      contentRatings: settings.contentRatings,
    );
  }

  void update(MangaQuery next) => state = next;

  void setSearch(String text) {
    final trimmed = text.trim();
    state = state.copyWith(
      query: trimmed,
      clearQuery: trimmed.isEmpty,
      sort: trimmed.isEmpty ? MangaSort.followedCount : MangaSort.relevance,
      offset: 0,
    );
  }

  void setOffset(int offset) => state = state.copyWith(offset: offset);

  void reset() {
    final settings =
        ref.read(appSettingsProvider).value ?? const AppSettingsState();
    state = MangaQuery(
      languages: settings.chapterLanguages,
      contentRatings: settings.contentRatings,
    );
  }
}

final exploreQueryProvider =
    NotifierProvider<ExploreQueryController, MangaQuery>(
      ExploreQueryController.new,
    );

final exploreResultsProvider =
    FutureProvider.autoDispose<PagedResult<MangaSummary>>((ref) {
      final query = ref.watch(exploreQueryProvider);
      return ref.watch(mangaProvider).queryManga(query);
    });

/// Manga details, statistics, and chapter list providers.
final mangaDetailsProvider = FutureProvider.autoDispose
    .family<MangaSummary, String>((ref, mangaId) {
      return ref.watch(mangaProviderForIdProvider(mangaId)).getMangaDetails(mangaId);
    });

final mangaStatisticsProvider = FutureProvider.autoDispose
    .family<MangaStatistics, String>((ref, mangaId) {
      return ref
          .watch(mangaProviderForIdProvider(mangaId))
          .getMangaStatistics(mangaId);
    });

typedef ChapterFeedArgs = ({
  String mangaId,
  List<String> languages,
  bool descending,
  int offset,
});

final mangaFeedProvider = FutureProvider.autoDispose
    .family<PagedResult<ChapterSummary>, ChapterFeedArgs>((ref, args) {
      return ref
          .watch(mangaProviderForIdProvider(args.mangaId))
          .getMangaFeed(
            args.mangaId,
            languages: args.languages,
            descending: args.descending,
            offset: args.offset,
          );
    });

typedef AllChaptersArgs = ({
  String mangaId,
  String languagesKey,
  String ratingsKey,
  bool includeUnavailable,
});

/// Fetches complete, deduplicated, numerically sorted chapters across all pages.
final mangaAllChaptersProvider = FutureProvider.autoDispose
    .family<MangaChapterListResult, AllChaptersArgs>((ref, args) {
      final languages = args.languagesKey
          .split(',')
          .where((s) => s.isNotEmpty)
          .toList(growable: false);
      final ratings = args.ratingsKey
          .split(',')
          .where((s) => s.isNotEmpty)
          .toList(growable: false);
      return fetchAllMangaChapters(
        ref.watch(mangaProviderForIdProvider(args.mangaId)),
        args.mangaId,
        languages: languages,
        contentRatings: ratings,
        includeUnavailable: args.includeUnavailable,
        descending: true,
      );
    });

/// Resolves chapter page URLs with TTL caching via the owning source provider.
final chapterPagesProvider = FutureProvider.autoDispose
    .family<ChapterPages, String>((ref, chapterId) {
      return ref
          .watch(mangaProviderForIdProvider(chapterId))
          .getChapterPages(chapterId);
    });
