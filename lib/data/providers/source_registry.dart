import 'manga_provider.dart';

/// Metadata & capability flags describing a registered catalog source.
class SourceDescriptor {
  const SourceDescriptor({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.supportsFilters = true,
    this.supportsRatings = true,
    this.isNsfwCapable = false,
  });

  final String id;
  final String name;
  final String baseUrl;
  final bool supportsFilters;
  final bool supportsRatings;
  final bool isNsfwCapable;
}

/// Entry pairing a [SourceDescriptor] with its [MangaProvider] implementation.
class RegisteredSource {
  const RegisteredSource({
    required this.descriptor,
    required this.provider,
  });

  final SourceDescriptor descriptor;
  final MangaProvider provider;
}

/// Registry of available [MangaProvider] implementations.
///
/// MangaDex (`'mangadex'`) stays the default source with unprefixed IDs so all
/// existing Library, Favorites, History, Progress, and Cache rows remain intact.
/// Non-MangaDex sources use `<sourceId>:<nativeId>` to prevent ID collisions.
class SourceRegistry {
  SourceRegistry(Iterable<RegisteredSource> sources)
    : _entries = {
        for (final entry in sources) entry.descriptor.id: entry,
      } {
    assert(
      _entries.containsKey(defaultSourceId),
      'SourceRegistry must include default source "$defaultSourceId".',
    );
  }

  static const String defaultSourceId = 'mangadex';
  static final RegExp _sourceIdPattern = RegExp(r'^[a-z0-9][a-z0-9_-]*$');

  final Map<String, RegisteredSource> _entries;

  List<SourceDescriptor> get descriptors => [
    for (final entry in _entries.values) entry.descriptor,
  ];

  bool contains(String sourceId) => _entries.containsKey(sourceId);

  RegisteredSource entryFor(String? sourceId) {
    if (sourceId != null && _entries.containsKey(sourceId)) {
      return _entries[sourceId]!;
    }
    return _entries[defaultSourceId] ?? _entries.values.first;
  }

  MangaProvider providerFor(String? sourceId) => entryFor(sourceId).provider;

  /// Resolves the owning provider for a raw or `<sourceId>:<nativeId>` identifier.
  MangaProvider providerForId(String id) {
    final parsed = parseNamespacedId(id);
    return providerFor(parsed.sourceId);
  }

  /// Namespaces non-default source IDs as `<sourceId>:<nativeId>`.
  /// Default MangaDex IDs remain unchanged for full backwards compatibility.
  static String namespacedId(String sourceId, String nativeId) {
    if (sourceId == defaultSourceId || sourceId.isEmpty) return nativeId;
    final prefix = '$sourceId:';
    if (nativeId.startsWith(prefix)) return nativeId;
    return '$prefix$nativeId';
  }

  /// Splits `<sourceId>:<nativeId>`, defaulting unprefixed IDs to `'mangadex'`.
  static ({String sourceId, String nativeId}) parseNamespacedId(String id) {
    final colon = id.indexOf(':');
    if (colon <= 0 || colon == id.length - 1) {
      return (sourceId: defaultSourceId, nativeId: id);
    }
    final prefix = id.substring(0, colon);
    if (!_sourceIdPattern.hasMatch(prefix)) {
      return (sourceId: defaultSourceId, nativeId: id);
    }
    return (sourceId: prefix, nativeId: id.substring(colon + 1));
  }
}
