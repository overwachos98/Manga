import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
          VinetaSectionHeader(title: l10n.homeContinueReading),
          const SizedBox(height: AppSpacing.md),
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
