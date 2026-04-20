import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';

/// 二道门进出记录(人员/车辆)
/// 对齐 uniapp:
///   GET_PEOPLE_RECORD = /jeecg-boot/app/personnel/getPeopleAccessRecordPage
///   GET_CAR_RECORD    = /jeecg-boot/app/personnel/getCarAccessRecordPage
class RecordService {
  RecordService(this._api);
  final ApiClient _api;

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? raw.cast<String, dynamic>() : const {};

  Future<Map<String, dynamic>> peopleList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/personnel/getPeopleAccessRecordPage',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(res);
  }

  Future<Map<String, dynamic>> carList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/personnel/getCarAccessRecordPage',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(res);
  }
}

final recordServiceProvider = Provider<RecordService>((ref) {
  return RecordService(ref.read(apiClientProvider));
});
