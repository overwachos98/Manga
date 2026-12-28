/// Simple bounded in-memory TTL cache to avoid redundant MangaDex API calls.
class TtlMemoryCache<K, V> {
  TtlMemoryCache({
    this.maxEntries = 128,
    DateTime Function()? now,
  }) : _now = now ?? (() => DateTime.now().toUtc());

  final int maxEntries;
  final DateTime Function() _now;
  final Map<K, _CacheEntry<V>> _entries = {};

  V? get(K key) {
    final entry = _entries[key];
    if (entry == null) return null;
    if (!_now().isBefore(entry.expiresAt)) {
      _entries.remove(key);
      return null;
    }
    return entry.value;
  }

  void set(K key, V value, {required Duration ttl}) {
    if (ttl <= Duration.zero) return;
    if (_entries.length >= maxEntries && !_entries.containsKey(key)) {
      _entries.remove(_entries.keys.first);
    }
    _entries[key] = _CacheEntry(value: value, expiresAt: _now().add(ttl));
  }

  void remove(K key) => _entries.remove(key);

  void clear() => _entries.clear();
}

final class _CacheEntry<V> {
  const _CacheEntry({required this.value, required this.expiresAt});

  final V value;
  final DateTime expiresAt;
}
