import 'package:flutter_test/flutter_test.dart';
import 'package:vineta/core/constants/app_constants.dart';
import 'package:vineta/data/providers/manga_provider.dart';
import 'package:vineta/data/providers/mangadex/mangadex_mapper.dart';

class _FakePagedProvider implements MangaProvider {
  _FakePagedProvider(this.allItems);

  final List<ChapterSummary> allItems;
  final List<({int offset, int limit, List<String> languages, List<String> ratings, bool includeUnavailable})> calls = [];

  @override
  String get id => 'fake';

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
    calls.add((
      offset: offset,
      limit: limit,
      languages: languages,
      ratings: contentRatings,
      includeUnavailable: includeUnavailable,
    ));
    final slice = allItems.skip(offset).take(limit).toList(growable: false);
    return PagedResult(
      items: slice,
      total: allItems.length,
      offset: offset,
      limit: limit,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ChapterSummary _ch(
  String id,
  String? num, {
  String lang = 'es-la',
  String? group = 'G1',
  String? externalUrl,
  int pages = 10,
  bool unavailable = false,
  DateTime? publishAt,
}) => ChapterSummary(
  id: id,
  mangaId: 'm1',
  language: lang,
  chapterNumber: num,
  scanlationGroup: group,
  externalUrl: externalUrl,
  pagesCount: pages,
  isUnavailable: unavailable,
  publishAt: publishAt,
);

void main() {
  test('MangaDexMapper maps isUnavailable and unknown language fallback', () {
    const mapper = MangaDexMapper();
    final mapped = mapper.mapChapter({
      'id': 'c1',
      'attributes': {
        'chapter': '12',
        'isUnavailable': true,
        'pages': 0,
      },
      'relationships': [
        {'type': 'manga', 'id': 'm1'},
      ],
    });
    expect(mapped.isUnavailable, isTrue);
    expect(mapped.language, 'unknown');
    expect(mapped.chapterNumber, '12');
  });

  test('deduplicateAndSortChapters prioritizes available > es-la > es and sorts numerically', () {
    final chapters = [
      _ch('c10-es', '10', lang: 'es', group: 'ES'),
      _ch('c10-la', '10', lang: 'es-la', group: 'LA'),
      _ch('c2-unavail', '2', lang: 'es-la', unavailable: true, pages: 0),
      _ch('c2-es', '2', lang: 'es', group: 'ES2'),
      _ch('c1-ext', '1', lang: 'es-la', externalUrl: 'https://example.com'),
      _ch('c1-int', '1', lang: 'es', group: 'Internal'),
      _ch('c12.5', '12.5', lang: 'es-la'),
      _ch('c3-unavail', '3', lang: 'es-la', unavailable: true, pages: 0),
    ];

    final asc = deduplicateAndSortChapters(chapters, descending: false);
    expect(asc.map((c) => c.id).toList(), [
      'c1-int',
      'c2-es',
      'c3-unavail',
      'c10-la',
      'c12.5',
    ]);

    final desc = deduplicateAndSortChapters(chapters, descending: true);
    expect(desc.map((c) => c.chapterNumber).toList(), ['12.5', '10', '3', '2', '1']);
  });

  test('fetchAllMangaChapters paginates completely and resolves siblings across duplicates', () async {
    final items = [
      _ch('c1-a', '1', lang: 'es-la'),
      _ch('c1-b', '1', lang: 'es'),
      _ch('c2-a', '2', lang: 'es-la'),
      _ch('c3-unavail', '3', lang: 'es-la', unavailable: true, pages: 0),
      _ch('c10-a', '10', lang: 'es'),
    ];
    final fake = _FakePagedProvider(items);

    final result = await fetchAllMangaChapters(
      fake,
      'm1',
      languages: const ['es-la', 'es'],
      contentRatings: const ['safe', 'suggestive'],
      includeUnavailable: true,
      descending: false,
      pageSize: 2,
    );

    expect(fake.calls.map((c) => c.offset).toList(), [0, 2, 4]);
    expect(fake.calls.first.includeUnavailable, isTrue);
    expect(fake.calls.first.ratings, ['safe', 'suggestive']);
    expect(result.rawTotal, 5);
    expect(result.unavailableCount, 1);
    expect(result.availableChapters.map((c) => c.id).toList(), ['c1-a', 'c2-a', 'c10-a']);

    // Opening duplicate c1-b still navigates cleanly to c2-a (skipping c1-a)
    final fromDup = resolveChapterSiblings(result, 'c1-b');
    expect(fromDup.previous, isNull);
    expect(fromDup.next?.id, 'c2-a');

    // Middle chapter skips unavailable chapter 3 and lands on 10
    final fromTwo = resolveChapterSiblings(result, 'c2-a');
    expect(fromTwo.previous?.id, 'c1-a');
    expect(fromTwo.next?.id, 'c10-a');
  });
}
