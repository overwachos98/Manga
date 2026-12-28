import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vineta/core/database/app_database.dart';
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
}

class _StaticSettingsController extends AppSettingsController {
  @override
  Future<AppSettingsState> build() async => const AppSettingsState();
}
