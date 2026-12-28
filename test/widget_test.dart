import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vineta/app/app.dart';
import 'package:vineta/core/constants/app_constants.dart';
import 'package:vineta/data/providers/manga_provider.dart';
import 'package:vineta/features/catalog/catalog_providers.dart';
import 'package:vineta/features/favorites/favorites_view.dart';
import 'package:vineta/features/history/history_screen.dart';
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

    expect(find.text('Viñeta'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Explorar'), findsAtLeastNWidgets(1));
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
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

    // Navigate to Explorar and verify real catalog grid + enabled search
    await tester.tap(find.byIcon(Icons.explore_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).enabled,
      isNot(false),
    );
    expect(find.text('Manga de Prueba'), findsOneWidget);
    expect(find.text('Base Fase 2'), findsNothing);

    // Navigate to Biblioteca -> Favoritos tab
    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();
    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.text('Tu biblioteca está vacía'), findsOneWidget);

    // Navigate to Ajustes -> Acerca de Viñeta
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Acerca de Viñeta'), 200);
    await tester.tap(find.text('Acerca de Viñeta'));
    await tester.pumpAndSettle();
    expect(find.text('Atribución y derechos de autor'), findsOneWidget);
  });
}

class _StaticSettingsController extends AppSettingsController {
  @override
  Future<AppSettingsState> build() async => const AppSettingsState();
}
