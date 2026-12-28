import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vineta/core/constants/app_constants.dart';
import 'package:vineta/core/database/app_database.dart';
import 'package:vineta/core/widgets/vineta_widgets.dart';
import 'package:vineta/data/providers/manga_provider.dart';
import 'package:vineta/features/catalog/catalog_providers.dart';
import 'package:vineta/features/downloads/downloads_screen.dart';
import 'package:vineta/features/favorites/favorites_view.dart';
import 'package:vineta/features/library/library_screen.dart';
import 'package:vineta/features/settings/settings_providers.dart';
import 'package:vineta/l10n/app_localizations.dart';

ChapterSummary _chapter(
  String id,
  String number, {
  bool isUnavailable = false,
}) {
  return ChapterSummary(
    id: id,
    mangaId: 'manga-1',
    language: 'es-la',
    chapterNumber: number,
    pagesCount: 10,
    isUnavailable: isUnavailable,
  );
}

void main() {
  test('calculateMangaReadingProgress counts unique available chapters', () {
    final ch1 = _chapter('ch-1', '1');
    final ch1Dup = _chapter('ch-1-dup', '1');
    final ch2 = _chapter('ch-2', '2');
    final ch3 = _chapter('ch-3', '3');
    final ch4 = _chapter('ch-4', '4');
    final unavail = _chapter('ch-5-unavail', '5', isUnavailable: true);

    final result = MangaChapterListResult(
      chapters: [ch1, ch2, ch3, ch4, unavail],
      availableChapters: [ch1, ch2, ch3, ch4],
      rawChapters: [ch1, ch1Dup, ch2, ch3, ch4, unavail],
      rawTotal: 6,
      unavailableCount: 1,
    );

    final progress = calculateMangaReadingProgress(
      {'ch-1-dup', 'ch-2', 'ch-5-unavail'},
      result,
    );
    expect(progress, isNotNull);
    expect(progress!.read, 2);
    expect(progress.total, 4);
    expect(progress.ratio, 0.5);
    expect(progress.percent, 50);

    final empty = calculateMangaReadingProgress(
      {'ch-1'},
      const MangaChapterListResult(
        chapters: [],
        availableChapters: [],
        rawTotal: 0,
        unavailableCount: 0,
      ),
    );
    expect(empty, isNull);
  });

  testWidgets(
    'LibraryScreen shows reading progress and offline-download distinction',
    (tester) async {
      final now = DateTime.utc(2026, 12, 28);
      final downloadedEntry = LibraryEntry(
        mangaId: 'manga-1',
        status: 'reading',
        isFavorite: false,
        addedAt: now,
        lastReadAt: now,
        lastChapterId: 'ch-2',
        unreadCount: 2,
      );
      final savedOnlyEntry = LibraryEntry(
        mangaId: 'manga-2',
        status: 'plan_to_read',
        isFavorite: false,
        addedAt: now.subtract(const Duration(minutes: 1)),
        lastReadAt: null,
        lastChapterId: null,
        unreadCount: 0,
      );
      final cachedChapters = [
        CachedChapter(
          chapterId: 'ch-1',
          mangaId: 'manga-1',
          quality: 'data',
          status: 'completed',
          downloadedPages: 10,
          totalPages: 10,
          bytesSize: 1024,
          errorMessage: null,
          createdAt: now,
          completedAt: now,
        ),
        CachedChapter(
          chapterId: 'ch-2',
          mangaId: 'manga-1',
          quality: 'data',
          status: 'completed',
          downloadedPages: 10,
          totalPages: 10,
          bytesSize: 1024,
          errorMessage: null,
          createdAt: now,
          completedAt: now,
        ),
        CachedChapter(
          chapterId: 'ch-3',
          mangaId: 'manga-2',
          quality: 'data',
          status: 'queued',
          downloadedPages: 0,
          totalPages: 10,
          bytesSize: 0,
          errorMessage: null,
          createdAt: now,
          completedAt: null,
        ),
      ];
      final chapters = MangaChapterListResult(
        chapters: [
          _chapter('ch-1', '1'),
          _chapter('ch-2', '2'),
          _chapter('ch-3', '3'),
          _chapter('ch-4', '4'),
        ],
        availableChapters: [
          _chapter('ch-1', '1'),
          _chapter('ch-2', '2'),
          _chapter('ch-3', '3'),
          _chapter('ch-4', '4'),
        ],
        rawTotal: 4,
        unavailableCount: 0,
      );
      const settings = AppSettingsState();
      final args1 = (
        mangaId: 'manga-1',
        languagesKey: settings.chapterLanguages.join(','),
        ratingsKey: settings.contentRatings.join(','),
        includeUnavailable: true,
      );
      final args2 = (
        mangaId: 'manga-2',
        languagesKey: settings.chapterLanguages.join(','),
        ratingsKey: settings.contentRatings.join(','),
        includeUnavailable: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            libraryEntriesProvider.overrideWith(
              (ref) => Stream.value([downloadedEntry, savedOnlyEntry]),
            ),
            favoritesProvider.overrideWith((ref) => Stream.value(const [])),
            cachedChaptersProvider.overrideWith(
              (ref) => Stream.value(cachedChapters),
            ),
            mangaTitleMapProvider.overrideWith(
              (ref) => Stream.value(const {
                'manga-1': 'Manga Progreso',
                'manga-2': 'Solo Guardado',
              }),
            ),
            completedChaptersByMangaProvider.overrideWith(
              (ref) => Stream.value(const {
                'manga-1': {'ch-1', 'ch-2'},
              }),
            ),
            appSettingsProvider.overrideWith(_StaticSettingsController.new),
            mangaAllChaptersProvider(args1).overrideWith((ref) async => chapters),
            mangaAllChaptersProvider(args2).overrideWith(
              (ref) async => const MangaChapterListResult(
                chapters: [],
                availableChapters: [],
                rawTotal: 0,
                unavailableCount: 0,
              ),
            ),
          ],
          child: const MaterialApp(
            locale: Locale.fromSubtags(languageCode: 'es', countryCode: '419'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: LibraryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Manga Progreso'), findsOneWidget);
      expect(find.textContaining('2/4 (50%)'), findsOneWidget);
      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, 0.5);

      expect(find.text('Solo Guardado'), findsOneWidget);
      expect(find.byIcon(Icons.offline_pin_rounded), findsOneWidget);
      expect(find.text('2 cap. descargados'), findsOneWidget);
    },
  );

  test('sortLibraryEntries supports all 4 sorting options', () {
    final t = DateTime.utc(2026, 12, 28);
    final entries = [
      LibraryEntry(
        mangaId: 'a',
        status: 'reading',
        isFavorite: false,
        addedAt: t.subtract(const Duration(days: 3)),
        lastReadAt: t.subtract(const Duration(hours: 2)),
        lastChapterId: 'c1',
        unreadCount: 0,
      ),
      LibraryEntry(
        mangaId: 'b',
        status: 'plan_to_read',
        isFavorite: false,
        addedAt: t,
        lastReadAt: null,
        lastChapterId: null,
        unreadCount: 0,
      ),
      LibraryEntry(
        mangaId: 'c',
        status: 'reading',
        isFavorite: false,
        addedAt: t.subtract(const Duration(days: 1)),
        lastReadAt: t.subtract(const Duration(hours: 1)),
        lastChapterId: 'c2',
        unreadCount: 0,
      ),
    ];
    const titles = {'a': 'zeta', 'b': 'Beta', 'c': 'alpha'};
    const progress = {'a': 0.25, 'c': 0.75};

    expect(
      sortLibraryEntries(
        entries,
        sort: LibrarySort.recentlyAdded,
        titles: titles,
        progressByManga: progress,
      ).map((e) => e.mangaId).toList(),
      ['b', 'c', 'a'],
    );
    expect(
      sortLibraryEntries(
        entries,
        sort: LibrarySort.title,
        titles: titles,
        progressByManga: progress,
      ).map((e) => e.mangaId).toList(),
      ['c', 'b', 'a'],
    );
    expect(
      sortLibraryEntries(
        entries,
        sort: LibrarySort.progress,
        titles: titles,
        progressByManga: progress,
      ).map((e) => e.mangaId).toList(),
      ['c', 'a', 'b'],
    );
    expect(
      sortLibraryEntries(
        entries,
        sort: LibrarySort.recentlyRead,
        titles: titles,
        progressByManga: progress,
      ).map((e) => e.mangaId).toList(),
      ['c', 'a', 'b'],
    );
  });

  testWidgets(
    'LibraryScreen sort menu reorders entries and preserves filters/offline',
    (tester) async {
      final now = DateTime.utc(2026, 12, 28);
      final e1 = LibraryEntry(
        mangaId: 'm1',
        status: 'reading',
        isFavorite: false,
        addedAt: now.subtract(const Duration(days: 2)),
        lastReadAt: now.subtract(const Duration(hours: 1)),
        lastChapterId: 'ch-1',
        unreadCount: 0,
      );
      final e2 = LibraryEntry(
        mangaId: 'm2',
        status: 'plan_to_read',
        isFavorite: false,
        addedAt: now,
        lastReadAt: null,
        lastChapterId: null,
        unreadCount: 0,
      );
      final e3 = LibraryEntry(
        mangaId: 'm3',
        status: 'reading',
        isFavorite: false,
        addedAt: now.subtract(const Duration(days: 1)),
        lastReadAt: now.subtract(const Duration(hours: 3)),
        lastChapterId: 'ch-2',
        unreadCount: 0,
      );
      final cachedChapters = [
        CachedChapter(
          chapterId: 'ch-1',
          mangaId: 'm1',
          quality: 'data',
          status: 'completed',
          downloadedPages: 10,
          totalPages: 10,
          bytesSize: 1024,
          errorMessage: null,
          createdAt: now,
          completedAt: now,
        ),
      ];
      final chapters = MangaChapterListResult(
        chapters: [_chapter('ch-1', '1'), _chapter('ch-2', '2')],
        availableChapters: [_chapter('ch-1', '1'), _chapter('ch-2', '2')],
        rawTotal: 2,
        unavailableCount: 0,
      );
      const settings = AppSettingsState();
      ({
        String mangaId,
        String languagesKey,
        String ratingsKey,
        bool includeUnavailable,
      }) args(String id) => (
        mangaId: id,
        languagesKey: settings.chapterLanguages.join(','),
        ratingsKey: settings.contentRatings.join(','),
        includeUnavailable: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            libraryEntriesProvider.overrideWith(
              (ref) => Stream.value([e1, e2, e3]),
            ),
            favoritesProvider.overrideWith((ref) => Stream.value(const [])),
            cachedChaptersProvider.overrideWith(
              (ref) => Stream.value(cachedChapters),
            ),
            mangaTitleMapProvider.overrideWith(
              (ref) => Stream.value(const {
                'm1': 'Zeta',
                'm2': 'Beta',
                'm3': 'Alpha',
              }),
            ),
            completedChaptersByMangaProvider.overrideWith(
              (ref) => Stream.value(const {
                'm1': {'ch-1', 'ch-2'},
                'm3': {'ch-1'},
              }),
            ),
            appSettingsProvider.overrideWith(_StaticSettingsController.new),
            mangaAllChaptersProvider(args('m1'))
                .overrideWith((ref) async => chapters),
            mangaAllChaptersProvider(args('m2')).overrideWith(
              (ref) async => const MangaChapterListResult(
                chapters: [],
                availableChapters: [],
                rawTotal: 0,
                unavailableCount: 0,
              ),
            ),
            mangaAllChaptersProvider(args('m3'))
                .overrideWith((ref) async => chapters),
          ],
          child: const MaterialApp(
            locale: Locale.fromSubtags(languageCode: 'es', countryCode: '419'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: LibraryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      List<String> order() => tester
          .widgetList<ListTile>(find.byType(ListTile))
          .map((t) => (t.title! as Text).data!)
          .toList();

      // Default: Recién agregado (m2, m3, m1)
      expect(order(), ['Beta', 'Alpha', 'Zeta']);
      expect(find.byIcon(Icons.offline_pin_rounded), findsOneWidget);

      Future<void> pickSort(String label) async {
        await tester.tap(find.byTooltip('Ordenar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await pickSort('Título (A–Z)');
      expect(order(), ['Alpha', 'Beta', 'Zeta']);

      await pickSort('Progreso de lectura');
      expect(order(), ['Zeta', 'Alpha', 'Beta']);

      await pickSort('Leído recientemente');
      expect(order(), ['Zeta', 'Alpha', 'Beta']);

      // Status filter & offline indicator preserved
      await tester.tap(find.widgetWithText(FilterChip, 'Leyendo'));
      await tester.pumpAndSettle();
      expect(order(), ['Zeta', 'Alpha']);
      expect(find.byIcon(Icons.offline_pin_rounded), findsOneWidget);

      // Search preserved
      await tester.enterText(find.byType(TextField), 'zet');
      await tester.pumpAndSettle();
      expect(order(), ['Zeta']);
    },
  );

  test('AppSettingsState persists libraryViewMode independently', () {
    final defaults = AppSettingsState.fromMap(const {});
    expect(defaults.libraryViewMode, 'list');
    expect(defaults.isLibraryGrid, isFalse);
    expect(defaults.homeViewMode, 'grid');

    final grid = AppSettingsState.fromMap(const {
      SettingsKeys.libraryViewMode: '"grid"',
      SettingsKeys.homeViewMode: '"list"',
    });
    expect(grid.libraryViewMode, 'grid');
    expect(grid.isLibraryGrid, isTrue);
    expect(grid.homeViewMode, 'list');
  });

  testWidgets(
    'LibraryScreen toggles 3-column grid and list preserving indicators/state',
    (tester) async {
      final now = DateTime.utc(2026, 12, 28);
      final e1 = LibraryEntry(
        mangaId: 'm1',
        status: 'reading',
        isFavorite: false,
        addedAt: now.subtract(const Duration(days: 1)),
        lastReadAt: now,
        lastChapterId: 'ch-1',
        unreadCount: 0,
      );
      final e2 = LibraryEntry(
        mangaId: 'm2',
        status: 'plan_to_read',
        isFavorite: false,
        addedAt: now,
        lastReadAt: null,
        lastChapterId: null,
        unreadCount: 0,
      );
      final cachedChapters = [
        CachedChapter(
          chapterId: 'ch-1',
          mangaId: 'm1',
          quality: 'data',
          status: 'completed',
          downloadedPages: 10,
          totalPages: 10,
          bytesSize: 1024,
          errorMessage: null,
          createdAt: now,
          completedAt: now,
        ),
      ];
      final chapters = MangaChapterListResult(
        chapters: [_chapter('ch-1', '1'), _chapter('ch-2', '2')],
        availableChapters: [_chapter('ch-1', '1'), _chapter('ch-2', '2')],
        rawTotal: 2,
        unavailableCount: 0,
      );
      const settings = AppSettingsState();
      ({
        String mangaId,
        String languagesKey,
        String ratingsKey,
        bool includeUnavailable,
      }) args(String id) => (
        mangaId: id,
        languagesKey: settings.chapterLanguages.join(','),
        ratingsKey: settings.contentRatings.join(','),
        includeUnavailable: true,
      );
      final savedModes = <String>[];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            libraryEntriesProvider.overrideWith(
              (ref) => Stream.value([e1, e2]),
            ),
            favoritesProvider.overrideWith((ref) => Stream.value(const [])),
            cachedChaptersProvider.overrideWith(
              (ref) => Stream.value(cachedChapters),
            ),
            mangaTitleMapProvider.overrideWith(
              (ref) => Stream.value(const {
                'm1': 'Zeta',
                'm2': 'Alpha',
              }),
            ),
            completedChaptersByMangaProvider.overrideWith(
              (ref) => Stream.value(const {
                'm1': {'ch-1'},
              }),
            ),
            appSettingsProvider.overrideWith(
              () => _MemorySettingsController(savedModes),
            ),
            mangaDetailsProvider('m1').overrideWith(
              (ref) async => const MangaSummary(
                id: 'm1',
                source: 'mangadex',
                title: 'Zeta',
              ),
            ),
            mangaDetailsProvider('m2').overrideWith(
              (ref) async => const MangaSummary(
                id: 'm2',
                source: 'mangadex',
                title: 'Alpha',
              ),
            ),
            mangaAllChaptersProvider(args('m1'))
                .overrideWith((ref) async => chapters),
            mangaAllChaptersProvider(args('m2')).overrideWith(
              (ref) async => const MangaChapterListResult(
                chapters: [],
                availableChapters: [],
                rawTotal: 0,
                unavailableCount: 0,
              ),
            ),
          ],
          child: const MaterialApp(
            locale: Locale.fromSubtags(languageCode: 'es', countryCode: '419'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: LibraryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default: compact list
      expect(find.byType(ListTile), findsNWidgets(2));
      expect(find.byType(GridView), findsNothing);

      // Switch to 3-column grid
      await tester.tap(find.byTooltip('Cuadrícula'));
      await tester.pumpAndSettle();

      expect(savedModes, ['grid']);
      final grid = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 3);
      expect(find.byType(VinetaMangaCard), findsNWidgets(2));
      expect(find.text('50%'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.offline_pin_rounded), findsOneWidget);

      // Sort (Título A–Z), status filter, and search work in grid view
      await tester.tap(find.byTooltip('Ordenar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Título (A–Z)'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<VinetaMangaCard>(find.byType(VinetaMangaCard))
            .map((c) => c.manga.title)
            .toList(),
        ['Alpha', 'Zeta'],
      );

      await tester.tap(find.widgetWithText(FilterChip, 'Leyendo'));
      await tester.pumpAndSettle();
      expect(find.byType(VinetaMangaCard), findsOneWidget);
      expect(find.byIcon(Icons.offline_pin_rounded), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zet');
      await tester.pumpAndSettle();
      expect(find.byType(VinetaMangaCard), findsOneWidget);

      // Switch back to list
      await tester.tap(find.byTooltip('Lista'));
      await tester.pumpAndSettle();
      expect(savedModes, ['grid', 'list']);
      expect(find.byType(GridView), findsNothing);
      expect(find.byType(ListTile), findsOneWidget);
      expect(find.byIcon(Icons.offline_pin_rounded), findsOneWidget);
    },
  );
}

class _StaticSettingsController extends AppSettingsController {
  @override
  Future<AppSettingsState> build() async => const AppSettingsState();
}

class _MemorySettingsController extends AppSettingsController {
  _MemorySettingsController(this.savedModes);

  final List<String> savedModes;

  @override
  Future<AppSettingsState> build() async => const AppSettingsState();

  @override
  Future<void> setLibraryViewMode(String mode) async {
    final normalized = mode == 'grid' ? 'grid' : 'list';
    savedModes.add(normalized);
    final current = state.value ?? const AppSettingsState();
    state = AsyncData(current.copyWith(libraryViewMode: normalized));
  }
}
