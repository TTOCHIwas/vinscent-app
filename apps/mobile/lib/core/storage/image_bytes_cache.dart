import 'dart:typed_data';

class ImageBytesCache {
  ImageBytesCache({
    this.maximumBytes = 32 * 1024 * 1024,
    this.maximumEntryBytes = 6 * 1024 * 1024,
    this.lifetime = const Duration(minutes: 5),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static final shared = ImageBytesCache();

  final int maximumBytes;
  final int maximumEntryBytes;
  final Duration lifetime;
  final DateTime Function() _clock;
  final _entries = <String, _Entry>{};
  final _pending = <String, Future<Uint8List>>{};
  final _groups = <String, String>{};
  var _bytes = 0;
  var _generation = 0;

  Future<Uint8List> resolve(
    String url,
    Future<Uint8List> Function() load, {
    String? cacheGroup,
  }) {
    _expire();
    final cached = _entries.remove(url);
    if (cached != null) {
      _entries[url] = cached;
      if (cacheGroup != null) _groups[cacheGroup] = url;
      return Future.value(cached.bytes);
    }
    final generation = _generation;
    final pending = _pending[url];
    if (pending != null) {
      return _associate(pending, url, cacheGroup, generation);
    }

    late final Future<Uint8List> request;
    request = Future.sync(load)
        .then((bytes) {
          final size = bytes.lengthInBytes;
          if (generation == _generation &&
              size > 0 &&
              size <= maximumEntryBytes &&
              size <= maximumBytes) {
            while (_bytes + size > maximumBytes && _entries.isNotEmpty) {
              evict(_entries.keys.first);
            }
            _entries[url] = _Entry(bytes, _clock().add(lifetime));
            _bytes += size;
          }
          return bytes;
        })
        .whenComplete(() {
          if (identical(_pending[url], request)) _pending.remove(url);
        });
    _pending[url] = request;
    return _associate(request, url, cacheGroup, generation);
  }

  Uint8List? peekGroup(String group) {
    _expire();
    final key = _groups[group];
    final entry = _entries.remove(key);
    if (entry == null) return null;
    _entries[key!] = entry;
    return entry.bytes;
  }

  Future<Uint8List> _associate(
    Future<Uint8List> request,
    String url,
    String? group,
    int generation,
  ) {
    if (group == null) return request;
    return request.then((bytes) {
      if (generation == _generation && _entries.containsKey(url)) {
        _groups[group] = url;
      }
      return bytes;
    });
  }

  void _expire() {
    final now = _clock();
    for (final key
        in _entries.keys
            .where((key) => !_entries[key]!.expiresAt.isAfter(now))
            .toList()) {
      evict(key);
    }
  }

  void clear() {
    _generation++;
    _entries.clear();
    _pending.clear();
    _groups.clear();
    _bytes = 0;
  }

  void evict(String url) {
    final entry = _entries.remove(url);
    if (entry != null) _bytes -= entry.bytes.lengthInBytes;
    _groups.removeWhere((_, key) => key == url);
  }
}

class _Entry {
  const _Entry(this.bytes, this.expiresAt);
  final Uint8List bytes;
  final DateTime expiresAt;
}
