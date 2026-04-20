import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';

/// 应急演练模块 API (emergency)
/// 覆盖:应急演练计划 / 应急队伍 / 应急物资
class EmergencyService {
  EmergencyService(this._api);
  final ApiClient _api;

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? raw.cast<String, dynamic>() : const {};

  // =========================================================
  // 应急演练计划
  // =========================================================

  /// 分页列表
  Future<Map<String, dynamic>> planList({
    String? drillName,
    String? drillMode,
    String? drillLevel,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/emer/planList',
      query: {
        if (drillName != null && drillName.isNotEmpty) 'drillName': drillName,
        if (drillMode != null && drillMode.isNotEmpty) 'drillMode': drillMode,
        if (drillLevel != null && drillLevel.isNotEmpty) 'drillLevel': drillLevel,
        'pageNo': pageNo,
        'pageSize': pageSize,
      },
    );
    return _asMap(res);
  }

  /// 详情 (返回 records[0])
  Future<Map<String, dynamic>> planDetail(String id) async {
    final res = await _api.get(
      '/jeecg-boot/app/emer/queryPlanPageById',
      query: {'id': id},
    );
    final map = _asMap(res);
    final list = (map['records'] as List?) ?? const [];
    if (list.isEmpty) return const {};
    return (list.first as Map).cast<String, dynamic>();
  }

  // =========================================================
  // 应急队伍
  // =========================================================

  Future<Map<String, dynamic>> teamList({
    String? ranksName,
    String? ranksLevel,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/emer/teamList',
      query: {
        if (ranksName != null && ranksName.isNotEmpty) 'ranksName': ranksName,
        if (ranksLevel != null && ranksLevel.isNotEmpty) 'ranksLevel': ranksLevel,
        'pageNo': pageNo,
        'pageSize': pageSize,
      },
    );
    return _asMap(res);
  }

  Future<Map<String, dynamic>> teamDetail(String id) async {
    final res = await _api.get(
      '/jeecg-boot/app/emer/queryTeamPageById',
      query: {'id': id},
    );
    final map = _asMap(res);
    final list = (map['records'] as List?) ?? const [];
    if (list.isEmpty) return const {};
    return (list.first as Map).cast<String, dynamic>();
  }

  // =========================================================
  // 应急物资
  // =========================================================

  Future<Map<String, dynamic>> materialList({
    String? materialName,
    String? materialType,
    String? materialStatus,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/emer/materialList',
      query: {
        if (materialName != null && materialName.isNotEmpty)
          'materialName': materialName,
        if (materialType != null && materialType.isNotEmpty)
          'materialType': materialType,
        if (materialStatus != null && materialStatus.isNotEmpty)
          'materialStatus': materialStatus,
        'pageNo': pageNo,
        'pageSize': pageSize,
      },
    );
    return _asMap(res);
  }

  Future<Map<String, dynamic>> materialDetail(String id) async {
    final res = await _api.get(
      '/jeecg-boot/app/emer/queryPageById',
      query: {'id': id},
    );
    final map = _asMap(res);
    final list = (map['records'] as List?) ?? const [];
    if (list.isEmpty) return const {};
    return (list.first as Map).cast<String, dynamic>();
  }
}

final emergencyServiceProvider = Provider<EmergencyService>((ref) {
  return EmergencyService(ref.read(apiClientProvider));
});
