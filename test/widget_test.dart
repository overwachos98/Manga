import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vineta/app/app.dart';
import 'package:vineta/core/constants/app_constants.dart';
import 'package:vineta/features/favorites/favorites_view.dart';
import 'package:vineta/features/history/history_screen.dart';
import 'package:vineta/features/library/library_screen.dart';
import 'package:vineta/features/settings/settings_providers.dart';

void main() {
  testWidgets('VinetaApp renders es-419 shell with dark theme tokens', (
    tester,
  ) async {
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
        ],
        child: const VinetaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Viñeta'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Explorar'), findsOneWidget);
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(
      scaffold.backgroundColor ?? AppColors.background,
      AppColors.background,
    );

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
