import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../library/library_screen.dart';

final historyProvider = StreamProvider.autoDispose<List<ReadingHistoryData>>((
  ref,
) {
  return ref.watch(appDatabaseProvider).watchHistory();
});

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  String _groupLabel(DateTime utcTime) {
    final local = utcTime.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final entryDay = DateTime(local.year, local.month, local.day);
    final diff = today.difference(entryDay).inDays;
    if (diff <= 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    return 'Anteriores';
  }

  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Limpiar historial'),
        content: const Text('Se eliminarán todas las entradas del historial local.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.historyClear),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(appDatabaseProvider).clearHistory();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final historyAsync = ref.watch(historyProvider);
    final titles =
        ref.watch(mangaTitleMapProvider).value ?? const <String, String>{};

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.historyTitle),
        actions: [
          if ((historyAsync.value ?? const []).isNotEmpty)
            TextButton(
              onPressed: () => _confirmClearAll(context, ref),
              child: Text(l10n.historyClear),
            ),
        ],
      ),
      body: historyAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return VinetaEmptyState(
              icon: Icons.history_rounded,
              title: l10n.historyEmptyTitle,
              subtitle: l10n.historyEmptySubtitle,
            );
          }

          final grouped = <String, List<ReadingHistoryData>>{};
          for (final entry in items) {
            final label = _groupLabel(entry.readAt);
            grouped.putIfAbsent(label, () => []).add(entry);
          }

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              for (final group in grouped.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.xs,
                    bottom: AppSpacing.sm,
                    top: AppSpacing.xs,
                  ),
                  child: Text(
                    group.key.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                for (final entry in group.value) ...[
                  _HistoryTile(
                    entry: entry,
                    title: titles[entry.mangaId] ?? entry.mangaId,
                    onOpen: () => context.push(
                      '/reader/${entry.chapterId}?mangaId=${entry.mangaId}&startPage=${entry.pageIndex}',
                    ),
                    onDelete: () => ref
                        .read(appDatabaseProvider)
                        .deleteHistoryEntry(entry.id),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => VinetaEmptyState(
          icon: Icons.error_outline_rounded,
          title: l10n.errorGeneric,
          subtitle: '$err',
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.entry,
    required this.title,
    required this.onOpen,
    required this.onDelete,
  });

  final ReadingHistoryData entry;
  final String title;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ratio = entry.totalPages > 0
        ? ((entry.pageIndex + 1) / entry.totalPages).clamp(0.0, 1.0)
        : 0.0;
    return VinetaSurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.menu_book_outlined,
                color: AppColors.accent,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Cap. ${entry.chapterId} · Página ${entry.pageIndex + 1}/${entry.totalPages > 0 ? entry.totalPages : '?'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Eliminar',
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 3,
              backgroundColor: AppColors.border,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}
