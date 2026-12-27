import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';

/// Reader route scaffold supporting vertical/paginated modes and RTL/LTR direction.
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.chapterId,
    this.mangaId,
    this.startPage = 0,
    this.isOffline = false,
  });

  final String chapterId;
  final String? mangaId;
  final int startPage;
  final bool isOffline;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  bool _vertical = true;
  bool _rtl = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.readerTitle),
        actions: [
          IconButton(
            tooltip: _vertical
                ? l10n.readerModeVertical
                : l10n.readerModePaginated,
            icon: Icon(
              _vertical
                  ? Icons.view_day_outlined
                  : Icons.auto_stories_outlined,
            ),
            onPressed: () => setState(() => _vertical = !_vertical),
          ),
          IconButton(
            tooltip: _rtl ? l10n.readerDirectionRtl : l10n.readerDirectionLtr,
            icon: Icon(
              _rtl
                  ? Icons.format_textdirection_r_to_l_rounded
                  : Icons.format_textdirection_l_to_r_rounded,
            ),
            onPressed: () => setState(() => _rtl = !_rtl),
          ),
        ],
      ),
      body: VinetaEmptyState(
        icon: _vertical
            ? Icons.view_day_outlined
            : Icons.auto_stories_outlined,
        title:
            '${_vertical ? l10n.readerModeVertical : l10n.readerModePaginated} · ${_rtl ? 'RTL' : 'LTR'}',
        subtitle: l10n.readerPlaceholder,
        badge: l10n.phaseBadge,
      ),
    );
  }
}
