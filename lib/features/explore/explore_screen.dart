import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.exploreTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    enabled: false,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.textSecondary,
                      ),
                      hintText: l10n.exploreSearchHint,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                VinetaSurfaceCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  onTap: () {},
                  child: const Icon(
                    Icons.tune_rounded,
                    color: AppColors.textPrimary,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: VinetaEmptyState(
              icon: Icons.explore_outlined,
              title: l10n.exploreTitle,
              subtitle: l10n.exploreEmptySubtitle,
              badge: l10n.phaseBadge,
            ),
          ),
        ],
      ),
    );
  }
}
