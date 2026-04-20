import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';
import '../core/config.dart';

class DictService {
  DictService(this._api);

  final ApiClient _api;
  final Map<String, List<Map<String, dynamic>>> _cache = {};
  final List<String> _order = [];
  static const int _maxEntries = 64;

  Future<List<Map<String, dynamic>>> getDictItems(String dictCode) async {
    final cached = _cache[dictCode];
    if (cached != null) {
      _touch(dictCode);
      return cached;
    }
    final raw = await _api.get('${AppConfig.dictPath}$dictCode');
    final items = (raw is List)
        ? raw
              .whereType<Map>()
              .map((e) => e.cast<String, dynamic>())
              .toList(growable: false)
        : const <Map<String, dynamic>>[];
    _cache[dictCode] = items;
    _order.add(dictCode);
    if (_order.length > _maxEntries) {
      final evict = _order.removeAt(0);
      _cache.remove(evict);
    }
    return items;
  }

  void clearCache() {
    _cache.clear();
    _order.clear();
  }

  void _touch(String key) {
    _order.remove(key);
    _order.add(key);
  }
}

final dictServiceProvider = Provider<DictService>((ref) {
  return DictService(ref.read(apiClientProvider));
});
