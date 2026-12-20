import 'package:check_app_version/src/domain/entities/update_decision.dart';

/// Identifies one cached version check.
///
/// A record (value equality) rather than a joined string, so that sources
/// containing separators such as `:` (URLs) can never collide.
typedef VersionCacheKey = ({String sourceType, String path, String platform});

/// Entry stored inside [InMemoryVersionCache].
class _CacheEntry {
  _CacheEntry(this.decision, this.expiry);

  final UpdateDecision decision;
  final DateTime expiry;

  bool get isValid => DateTime.now().isBefore(expiry);
}

/// Simple in-memory, TTL-based cache for [UpdateDecision] results.
class InMemoryVersionCache {
  final Map<VersionCacheKey, _CacheEntry> _store = {};

  /// Returns a cached [UpdateDecision] if the entry exists and has not
  /// expired, otherwise `null` (expired entries are evicted).
  UpdateDecision? get(VersionCacheKey key) {
    final entry = _store[key];
    if (entry == null) return null;
    if (!entry.isValid) {
      _store.remove(key);
      return null;
    }
    return entry.decision;
  }

  /// Stores a result under [key] with the given [ttl].
  void put(
    VersionCacheKey key,
    UpdateDecision decision, {
    Duration ttl = const Duration(minutes: 10),
  }) {
    _store[key] = _CacheEntry(decision, DateTime.now().add(ttl));
  }

  /// Removes a single entry.
  void invalidate(VersionCacheKey key) => _store.remove(key);

  /// Removes every entry of [sourceType], optionally restricted to [path].
  void invalidateWhere({required String sourceType, String? path}) {
    _store.removeWhere(
      (key, _) =>
          key.sourceType == sourceType && (path == null || key.path == path),
    );
  }

  /// Removes all entries.
  void clear() => _store.clear();

  /// Whether the cache currently holds a valid entry for [key].
  bool isValid(VersionCacheKey key) => _store[key]?.isValid ?? false;

  /// Builds a cache key from its components.
  static VersionCacheKey buildKey({
    required String sourceType,
    required String path,
    required String platform,
  }) => (sourceType: sourceType, path: path, platform: platform);
}
