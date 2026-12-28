import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../history/history_screen.dart';
import '../library/library_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final historyAsync = ref.watch(historyProvider);
    final titles =
        ref.watch(mangaTitleMapProvider).value ?? const <String, String>{};
    final latest = historyAsync.value?.firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            tooltip: l10n.homeHistoryTooltip,
            icon: const Icon(Icons.history_rounded),
            onPressed: () => context.push('/history'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          VinetaSectionHeader(
            title: l10n.homeContinueReading,
            trailing: latest != null
                ? TextButton(
                    onPressed: () => context.push('/history'),
                    child: Text(l10n.historyTitle),
                  )
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          if (latest != null)
            VinetaSurfaceCard(
              onTap: () => context.push(
                '/reader/${latest.chapterId}?mangaId=${latest.mangaId}&startPage=${latest.pageIndex}',
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titles[latest.mangaId] ?? latest.mangaId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Página ${latest.pageIndex + 1}${latest.totalPages > 0 ? ' / ${latest.totalPages}' : ''}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            )
          else
            VinetaSurfaceCard(
              child: VinetaEmptyState(
                icon: Icons.auto_stories_outlined,
                title: l10n.homeEmptyTitle,
                subtitle: l10n.homeEmptySubtitle,
                badge: l10n.phaseBadge,
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          VinetaSectionHeader(title: l10n.homeRecentUpdates),
          const SizedBox(height: AppSpacing.md),
          _PlaceholderRowCard(
            icon: Icons.schedule_rounded,
            label: l10n.homeRecentUpdates,
          ),
          const SizedBox(height: AppSpacing.xl),
          VinetaSectionHeader(title: l10n.homePopular),
          const SizedBox(height: AppSpacing.md),
          _PlaceholderRowCard(
            icon: Icons.local_fire_department_outlined,
            label: l10n.homePopular,
          ),
          const SizedBox(height: AppSpacing.xl),
          VinetaSectionHeader(title: l10n.homeNewTitles),
          const SizedBox(height: AppSpacing.md),
          _PlaceholderRowCard(
            icon: Icons.new_releases_outlined,
            label: l10n.homeNewTitles,
          ),
        ],
      ),
    );
  }
}

class _PlaceholderRowCard extends StatelessWidget {
  const _PlaceholderRowCard({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return VinetaSurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
