import 'package:material_ui/material_ui.dart';

import '../../data/providers/manga_provider.dart';
import '../../data/providers/manhwaweb/manhwaweb_provider.dart';
import '../../l10n/app_localizations.dart';
import '../constants/app_constants.dart';
import '../network/app_exception.dart';

/// Shared flat dark surface container with 1dp #262933 border.
class VinetaSurfaceCard extends StatelessWidget {
  const VinetaSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(AppSpacing.cardRadius);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Shared empty / phase-scaffold state preserving minimalist dark visual language.
class VinetaEmptyState extends StatelessWidget {
  const VinetaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, color: AppColors.accent, size: 26),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontSize: 13, height: 1.4),
              textAlign: TextAlign.center,
            ),
            if (badge != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class VinetaSectionHeader extends StatelessWidget {
  const VinetaSectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        ?trailing,
      ],
    );
  }
}

/// Network cover thumbnail with non-spoofed User-Agent and dark fallback.
class VinetaCoverImage extends StatelessWidget {
  const VinetaCoverImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.borderRadius = AppSpacing.cardRadius,
  });

  final String? url;
  final BoxFit fit;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final resolved = url;
    return ClipRRect(
      borderRadius: radius,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: radius,
          border: Border.all(color: AppColors.border),
        ),
        child: resolved == null || resolved.isEmpty
            ? const Center(
                child: Icon(
                  Icons.menu_book_outlined,
                  color: AppColors.textSecondary,
                  size: 28,
                ),
              )
            : Image.network(
                resolved,
                fit: fit,
                headers: {
                  'User-Agent': ApiConstants.userAgent,
                  ...ManhwaWebProvider.imageHeadersForUrl(resolved),
                },
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: AppColors.textSecondary,
                      size: 24,
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// Compact cover card used in Home carousels and Explore grid.
class VinetaMangaCard extends StatelessWidget {
  const VinetaMangaCard({
    super.key,
    required this.manga,
    required this.onTap,
    this.width,
  });

  final MangaSummary manga;
  final VoidCallback onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final card = InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 0.7,
            child: VinetaCoverImage(url: manga.coverUrl(size: 256)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            manga.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
    if (width == null) return card;
    return SizedBox(width: width, child: card);
  }
}

/// Shared horizontal manga feed carousel used in Home and Explore.
class MangaFeedCarouselSection extends StatelessWidget {
  const MangaFeedCarouselSection({
    super.key,
    required this.title,
    required this.items,
    required this.isLoading,
    required this.onRetry,
    required this.onTapManga,
    this.error,
    this.trailing,
  });

  final String title;
  final List<MangaSummary>? items;
  final bool isLoading;
  final Object? error;
  final VoidCallback onRetry;
  final ValueChanged<MangaSummary> onTapManga;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final err = error;
    final list = items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VinetaSectionHeader(title: title, trailing: trailing),
        const SizedBox(height: AppSpacing.md),
        if (isLoading)
          const SizedBox(
            height: 204,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (err != null)
          VinetaSurfaceCard(
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.error),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    localizeAppError(err, l10n),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                TextButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
              ],
            ),
          )
        else if (list == null || list.isEmpty)
          VinetaSurfaceCard(
            child: Row(
              children: [
                const Icon(
                  Icons.inbox_outlined,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Sin resultados disponibles en los idiomas configurados.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 204,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, index) {
                final manga = list[index];
                return VinetaMangaCard(
                  manga: manga,
                  width: 112,
                  onTap: () => onTapManga(manga),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// Maps typed application exceptions to localized es-419 messages.
String localizeAppError(Object error, AppLocalizations l10n) {
  return switch (error) {
    RateLimitException() => l10n.errorRateLimited,
    ForbiddenCooldownException() => l10n.errorForbiddenCooldown,
    NetworkException() => l10n.errorNetwork,
    _ => l10n.errorGeneric,
  };
}
