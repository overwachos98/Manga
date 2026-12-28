import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/providers/core_providers.dart';
import '../../core/storage/image_cache_service.dart';
import '../../core/widgets/vineta_widgets.dart';
import '../../l10n/app_localizations.dart';
import 'settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _pickOption<T>(
    BuildContext context, {
    required String title,
    required T current,
    required List<(T, String)> options,
    required Future<void> Function(T) onSelected,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                title,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            const Divider(),
            for (final (value, label) in options)
              ListTile(
                leading: Icon(
                  current == value
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: current == value
                      ? AppColors.accent
                      : AppColors.textSecondary,
                ),
                title: Text(label),
                onTap: () async {
                  await onSelected(value);
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickMulti(
    BuildContext context, {
    required String title,
    required List<String> current,
    required List<(String, String)> options,
    required Future<void> Function(List<String>) onSave,
  }) async {
    final selected = current.toSet();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (value, label) in options)
                CheckboxListTile(
                  value: selected.contains(value),
                  activeColor: AppColors.accent,
                  title: Text(label),
                  onChanged: (checked) => setDialogState(() {
                    if (checked == true) {
                      selected.add(value);
                    } else if (selected.length > 1) {
                      selected.remove(value);
                    }
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                await onSave(selected.toList(growable: false));
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmClearCache(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Limpiar caché temporal'),
        content: const Text(
          'Se borrarán las imágenes temporales de lectura. Los capítulos descargados no se afectarán.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(imageCacheServiceProvider).clearCache();
      ref.invalidate(tempCacheSizeBytesProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettingsState();
    final controller = ref.read(appSettingsProvider.notifier);
    final cacheBytesAsync = ref.watch(tempCacheSizeBytesProvider);
    final registry = ref.watch(sourceRegistryProvider);
    final activeSource = registry.entryFor(settings.activeSourceId).descriptor;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _SectionLabel(l10n.settingsSectionReader),
          VinetaSurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.view_day_outlined),
                  title: Text(l10n.settingsDefaultMode),
                  subtitle: Text(
                    settings.isVertical
                        ? l10n.readerModeVertical
                        : l10n.readerModePaginated,
                  ),
                  onTap: () => _pickOption<String>(
                    context,
                    title: l10n.settingsDefaultMode,
                    current: settings.defaultReaderMode,
                    options: [
                      ('vertical', l10n.readerModeVertical),
                      ('paginated', l10n.readerModePaginated),
                    ],
                    onSelected: controller.setReaderMode,
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.format_textdirection_r_to_l_rounded),
                  title: Text(l10n.settingsDefaultDirection),
                  subtitle: Text(
                    settings.isRtl
                        ? l10n.readerDirectionRtl
                        : l10n.readerDirectionLtr,
                  ),
                  onTap: () => _pickOption<String>(
                    context,
                    title: l10n.settingsDefaultDirection,
                    current: settings.defaultDirection,
                    options: [
                      ('rtl', l10n.readerDirectionRtl),
                      ('ltr', l10n.readerDirectionLtr),
                    ],
                    onSelected: controller.setDirection,
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.high_quality_outlined),
                  title: Text(l10n.settingsImageQuality),
                  subtitle: Text(
                    settings.isDataSaver
                        ? l10n.settingsQualityDataSaver
                        : l10n.settingsQualityData,
                  ),
                  onTap: () => _pickOption<String>(
                    context,
                    title: l10n.settingsImageQuality,
                    current: settings.imageQuality,
                    options: [
                      ('data', l10n.settingsQualityData),
                      ('data-saver', l10n.settingsQualityDataSaver),
                    ],
                    onSelected: controller.setImageQuality,
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.screen_lock_portrait_outlined),
                  title: const Text('Mantener pantalla encendida'),
                  activeThumbColor: AppColors.accent,
                  value: settings.keepScreenAwake,
                  onChanged: controller.setKeepScreenAwake,
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up_outlined),
                  title: const Text('Pasar página con volumen'),
                  activeThumbColor: AppColors.accent,
                  value: settings.volumeKeysPaging,
                  onChanged: controller.setVolumeKeysPaging,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _SectionLabel(l10n.settingsSectionContent),
          VinetaSurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.public_rounded),
                  title: const Text('Fuente de catálogo'),
                  subtitle: Text(activeSource.name),
                  onTap: () => _pickOption<String>(
                    context,
                    title: 'Fuente de catálogo',
                    current: activeSource.id,
                    options: [
                      for (final desc in registry.descriptors)
                        (desc.id, desc.name),
                    ],
                    onSelected: controller.setActiveSourceId,
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.translate_rounded),
                  title: Text(l10n.settingsChapterLanguages),
                  subtitle: Text(settings.chapterLanguages.join(', ')),
                  onTap: () => _pickMulti(
                    context,
                    title: l10n.settingsChapterLanguages,
                    current: settings.chapterLanguages,
                    options: const [
                      ('es-la', 'Español (Latinoamérica)'),
                      ('es', 'Español (España)'),
                      ('en', 'English'),
                    ],
                    onSave: controller.setChapterLanguages,
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: Text(l10n.settingsContentRatings),
                  subtitle: Text(settings.contentRatings.join(', ')),
                  onTap: () => _pickMulti(
                    context,
                    title: l10n.settingsContentRatings,
                    current: settings.contentRatings,
                    options: const [
                      ('safe', 'Safe'),
                      ('suggestive', 'Suggestive'),
                      ('erotica', 'Erotica'),
                    ],
                    onSave: controller.setContentRatings,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _SectionLabel(l10n.settingsSectionStorage),
          VinetaSurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.download_for_offline_outlined),
                  title: Text(l10n.downloadsTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/downloads'),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.wifi_rounded),
                  title: Text(l10n.settingsWifiOnly),
                  activeThumbColor: AppColors.accent,
                  value: settings.wifiOnlyDownloads,
                  onChanged: controller.setWifiOnlyDownloads,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.storage_rounded),
                  title: Text(l10n.settingsCacheLimit),
                  subtitle: Text(
                    settings.tempCacheLimitMb >= 1024
                        ? '${(settings.tempCacheLimitMb / 1024).toStringAsFixed(0)} GB'
                        : '${settings.tempCacheLimitMb} MB',
                  ),
                  onTap: () => _pickOption<int>(
                    context,
                    title: l10n.settingsCacheLimit,
                    current: settings.tempCacheLimitMb,
                    options: const [
                      (250, '250 MB'),
                      (500, '500 MB'),
                      (1024, '1 GB'),
                      (2048, '2 GB'),
                    ],
                    onSelected: controller.setTempCacheLimitMb,
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.cleaning_services_outlined),
                  title: Text(l10n.settingsClearCache),
                  subtitle: Text(
                    cacheBytesAsync.when(
                      data: formatStorageBytes,
                      loading: () => 'Calculando...',
                      error: (_, _) => 'No disponible',
                    ),
                  ),
                  onTap: () => _confirmClearCache(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _SectionLabel(l10n.settingsSectionAbout),
          VinetaSurfaceCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(l10n.settingsAboutTitle),
              subtitle: Text(l10n.settingsAboutSubtitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/settings/about'),
            ),
          ),
        ],
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          VinetaSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.appTitle} v${ApiConstants.appVersion}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.aboutDescription,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          VinetaSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.aboutAttributionTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.aboutAttributionBody,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          VinetaSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.aboutPrivacyTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.aboutPrivacyBody,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
