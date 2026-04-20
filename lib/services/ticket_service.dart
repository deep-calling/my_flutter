import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';

/// 作业票(ticket) API —— 统一覆盖 8 类作业票 + 作业申请(zysq) 的全部接口。
/// 契约与 flet ticket_service.py / uniapp 一致;`api_prefix` 按类型切换,
/// DH 走 `/app/ticket`,其余走 `/app/ticketprocess/{code}`。
class TicketService {
  TicketService(this._api);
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

  // ==========================================================
  // 通用辅助数据
  // ==========================================================

  Future<List<Map<String, dynamic>>> getDictWorkType() async {
    final res = await _api.get('/jeecg-boot/app/ticket/getDictWorkType');
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<List<Map<String, dynamic>>> getDepartTree() async {
    final res = await _api.get(
      '/jeecg-boot/sys/sysDepart/queryTreeList',
      query: {'pageNo': 1, 'pageSize': 99999},
    );
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<List<Map<String, dynamic>>> getPeopleList() async {
    final res = await _api.get(
      '/jeecg-boot/person/tbBasePersonInfo/queryList',
      query: {'pageNo': 1, 'pageSize': 99999},
    );
    return _asRecords(res);
  }

  Future<List<Map<String, dynamic>>> getPeopleZsList(String ticketType) async {
    final res = await _api.get(
      '/jeecg-boot/person/tbBasePersonInfo/queryZSList',
      query: {'type': ticketType, 'pageNo': 1, 'pageSize': 99999},
    );
    return _asRecords(res);
  }

  Future<List<Map<String, dynamic>>> getCameraList() async {
    final res = await _api.get('/jeecg-boot/camera/tbCameraInfo/listAll');
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<List<Map<String, dynamic>>> getDictItems(String dictCode) async {
    final res = await _api.get('/jeecg-boot/sys/dict/getDictItems/$dictCode');
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<List<Map<String, dynamic>>> getQttszyzbhList(String ticketType) async {
    final res = await _api.get(
      '/jeecg-boot/ticketprocess/utils/getZYZBHByZYLB',
      query: {'zylb': ticketType},
    );
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<List<Map<String, dynamic>>> getUserZs({
    required String ticketType,
    required String ids,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/ticketprocess/utils/getZyzs',
      query: {'zylb': ticketType, 'ids': ids},
    );
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<List<Map<String, dynamic>>> getTableData(
    Map<String, dynamic> params,
  ) async {
    final res = await _api.get(
      '/jeecg-boot/ticketprocess/utils/getTableData',
      query: params,
    );
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  // ==========================================================
  // 作业票 CRUD
  // ==========================================================

  Future<Map<String, dynamic>> ticketList({
    required String apiPrefix,
    required Map<String, dynamic> params,
  }) async {
    final res = await _api.get('$apiPrefix/list', query: params);
    return _asMap(res);
  }

  Future<Map<String, dynamic>> ticketDetail({
    required String queryPath,
    required String ticketId,
  }) async {
    final res = await _api.get(queryPath, query: {'id': ticketId});
    final map = _asMap(res);
    final records = _asRecords(map['records']);
    return records.isNotEmpty ? records.first : map;
  }

  Future<dynamic> ticketAdd({
    required String addPath,
    required Map<String, dynamic> data,
  }) {
    return _api.post(addPath, data: data);
  }

  Future<dynamic> ticketEdit({
    required String editPath,
    required Map<String, dynamic> data,
  }) {
    return _api.put(editPath, data: data);
  }

  // ==========================================================
  // 6 步流程 —— 安全分析
  // ==========================================================

  /// 安全分析列表(返回 {data, permissions})
  Future<Map<String, dynamic>> getInspectionById({
    required String apiPrefix,
    required String ticketId,
  }) async {
    final res = await _api.get(
      '$apiPrefix/getInspectionById',
      query: {'id': ticketId},
    );
    if (res is List) return {'data': res, 'permissions': false};
    return _asMap(res);
  }

  Future<dynamic> addInspection({
    required String apiPrefix,
    required Map<String, dynamic> data,
  }) {
    return _api.post('$apiPrefix/inspectionAdd', data: data);
  }

  Future<dynamic> editInspection({
    required String apiPrefix,
    required Map<String, dynamic> data,
  }) {
    return _api.post('$apiPrefix/inspectionEdit', data: data);
  }

  Future<dynamic> submitInspection({
    required String apiPrefix,
    required String ticketId,
  }) {
    return _api.post(
      '$apiPrefix/inspectionSubmit',
      data: {'ticketId': ticketId},
    );
  }

  // ==========================================================
  // 安全评估
  // ==========================================================

  Future<List<Map<String, dynamic>>> getDictHarm({
    required String apiPrefix,
    required String ticketId,
  }) async {
    final res = await _api.get(
      '$apiPrefix/getDictHarm',
      query: {'id': ticketId},
    );
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  /// 安全措施 + 评估页元数据。
  /// uniapp 接口返回 `{step, data, permissions, zyrPermissions, zyrSignArea}`,
  /// 历史实现把它当 List 处理会丢失 step / 权限 / 作业人签名等关键字段,
  /// 导致 _AssessmentSection 永远显示"暂无数据" —— 这里修正为 Map。
  Future<Map<String, dynamic>> getMeasureById({
    required String apiPrefix,
    required String ticketId,
  }) async {
    final res = await _api.get(
      '$apiPrefix/getMeasureById',
      query: {'id': ticketId},
    );
    if (res is List) {
      return {
        'data': res,
        'step': 0,
        'permissions': false,
        'zyrPermissions': false,
        'zyrSignArea': '',
      };
    }
    return _asMap(res);
  }

  Future<dynamic> measuresApply({
    required String apiPrefix,
    required Map<String, dynamic> data,
  }) {
    return _api.post('$apiPrefix/measuresApply', data: data);
  }

  Future<dynamic> saveAssessment({
    required String apiPrefix,
    required Map<String, dynamic> data,
  }) {
    return _api.post('$apiPrefix/save', data: data);
  }

  Future<dynamic> submitAssessment({
    required String apiPrefix,
    required Map<String, dynamic> data,
  }) {
    return _api.post('$apiPrefix/submit', data: data);
  }

  // ==========================================================
  // 安全交底
  // ==========================================================

  Future<List<Map<String, dynamic>>> getConfess({
    required String apiPrefix,
    required String ticketId,
  }) async {
    final res = await _api.get(
      '$apiPrefix/getConfess',
      query: {'id': ticketId},
    );
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<dynamic> confessApply({
    required String apiPrefix,
    required Map<String, dynamic> data,
  }) {
    return _api.post('$apiPrefix/confessApply', data: data);
  }

  Future<dynamic> confessSubmit({
    required String apiPrefix,
    required String ticketId,
  }) {
    return _api.get('$apiPrefix/confessSubmit', query: {'id': ticketId});
  }

  // ==========================================================
  // 作业审批
  // ==========================================================

  Future<List<Map<String, dynamic>>> getApprove({
    required String apiPrefix,
    required String ticketId,
  }) async {
    final res = await _api.get(
      '$apiPrefix/getApprove',
      query: {'id': ticketId},
    );
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<dynamic> approveApply({
    required String apiPrefix,
    required Map<String, dynamic> data,
  }) {
    return _api.post('$apiPrefix/approve', data: data);
  }

  Future<List<Map<String, dynamic>>> getDictApplyStatus(
    String apiPrefix,
  ) async {
    final res = await _api.get('$apiPrefix/getDictApplyStatus');
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<dynamic> forwardApprove({
    required String apiPrefix,
    required Map<String, dynamic> data,
  }) {
    return _api.post('$apiPrefix/forward', data: data);
  }

  Future<List<Map<String, dynamic>>> getPeopleListForForward(
    String apiPrefix,
  ) async {
    final res = await _api.get('$apiPrefix/peopleList');
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  /// 安全检测页的"分析人"列表。
  /// uniapp 所有类型的 detection.vue 都固定调用 DH 的 `/app/ticket/peopleList`
  /// (不按 ticket type 切前缀),这里保持同款行为。
  Future<List<Map<String, dynamic>>> getDetectionPeopleList() async {
    final res = await _api.get('/jeecg-boot/app/ticket/peopleList');
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  // ==========================================================
  // 开始 / 暂停 / 完成
  // ==========================================================

  Future<dynamic> checkBeginBtn({
    required String apiPrefix,
    required String ticketId,
    required String username,
  }) {
    return _api.get(
      '$apiPrefix/checkBeginBtn',
      query: {'id': ticketId, 'username': username},
    );
  }

  Future<dynamic> beginTicket({
    required String apiPrefix,
    required String ticketId,
  }) {
    return _api.post('$apiPrefix/begin', data: {'ticketId': ticketId});
  }

  Future<dynamic> pauseTicket({
    required String apiPrefix,
    required String ticketId,
  }) {
    return _api.post('$apiPrefix/pause', data: {'ticketId': ticketId});
  }

  Future<dynamic> completeTicket({
    required String apiPrefix,
    required String ticketId,
  }) {
    return _api.post('$apiPrefix/complete', data: {'ticketId': ticketId});
  }

  // ==========================================================
  // 作业验收
  // ==========================================================

  Future<List<Map<String, dynamic>>> getAcceptance({
    required String apiPrefix,
    required String ticketId,
    required String username,
  }) async {
    final res = await _api.get(
      '$apiPrefix/getAcceptance',
      query: {'id': ticketId, 'userName': username},
    );
    // 对齐 uniapp acceptance.vue:result 可能是分组数组,也可能是单个分组对象,
    // 单对象时需包成一个元素的列表再交给上层按 {title, object} 结构渲染。
    if (res is List) {
      return res
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    if (res is Map) {
      return [res.cast<String, dynamic>()];
    }
    return const [];
  }

  Future<dynamic> acceptanceSubmit({
    required String apiPrefix,
    required String ticketId,
  }) {
    return _api.post(
      '$apiPrefix/acceptanceSubmit',
      data: {'ticketId': ticketId},
    );
  }

  Future<dynamic> signTicket({
    required String apiPrefix,
    required Map<String, dynamic> data,
  }) {
    return _api.post('$apiPrefix/sign', data: data);
  }

  // ==========================================================
  // 摄像头
  // ==========================================================

  Future<List<Map<String, dynamic>>> getCameraUrl(
    Map<String, dynamic> params,
  ) async {
    final res = await _api.get(
      '/jeecg-boot/ticketprocess/utils/getZYCamera',
      query: params,
    );
    return _asList(res)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  // ==========================================================
  // 作业申请 ZYSQ
  // ==========================================================

  static const String _zysqPrefix = '/jeecg-boot/ticket/zysq/tbTicketZysq';

  Future<Map<String, dynamic>> zysqList(Map<String, dynamic> params) async {
    final res = await _api.get('$_zysqPrefix/list', query: params);
    return _asMap(res);
  }

  Future<Map<String, dynamic>> zysqSqList(Map<String, dynamic> params) async {
    final res = await _api.get('$_zysqPrefix/sqList', query: params);
    return _asMap(res);
  }

  Future<Map<String, dynamic>> zysqDetail(String recordId) async {
    final res = await _api.get(
      '$_zysqPrefix/queryById',
      query: {'id': recordId},
    );
    return _asMap(res);
  }

  Future<dynamic> zysqAdd(Map<String, dynamic> data) {
    return _api.post('$_zysqPrefix/add', data: data);
  }

  Future<dynamic> zysqEdit(Map<String, dynamic> data) {
    return _api.put('$_zysqPrefix/edit', data: data);
  }

  Future<dynamic> zysqDelete(String recordId) {
    return _api.delete('$_zysqPrefix/delete', query: {'id': recordId});
  }

  Future<dynamic> zysqStatus(String recordId) {
    return _api.get('$_zysqPrefix/sqStatus', query: {'id': recordId});
  }

  Future<dynamic> zysqStatusNo(String recordId) {
    return _api.get('$_zysqPrefix/sqStatusNo', query: {'id': recordId});
  }
}

final ticketServiceProvider = Provider<TicketService>(
  (ref) => TicketService(ref.read(apiClientProvider)),
);
