import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/manga_provider.dart';
import '../../data/providers/mangadex/mangadex_provider.dart';
import '../../data/providers/manhwaweb/manhwaweb_provider.dart';
import '../../data/providers/source_registry.dart';
import '../../features/settings/settings_providers.dart';
import '../constants/app_constants.dart';
import '../database/app_database.dart';
import '../network/mangadex_http_client.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final mangaDexHttpClientProvider = Provider<MangaDexHttpClient>((ref) {
  final client = MangaDexHttpClient();
  ref.onDispose(client.dispose);
  return client;
});

final manhwaWebProviderInstance = Provider<ManhwaWebProvider>((ref) {
  final provider = ManhwaWebProvider();
  ref.onDispose(provider.dispose);
  return provider;
});

/// Registry of approved catalog sources (MangaDex default).
/// Register additional compliant [MangaProvider] implementations here.
final sourceRegistryProvider = Provider<SourceRegistry>((ref) {
  final client = ref.watch(mangaDexHttpClientProvider);
  final manhwaWeb = ref.watch(manhwaWebProviderInstance);
  return SourceRegistry([
    RegisteredSource(
      descriptor: const SourceDescriptor(
        id: SourceRegistry.defaultSourceId,
        name: 'MangaDex',
        baseUrl: ApiConstants.mangaDexBaseUrl,
        supportsFilters: true,
        supportsRatings: true,
        isNsfwCapable: true,
      ),
      provider: MangaDexProvider(client),
    ),
    RegisteredSource(
      descriptor: const SourceDescriptor(
        id: ManhwaWebProvider.sourceId,
        name: 'ManhwaWeb',
        baseUrl: ManhwaWebProvider.baseUrl,
        supportsFilters: true,
        supportsRatings: true,
        isNsfwCapable: true,
      ),
      provider: manhwaWeb,
    ),
  ]);
});

/// Currently selected catalog source ID (defaults to `'mangadex'`).
final activeSourceIdProvider = Provider<String>((ref) {
  return ref.watch(
    appSettingsProvider.select(
      (s) => s.value?.activeSourceId ?? SourceRegistry.defaultSourceId,
    ),
  );
});

/// Active [MangaProvider] used by Home and Explore discovery feeds.
final mangaProvider = Provider<MangaProvider>((ref) {
  final registry = ref.watch(sourceRegistryProvider);
  final activeId = ref.watch(activeSourceIdProvider);
  return registry.providerFor(activeId);
});

/// Resolves the owning [MangaProvider] for a raw or `<sourceId>:<nativeId>` ID.
final mangaProviderForIdProvider = Provider.family<MangaProvider, String>((
  ref,
  id,
) {
  final registry = ref.watch(sourceRegistryProvider);
  final parsed = SourceRegistry.parseNamespacedId(id);
  if (registry.contains(parsed.sourceId)) {
    return registry.providerFor(parsed.sourceId);
  }
  return ref.watch(mangaProvider);
});
