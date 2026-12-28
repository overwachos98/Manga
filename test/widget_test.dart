import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vineta/app/app.dart';
import 'package:vineta/core/constants/app_constants.dart';
import 'package:vineta/core/database/app_database.dart';
import 'package:vineta/core/widgets/vineta_widgets.dart';
import 'package:vineta/data/providers/manga_provider.dart';
import 'package:vineta/features/catalog/catalog_providers.dart';
import 'package:vineta/features/favorites/favorites_view.dart';
import 'package:vineta/features/history/history_screen.dart';
import 'package:vineta/features/home/home_screen.dart';
import 'package:vineta/features/library/library_screen.dart';
import 'package:vineta/features/settings/settings_providers.dart';

void main() {
  testWidgets('VinetaApp renders es-419 shell with live catalog bindings', (
    tester,
  ) async {
    const samplePage = PagedResult<MangaSummary>(
      items: [
        MangaSummary(
          id: 'manga-1',
          source: 'mangadex',
          title: 'Manga de Prueba',
        ),
      ],
      total: 1,
      offset: 0,
      limit: 24,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryEntriesProvider.overrideWith((ref) => Stream.value(const [])),
          favoritesProvider.overrideWith((ref) => Stream.value(const [])),
          historyProvider.overrideWith((ref) => Stream.value(const [])),
          latestProgressByMangaProvider.overrideWith(
            (ref) => Stream.value(const <String, ReadingProgressData>{}),
          ),
          mangaTitleMapProvider.overrideWith(
            (ref) => Stream.value(const <String, String>{}),
          ),
          tempCacheSizeBytesProvider.overrideWith((ref) async => 0),
          appSettingsProvider.overrideWith(_StaticSettingsController.new),
          popularMangaProvider.overrideWith((ref) async => samplePage),
          recentlyUpdatedMangaProvider.overrideWith((ref) async => samplePage),
          newMangaProvider.overrideWith((ref) async => samplePage),
          exploreResultsProvider.overrideWith((ref) async => samplePage),
          mangaTagsProvider.overrideWith((ref) async => const []),
        ],
        child: const VinetaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('YOMIKA'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Explorar'), findsAtLeastNWidgets(1));
    expect(find.text('Colección'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.text('Continuar leyendo'), findsOneWidget);
    expect(find.text('Actualizados recientemente'), findsNothing);
    expect(find.text('Populares'), findsNothing);
    expect(
      find.text('El catálogo de MangaDex se conectará en la Fase 3.'),
      findsNothing,
    );
    expect(find.text('Base Fase 2'), findsNothing);
    expect(find.text('Manga de Prueba'), findsAtLeastNWidgets(1));

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(
      scaffold.backgroundColor ?? AppColors.background,
      AppColors.background,
    );

    // Navigate to Explorar and verify Popular + Recently Updated moved here
    await tester.tap(find.byIcon(Icons.explore_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).enabled,
      isNot(false),
    );
    expect(find.text('Actualizados recientemente'), findsOneWidget);
    expect(find.text('Populares'), findsOneWidget);
    expect(find.text('Manga de Prueba'), findsAtLeastNWidgets(1));
    expect(find.text('Base Fase 2'), findsNothing);

    // Navigate to Colección -> Favoritos tab
    await tester.tap(find.text('Colección'));
    await tester.pumpAndSettle();
    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.text('Tu colección está vacía'), findsOneWidget);

    // Navigate to Ajustes -> Acerca de YOMIKA
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Acerca de YOMIKA'), 200);
    await tester.tap(find.text('Acerca de YOMIKA'));
    await tester.pumpAndSettle();
    expect(find.text('Atribución y derechos de autor'), findsOneWidget);
  });

  testWidgets('Home displays favorites first with Grid/List toggle and progress', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final now = DateTime.utc(2026, 12, 28);
    final favEntry = LibraryEntry(
      mangaId: 'fav-1',
      status: 'reading',
      isFavorite: true,
      addedAt: now,
      lastReadAt: now,
      lastChapterId: 'ch-1',
      unreadCount: 0,
    );
    final progress = ReadingProgressData(
      chapterId: 'ch-1',
      mangaId: 'fav-1',
      pageIndex: 2,
      totalPages: 10,
      scrollOffset: 0,
      isCompleted: false,
      updatedAt: now,
    );
    const emptyPage = PagedResult<MangaSummary>(
      items: [],
      total: 0,
      offset: 0,
      limit: 16,
    );
    final savedModes = <String>[];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          favoritesProvider.overrideWith((ref) => Stream.value([favEntry])),
          historyProvider.overrideWith((ref) => Stream.value(const [])),
          latestProgressByMangaProvider.overrideWith(
            (ref) => Stream.value({'fav-1': progress}),
          ),
          mangaTitleMapProvider.overrideWith(
            (ref) => Stream.value(const {'fav-1': 'Mi Favorito'}),
          ),
          mangaDetailsProvider('fav-1').overrideWith(
            (ref) async => const MangaSummary(
              id: 'fav-1',
              source: 'mangadex',
              title: 'Mi Favorito',
            ),
          ),
          newMangaProvider.overrideWith((ref) async => emptyPage),
          appSettingsProvider.overrideWith(
            () => _RecordingSettingsController(savedModes),
          ),
        ],
        child: const VinetaApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Favorites appears above Continue Reading
    final favY = tester.getTopLeft(find.text('Favoritos')).dy;
    final continueY = tester.getTopLeft(find.text('Continuar leyendo')).dy;
    expect(favY, lessThan(continueY));

    // Default Grid mode renders cover card with title
    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(VinetaCoverImage), findsOneWidget);
    expect(find.text('Mi Favorito'), findsOneWidget);

    // Toggle to List mode shows cover + title + reading progress
    await tester.tap(find.byIcon(Icons.view_list_rounded));
    await tester.pumpAndSettle();

    expect(savedModes, ['list']);
    expect(find.byType(GridView), findsNothing);
    expect(find.byType(VinetaCoverImage), findsOneWidget);
    expect(find.text('Mi Favorito'), findsOneWidget);
    expect(find.text('Página 3 / 10'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    // AppSettingsState decodes persisted home.view_mode
    expect(
      AppSettingsState.fromMap({SettingsKeys.homeViewMode: '"list"'}).isHomeGrid,
      isFalse,
    );
    expect(
      AppSettingsState.fromMap({SettingsKeys.homeViewMode: '"grid"'}).isHomeGrid,
      isTrue,
    );
  });
}

class _StaticSettingsController extends AppSettingsController {
  @override
  Future<AppSettingsState> build() async => const AppSettingsState();
}

class _RecordingSettingsController extends AppSettingsController {
  _RecordingSettingsController(this.savedModes);

  final List<String> savedModes;

  @override
  Future<AppSettingsState> build() async => const AppSettingsState();

  @override
  Future<void> setHomeViewMode(String mode) async {
    savedModes.add(mode);
    final current = state.value ?? const AppSettingsState();
    state = AsyncData(current.copyWith(homeViewMode: mode));
  }
}
