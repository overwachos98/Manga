import 'package:flutter_test/flutter_test.dart';
import 'package:vineta/core/constants/app_constants.dart';
import 'package:vineta/data/providers/manga_provider.dart';
import 'package:vineta/data/providers/source_registry.dart';
import 'package:vineta/features/settings/settings_providers.dart';

class _StubProvider implements MangaProvider {
  _StubProvider(this.id);

  @override
  final String id;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('SourceRegistry defaults to mangadex and routes namespaced IDs safely', () {
    final md = _StubProvider('mangadex');
    final mock = _StubProvider('alt_source');
    final registry = SourceRegistry([
      RegisteredSource(
        descriptor: const SourceDescriptor(
          id: 'mangadex',
          name: 'MangaDex',
          baseUrl: ApiConstants.mangaDexBaseUrl,
        ),
        provider: md,
      ),
      RegisteredSource(
        descriptor: const SourceDescriptor(
          id: 'alt_source',
          name: 'Alt Source',
          baseUrl: 'https://example.org',
        ),
        provider: mock,
      ),
    ]);

    expect(registry.descriptors.map((d) => d.id), ['mangadex', 'alt_source']);
    expect(registry.providerFor(null), same(md));
    expect(registry.providerFor('unknown'), same(md));
    expect(registry.providerFor('alt_source'), same(mock));

    // Existing MangaDex IDs remain unprefixed (preserves Library/Favorites/History/Progress).
    expect(SourceRegistry.namespacedId('mangadex', 'abc-123'), 'abc-123');
    expect(SourceRegistry.namespacedId('alt_source', '42'), 'alt_source:42');
    expect(SourceRegistry.namespacedId('alt_source', 'alt_source:42'), 'alt_source:42');

    expect(SourceRegistry.parseNamespacedId('abc-123'), (
      sourceId: 'mangadex',
      nativeId: 'abc-123',
    ));
    expect(SourceRegistry.parseNamespacedId('alt_source:42'), (
      sourceId: 'alt_source',
      nativeId: '42',
    ));
    expect(registry.providerForId('abc-123'), same(md));
    expect(registry.providerForId('alt_source:42'), same(mock));
  });

  test('MangaSummary and RecentChapterUpdate do not leak MangaDex cover URLs for other sources', () {
    const mdManga = MangaSummary(
      id: 'm1',
      source: 'mangadex',
      title: 'MD',
      coverFileName: 'cover.jpg',
    );
    expect(
      mdManga.coverUrl(size: 256),
      '${ApiConstants.mangaDexUploadsUrl}/covers/m1/cover.jpg.256.jpg',
    );

    const otherNoUrl = MangaSummary(
      id: 'alt:1',
      source: 'alt',
      title: 'Alt',
      coverFileName: 'cover.jpg',
    );
    expect(otherNoUrl.coverUrl(), isNull);

    const otherWithUrl = MangaSummary(
      id: 'alt:2',
      source: 'alt',
      title: 'Alt 2',
      coverImageUrl: 'https://cdn.example.org/2.jpg',
    );
    expect(otherWithUrl.coverUrl(), 'https://cdn.example.org/2.jpg');

    const otherRecent = RecentChapterUpdate(
      chapter: ChapterSummary(id: 'alt:c1', mangaId: 'alt:1', language: 'es-la'),
      source: 'alt',
      coverFileName: 'cover.jpg',
    );
    expect(otherRecent.coverUrl(), isNull);
  });

  test('AppSettingsState persists activeSourceId and defaults to mangadex', () {
    final defaults = AppSettingsState.fromMap(const {});
    expect(defaults.activeSourceId, 'mangadex');

    final custom = AppSettingsState.fromMap(const {
      SettingsKeys.activeSourceId: '"alt_source"',
    });
    expect(custom.activeSourceId, 'alt_source');
  });
}
