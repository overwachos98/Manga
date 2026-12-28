import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/providers/core_providers.dart';
import '../../core/storage/image_cache_service.dart';
import '../../data/providers/source_registry.dart';

/// Immutable snapshot of all persisted MVP settings stored in Drift `app_settings`.
class AppSettingsState {
  const AppSettingsState({
    this.defaultReaderMode = 'vertical',
    this.defaultDirection = 'rtl',
    this.imageQuality = 'data',
    this.keepScreenAwake = true,
    this.volumeKeysPaging = false,
    this.chapterLanguages = ApiConstants.defaultChapterLanguages,
    this.contentRatings = ApiConstants.defaultContentRatings,
    this.activeSourceId = SourceRegistry.defaultSourceId,
    this.wifiOnlyDownloads = true,
    this.tempCacheLimitMb = 500,
    this.homeViewMode = 'grid',
    this.libraryViewMode = 'list',
  });

  final String defaultReaderMode; // 'vertical' | 'paginated'
  final String defaultDirection; // 'rtl' | 'ltr'
  final String imageQuality; // 'data' | 'data-saver'
  final bool keepScreenAwake;
  final bool volumeKeysPaging;
  final List<String> chapterLanguages;
  final List<String> contentRatings;
  final String activeSourceId;
  final bool wifiOnlyDownloads;
  final int tempCacheLimitMb;
  final String homeViewMode; // 'grid' | 'list'
  final String libraryViewMode; // 'grid' | 'list'

  bool get isDataSaver => imageQuality == 'data-saver';
  bool get isVertical => defaultReaderMode != 'paginated';
  bool get isRtl => defaultDirection != 'ltr';
  bool get isHomeGrid => homeViewMode != 'list';
  bool get isLibraryGrid => libraryViewMode == 'grid';

  AppSettingsState copyWith({
    String? defaultReaderMode,
    String? defaultDirection,
    String? imageQuality,
    bool? keepScreenAwake,
    bool? volumeKeysPaging,
    List<String>? chapterLanguages,
    List<String>? contentRatings,
    String? activeSourceId,
    bool? wifiOnlyDownloads,
    int? tempCacheLimitMb,
    String? homeViewMode,
    String? libraryViewMode,
  }) {
    return AppSettingsState(
      defaultReaderMode: defaultReaderMode ?? this.defaultReaderMode,
      defaultDirection: defaultDirection ?? this.defaultDirection,
      imageQuality: imageQuality ?? this.imageQuality,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      volumeKeysPaging: volumeKeysPaging ?? this.volumeKeysPaging,
      chapterLanguages: chapterLanguages ?? this.chapterLanguages,
      contentRatings: contentRatings ?? this.contentRatings,
      activeSourceId: activeSourceId ?? this.activeSourceId,
      wifiOnlyDownloads: wifiOnlyDownloads ?? this.wifiOnlyDownloads,
      tempCacheLimitMb: tempCacheLimitMb ?? this.tempCacheLimitMb,
      homeViewMode: homeViewMode ?? this.homeViewMode,
      libraryViewMode: libraryViewMode ?? this.libraryViewMode,
    );
  }

  static AppSettingsState fromMap(Map<String, String> raw) {
    T? decode<T>(String key) {
      final value = raw[key];
      if (value == null) return null;
      try {
        final decoded = jsonDecode(value);
        return decoded is T ? decoded : null;
      } on Object {
        return null;
      }
    }

    List<String>? decodeStringList(String key) {
      final value = raw[key];
      if (value == null) return null;
      try {
        final decoded = jsonDecode(value);
        if (decoded is List) {
          return decoded.whereType<String>().toList(growable: false);
        }
      } on Object {
        return null;
      }
      return null;
    }

    return AppSettingsState(
      defaultReaderMode: decode<String>(SettingsKeys.defaultReaderMode) ?? 'vertical',
      defaultDirection: decode<String>(SettingsKeys.defaultDirection) ?? 'rtl',
      imageQuality: decode<String>(SettingsKeys.imageQuality) ?? 'data',
      keepScreenAwake: decode<bool>(SettingsKeys.keepScreenAwake) ?? true,
      volumeKeysPaging: decode<bool>(SettingsKeys.volumeKeysPaging) ?? false,
      chapterLanguages:
          decodeStringList(SettingsKeys.chapterLanguages) ??
          ApiConstants.defaultChapterLanguages,
      contentRatings:
          decodeStringList(SettingsKeys.contentRatings) ??
          ApiConstants.defaultContentRatings,
      activeSourceId:
          decode<String>(SettingsKeys.activeSourceId) ??
          SourceRegistry.defaultSourceId,
      wifiOnlyDownloads: decode<bool>(SettingsKeys.wifiOnlyDownloads) ?? true,
      tempCacheLimitMb: decode<int>(SettingsKeys.tempCacheLimitMb) ?? 500,
      homeViewMode: decode<String>(SettingsKeys.homeViewMode) == 'list'
          ? 'list'
          : 'grid',
      libraryViewMode: decode<String>(SettingsKeys.libraryViewMode) == 'grid'
          ? 'grid'
          : 'list',
    );
  }
}

