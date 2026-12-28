import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../library/library_screen.dart';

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
    final titles =
        ref.watch(mangaTitleMapProvider).value ?? const <String, String>{};

    return favoritesAsync.when(
      data: (items) {
        if (items.isEmpty) {
          return VinetaEmptyState(
            icon: Icons.favorite_border_rounded,
            title: l10n.favoritesEmptyTitle,
            subtitle: l10n.favoritesEmptySubtitle,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final entry = items[index];
            final title = titles[entry.mangaId] ?? entry.mangaId;
            return VinetaSurfaceCard(
              padding: EdgeInsets.zero,
              onTap: () => context.push('/manga/${entry.mangaId}'),
              child: ListTile(
                leading: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.accent,
                ),
                title: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(_labelFor(l10n, entry.status)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (entry.lastChapterId != null)
                      IconButton(
                        tooltip: l10n.mangaDetailsResume,
                        icon: const Icon(
                          Icons.play_arrow_rounded,
                          color: AppColors.accent,
                        ),
                        onPressed: () => context.push(
                          '/reader/${entry.lastChapterId}?mangaId=${entry.mangaId}',
                        ),
                      ),
                    IconButton(
                      tooltip: 'Quitar de favoritos',
                      icon: const Icon(Icons.heart_broken_outlined),
                      onPressed: () => ref
                          .read(appDatabaseProvider)
                          .toggleFavorite(entry.mangaId),
                    ),
                  ],
                ),
              ),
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

  String _labelFor(AppLocalizations l10n, String status) {
    return switch (status) {
      'reading' => l10n.libraryStatusReading,
      'plan_to_read' => l10n.libraryStatusPlanToRead,
      'completed' => l10n.libraryStatusCompleted,
      'on_hold' => l10n.libraryStatusOnHold,
      'dropped' => l10n.libraryStatusDropped,
      _ => status,
    };
  }
}
