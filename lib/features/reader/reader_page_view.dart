import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import 'reader_providers.dart';

/// Displays a single reader page with cached/offline loading, zoom, and retry.
class ReaderPageImage extends ConsumerStatefulWidget {
  const ReaderPageImage({
    super.key,
    required this.pageIndex,
    required this.url,
    this.offlineLocalPath,
    this.fitWidth = true,
    this.onRefreshAtHome,
  });

  final int pageIndex;
  final String url;
  final String? offlineLocalPath;
  final bool fitWidth;
  final VoidCallback? onRefreshAtHome;

  @override
  ConsumerState<ReaderPageImage> createState() => _ReaderPageImageState();
}

class _ReaderPageImageState extends ConsumerState<ReaderPageImage> {
  bool _forceNetwork = false;
  int _retryToken = 0;

  @override
  Widget build(BuildContext context) {
    final args = (
      url: widget.url,
      offlineLocalPath: widget.offlineLocalPath,
      forceNetwork: _forceNetwork,
    );
    final imageAsync = ref.watch(readerPageBytesProvider(args));

    return imageAsync.when(
      data: (bytes) => Image.memory(
        bytes,
        key: ValueKey('${widget.url}_$_retryToken'),
        fit: widget.fitWidth ? BoxFit.fitWidth : BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _buildError(),
      ),
      loading: () => Container(
        constraints: BoxConstraints(minHeight: widget.fitWidth ? 360 : 240),
        color: AppColors.background,
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Página ${widget.pageIndex + 1}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      error: (_, _) => _buildError(),
    );
  }

  Widget _buildError() {
    return Container(
      constraints: const BoxConstraints(minHeight: 280),
      color: AppColors.surface,
      padding: const EdgeInsets.all(AppSpacing.lg),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.broken_image_outlined,
            color: AppColors.textSecondary,
            size: 32,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Error al cargar página ${widget.pageIndex + 1}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Reintentar'),
                onPressed: () {
                  setState(() {
                    _forceNetwork = true;
                    _retryToken++;
                  });
                  ref.invalidate(
                    readerPageBytesProvider((
                      url: widget.url,
                      offlineLocalPath: widget.offlineLocalPath,
                      forceNetwork: true,
                    )),
                  );
                },
              ),
              if (widget.onRefreshAtHome != null)
                TextButton(
                  onPressed: widget.onRefreshAtHome,
                  child: const Text('Cambiar servidor'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
