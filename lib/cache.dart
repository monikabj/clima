class CacheEntry<T> {
  final T value;
  final DateTime insertedAt;
  CacheEntry(this.value) : insertedAt = DateTime.now();
  bool isFresh(Duration ttl) => DateTime.now().difference(insertedAt) < ttl;
}

class SimpleCache<T> {
  final Duration ttl;
  final _store = <String, CacheEntry<T>>{};
  SimpleCache(this.ttl);

  T? get(String key) {
    final entry = _store[key];
    if (entry == null) return null;
    if (entry.isFresh(ttl)) return entry.value;
    return null;
  }

  void set(String key, T value) => _store[key] = CacheEntry(value);
}
