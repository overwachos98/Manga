import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../favorites/favorites_view.dart';

final libraryEntriesProvider = StreamProvider.autoDispose<List<LibraryEntry>>((
  ref,
) {
  return ref.watch(appDatabaseProvider).watchLibrary();
});

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.libraryTitle),
          actions: [
            IconButton(
              tooltip: l10n.downloadsTitle,
              icon: const Icon(Icons.download_for_offline_outlined),
              onPressed: () => context.push('/downloads'),
            ),
            IconButton(
              tooltip: l10n.historyTitle,
              icon: const Icon(Icons.history_rounded),
              onPressed: () => context.push('/history'),
            ),
          ],
          bottom: TabBar(
            indicatorColor: AppColors.accent,
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.textSecondary,
            dividerColor: AppColors.border,
            tabs: [
              Tab(text: l10n.libraryTabAll),
              Tab(text: l10n.libraryTabFavorites),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AllLibraryTab(l10n: l10n),
            const FavoritesView(),
          ],
        ),
      ),
    );
  }
}

class _AllLibraryTab extends ConsumerWidget {
  const _AllLibraryTab({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(libraryEntriesProvider);
    final statusLabels = [
      l10n.libraryStatusReading,
      l10n.libraryStatusPlanToRead,
      l10n.libraryStatusCompleted,
      l10n.libraryStatusOnHold,
      l10n.libraryStatusDropped,
    ];

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            itemCount: statusLabels.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) => FilterChip(
              label: Text(statusLabels[index]),
              selected: index == 0,
              onSelected: (_) {},
            ),
          ),
        ),
        Expanded(
          child: entriesAsync.when(
            data: (items) {
              if (items.isEmpty) {
                return VinetaEmptyState(
                  icon: Icons.collections_bookmark_outlined,
                  title: l10n.libraryEmptyTitle,
                  subtitle: l10n.libraryEmptySubtitle,
                );
              }
              return ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final entry = items[index];
                  return ListTile(
                    title: Text(entry.mangaId),
                    subtitle: Text(entry.status),
                    trailing: entry.unreadCount > 0
                        ? Text('${entry.unreadCount}')
                        : null,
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
          ),
        ),
      ],
    );
  }
}
