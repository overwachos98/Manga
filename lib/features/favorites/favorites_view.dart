import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';

final favoritesProvider = StreamProvider.autoDispose<List<LibraryEntry>>((ref) {
  return ref.watch(appDatabaseProvider).watchLibrary(favoritesOnly: true);
});

/// Dedicated Favorites view backed by Drift `library_entries.is_favorite`.
class FavoritesView extends ConsumerWidget {
  const FavoritesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final favoritesAsync = ref.watch(favoritesProvider);

    return favoritesAsync.when(
      data: (items) {
        if (items.isEmpty) {
          return VinetaEmptyState(
            icon: Icons.favorite_border_rounded,
            title: l10n.favoritesEmptyTitle,
            subtitle: l10n.favoritesEmptySubtitle,
          );
        }
        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (context, index) {
            final entry = items[index];
            return ListTile(
              leading: const Icon(Icons.favorite_rounded),
              title: Text(entry.mangaId),
              subtitle: Text(entry.status),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => VinetaEmptyState(
        icon: Icons.error_outline_rounded,
        title: l10n.errorGeneric,
        subtitle: '$err',
      ),
    );
  }
}
