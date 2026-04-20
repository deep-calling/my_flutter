import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';

/// 电子巡检(inspection) API
/// 覆盖:任务列表 / 任务详情 / 统计 / 点位 / 检查内容 / 扫码 / 签到 /
/// 检查内容提交 / 点位提交 / 任务结论 / 隐患上报 + 扫码与 NFC 校验
class InspectionService {
  InspectionService(this._api);
  final ApiClient _api;

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? raw.cast<String, dynamic>() : const {};

  List<dynamic> _asList(dynamic raw) => raw is List ? raw : const [];

  List<Map<String, dynamic>> _asRecords(dynamic raw) {
    final list = raw is List
        ? raw
        : _asList((raw is Map) ? raw['records'] : null);
    return list
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  /// 巡检任务分页列表。params: status(1/2/3), name?, pageNo, pageSize
  Future<Map<String, dynamic>> recordList({
    required String status,
    String? name,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/epi/recordList',
      query: {
        'status': status,
        'pageNo': pageNo,
        'pageSize': pageSize,
        if (name != null && name.isNotEmpty) 'name': name,
      },
    );
    return _asMap(res);
  }

  /// 任务详情(返回 records[0])。
  Future<Map<String, dynamic>> recordDetail(String id) async {
    final res = await _api.get(
      '/jeecg-boot/app/epi/record',
      query: {'id': id},
    );
    final map = _asMap(res);
    final records = _asRecords(map['records']);
    return records.isNotEmpty ? records.first : map;
  }

  /// 巡检统计
  Future<Map<String, dynamic>> recordCount(String recordId) async {
    final res = await _api.get(
      '/jeecg-boot/app/epi/recordCount',
      query: {'recordId': recordId},
    );
    return _asMap(res);
  }

  /// 按任务 id 分页查询点位
  Future<List<Map<String, dynamic>>> itemList({
    required String recordId,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/epi/itemList',
      query: {
        'recordId': recordId,
        'pageNo': pageNo,
        'pageSize': pageSize,
      },
    );
    return _asRecords(_asMap(res)['records']);
  }

  /// 按点位 id 分页查询检查内容
  Future<List<Map<String, dynamic>>> contentList({
    required String recordItemId,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/epi/contentList',
      query: {
        'recordItemId': recordItemId,
        'pageNo': pageNo,
        'pageSize': pageSize,
      },
    );
    return _asRecords(_asMap(res)['records']);
  }

  /// 开始巡检
  Future<void> startRecord(String recordId) async {
    await _api.get(
      '/jeecg-boot/app/epi/startRecord',
      query: {'recordId': recordId},
    );
  }

  /// 检查点位签到
  Future<void> signIn(String itemId) async {
    await _api.get(
      '/jeecg-boot/app/epi/signIn',
      query: {'itemId': itemId},
    );
  }

  /// 检查内容提交(正常/异常)。
  /// uniapp: get 方式传 sfyc + contentId
  Future<void> submitContent({
    required int sfyc,
    required String contentId,
  }) async {
    await _api.get(
      '/jeecg-boot/app/epi/submitContent',
      query: {'sfyc': sfyc, 'contentId': contentId},
    );
  }

  /// 提交点位检查结果(uniapp 使用 itemId)
  Future<void> submitItem(String itemId) async {
    await _api.get(
      '/jeecg-boot/app/epi/submitItem',
      query: {'itemId': itemId},
    );
  }

  /// 任务结论提交(完成巡检)
  Future<void> checkFinish({
    required String id,
    required String jcjl,
    required String xczp,
  }) async {
    await _api.post(
      '/jeecg-boot/app/epi/checkFinish',
      data: {'id': id, 'jcjl': jcjl, 'xczp': xczp},
    );
  }

  /// 巡检中隐患上报
  Future<void> epiReport({
    required String recordId,
    required String fxsj,
    required String yhbz,
    required String xczp,
  }) async {
    await _api.post(
      '/jeecg-boot/app/epi/report',
      data: {
        'recordId': recordId,
        'fxsj': fxsj,
        'yhbz': yhbz,
        'xczp': xczp,
      },
    );
  }

  /// 扫描二维码获取点位
  Future<Map<String, dynamic>> scanQRCode(String id) async {
    final res = await _api.get(
      '/jeecg-boot/app/epi/scanQRCode',
      query: {'id': id},
    );
    return _asMap(res);
  }

  /// 校验二维码(点位扫码签到前校验)
  /// 返回后端 result(通常是 success 字符串,失败抛异常)
  Future<dynamic> checkQRCode({
    required String recordItemId,
    required String qrMessage,
  }) {
    return _api.get(
      '/jeecg-boot/app/epi/checkQRCode',
      query: {'recordItemId': recordItemId, 'QRMessage': qrMessage},
    );
  }
}

final inspectionServiceProvider = Provider<InspectionService>(
  (ref) => InspectionService(ref.read(apiClientProvider)),
);
