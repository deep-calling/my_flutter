import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';

class HomeService {
  HomeService(this._api);
  final ApiClient _api;

  Future<List<String>> slideshow() async {
    final raw = await _api.get('/jeecg-boot/app/system/slideshow');
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> announcementPage({
    required int pageNo,
    int pageSize = 15,
    required int readFlag,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/sys/sysAnnouncementSend/getMyAnnouncementSend',
      query: {
        'pageNo': pageNo,
        'pageSize': pageSize,
        'readFlag': readFlag,
      },
    );
    if (raw is Map) return raw.cast<String, dynamic>();
    return const {};
  }

  Future<void> markAnnouncementRead(String anntId) async {
    await _api.put(
      '/jeecg-boot/sys/sysAnnouncementSend/editByAnntIdAndUserId',
      data: {'anntId': anntId},
    );
  }

  Future<List<Map<String, dynamic>>> appMenuConfig() async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRecord/dict',
      query: {'dictCode': 'app_menu_config'},
    );
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> commission() async {
    final raw = await _api.get('/jeecg-boot/app/work/commission');
    if (raw is Map) return raw.cast<String, dynamic>();
    return const {};
  }

  Future<Map<String, dynamic>> alarmCount() async {
    final raw = await _api.get('/jeecg-boot/app/work/alarmCount');
    if (raw is Map) return raw.cast<String, dynamic>();
    return const {};
  }

  Future<Map<String, dynamic>> workTicket() async {
    final raw = await _api.get('/jeecg-boot/home/ticket');
    if (raw is Map) return raw.cast<String, dynamic>();
    return const {};
  }
}

final homeServiceProvider = Provider<HomeService>((ref) {
  return HomeService(ref.read(apiClientProvider));
});
