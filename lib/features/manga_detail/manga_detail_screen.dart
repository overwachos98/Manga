import 'package:material_ui/material_ui.dart';

import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';

class MangaDetailScreen extends StatelessWidget {
  const MangaDetailScreen({super.key, required this.mangaId});

  final String mangaId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.mangaDetailsTitle)),
      body: VinetaEmptyState(
        icon: Icons.menu_book_rounded,
        title: mangaId,
        subtitle:
            '${l10n.mangaDetailsPlaceholder}\n\n${l10n.mangaDetailsAttribution}',
        badge: l10n.phaseBadge,
      ),
    );
  }
}
