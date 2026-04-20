import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';

/// 报警处理(人员定位 / 检测指标)
/// 对齐 uniapp:
///   PEOPLE_ALARM_LIST = /jeecg-boot/app/personAlarm/list
///   DEAL_ALARM_PERSON = /jeecg-boot/app/personAlarm/dealAlarm
///   SENSOR_ALARM_LIST = /jeecg-boot/app/sensorAlarm/list
///   DEAL_ALARM_SENSOR = /jeecg-boot/app/sensorAlarm/dealAlarm
class AlarmService {
  AlarmService(this._api);
  final ApiClient _api;

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? raw.cast<String, dynamic>() : const {};

  // =========================================================
  // 人员定位报警
  // =========================================================

  /// [alarmStatus] 传 '0' = 待处理;传 '' = 所有
  Future<Map<String, dynamic>> personnelList({
    required String alarmStatus,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/personAlarm/list',
      query: {
        'alarmStatus': alarmStatus,
        'pageNo': pageNo,
        'pageSize': pageSize,
      },
    );
    return _asMap(res);
  }

  /// 处理人员定位报警
  /// [alarmStatus] 1 = 已处理,2 = 忽略/误报
  Future<void> dealPersonnel({
    required String alarmId,
    required String alarmStatus,
    required String dealResult,
  }) async {
    await _api.post(
      '/jeecg-boot/app/personAlarm/dealAlarm',
      data: {
        'alarmId': alarmId,
        'alarmStatus': alarmStatus,
        'dealResult': dealResult,
      },
    );
  }

  // =========================================================
  // 检测指标报警
  // =========================================================

  Future<Map<String, dynamic>> indicatorsList({
    required String alarmStatus,
    String today = '',
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/sensorAlarm/list',
      query: {
        'alarmStatus': alarmStatus,
        'today': today,
        'pageNo': pageNo,
        'pageSize': pageSize,
      },
    );
    return _asMap(res);
  }

  /// 处理检测指标报警
  /// [haveScreening] '1' = 是, '0' = 否
  Future<void> dealIndicators({
    required String alarmId,
    required String haveScreening,
    required String dealResult,
  }) async {
    await _api.post(
      '/jeecg-boot/app/sensorAlarm/dealAlarm',
      data: {
        'alarmId': alarmId,
        'haveScreening': haveScreening,
        'dealResult': dealResult,
      },
    );
  }
}

final alarmServiceProvider = Provider<AlarmService>((ref) {
  return AlarmService(ref.read(apiClientProvider));
});