class AppSettingsController extends AsyncNotifier<AppSettingsState> {
  @override
  Future<AppSettingsState> build() async {
    final db = ref.watch(appDatabaseProvider);
    final rows = await db.watchAllSettings().first;
    final map = {for (final r in rows) r.key: r.valueJson};
    return AppSettingsState.fromMap(map);
  }

  Future<void> setReaderMode(String mode) =>
      _save(SettingsKeys.defaultReaderMode, mode, (s) => s.copyWith(defaultReaderMode: mode));

  Future<void> setDirection(String dir) =>
      _save(SettingsKeys.defaultDirection, dir, (s) => s.copyWith(defaultDirection: dir));

  Future<void> setImageQuality(String quality) =>
      _save(SettingsKeys.imageQuality, quality, (s) => s.copyWith(imageQuality: quality));

  Future<void> setKeepScreenAwake(bool enabled) =>
      _save(SettingsKeys.keepScreenAwake, enabled, (s) => s.copyWith(keepScreenAwake: enabled));

  Future<void> setVolumeKeysPaging(bool enabled) =>
      _save(SettingsKeys.volumeKeysPaging, enabled, (s) => s.copyWith(volumeKeysPaging: enabled));

  Future<void> setChapterLanguages(List<String> languages) {
    final normalized = languages.isEmpty ? ApiConstants.defaultChapterLanguages : languages;
    return _save(
      SettingsKeys.chapterLanguages,
      normalized,
      (s) => s.copyWith(chapterLanguages: normalized),
    );
  }

  Future<void> setContentRatings(List<String> ratings) {
    final normalized = ratings.isEmpty ? ApiConstants.defaultContentRatings : ratings;
    return _save(
      SettingsKeys.contentRatings,
      normalized,
      (s) => s.copyWith(contentRatings: normalized),
    );
  }

  Future<void> setActiveSourceId(String sourceId) {
    final normalized =
        sourceId.trim().isEmpty ? SourceRegistry.defaultSourceId : sourceId.trim();
    return _save(
      SettingsKeys.activeSourceId,
      normalized,
      (s) => s.copyWith(activeSourceId: normalized),
    );
  }

  Future<void> setWifiOnlyDownloads(bool enabled) =>
      _save(SettingsKeys.wifiOnlyDownloads, enabled, (s) => s.copyWith(wifiOnlyDownloads: enabled));

  Future<void> setHomeViewMode(String mode) {
    final normalized = mode == 'list' ? 'list' : 'grid';
    return _save(
      SettingsKeys.homeViewMode,
      normalized,
      (s) => s.copyWith(homeViewMode: normalized),
    );
  }

  Future<void> setLibraryViewMode(String mode) {
    final normalized = mode == 'grid' ? 'grid' : 'list';
    return _save(
      SettingsKeys.libraryViewMode,
      normalized,
      (s) => s.copyWith(libraryViewMode: normalized),
    );
  }

  Future<void> setTempCacheLimitMb(int mb) async {
    await _save(
      SettingsKeys.tempCacheLimitMb,
      mb,
      (s) => s.copyWith(tempCacheLimitMb: mb),
    );
    ref.read(imageCacheServiceProvider).maxCacheBytes = mb * 1024 * 1024;
    await ref.read(imageCacheServiceProvider).evictIfNeeded();
    ref.invalidate(tempCacheSizeBytesProvider);
  }

  Future<void> _save(
    String key,
    Object value,
    AppSettingsState Function(AppSettingsState) update,
  ) async {
    final current = state.value ?? const AppSettingsState();
    state = AsyncData(update(current));
    await ref.read(appDatabaseProvider).setSetting(key, jsonEncode(value));
  }
}

final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsController, AppSettingsState>(
      AppSettingsController.new,
    );

final imageCacheServiceProvider = Provider<ImageCacheService>((ref) {
  final client = ref.watch(mangaDexHttpClientProvider);
  final limitMb = ref.read(appSettingsProvider).value?.tempCacheLimitMb ?? 500;
  return ImageCacheService(client, maxCacheBytes: limitMb * 1024 * 1024);
});

final tempCacheSizeBytesProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(imageCacheServiceProvider).getCacheSizeBytes();
});
