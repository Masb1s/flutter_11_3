import 'package:hive/hive.dart';

class CachedData {
  final dynamic data;
  final DateTime cachedAt;

  CachedData({required this.data, required this.cachedAt});
}

class CacheService {
  static const String _boxName = 'cache';

  Box get _box => Hive.box(_boxName);

  Future<void> init() async {
    await Hive.openBox(_boxName);
  }

  Future<void> cache(String key, dynamic data) async {
    await _box.put(key, {
      'data': data,
      'cached_at': DateTime.now().toIso8601String(),
    });
  }

  CachedData? getCached(String key) {
    final raw = _box.get(key);
    if (raw == null) return null;
    final data = raw['data'];
    final at = DateTime.tryParse(raw['cached_at'] as String? ?? '');
    if (at == null) return null;
    return CachedData(data: data, cachedAt: at);
  }

  Future<void> remove(String key) async {
    await _box.delete(key);
  }

  Future<void> clear() async {
    await _box.clear();
  }
}