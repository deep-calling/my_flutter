import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';

/// 双重预防 + 风险分析 API
/// trouble (隐患排查) 与 troublebbzrz (包保责任制) 共用大部分接口,
/// 通过 taskType: 0/1 或 端点后缀 (checkRecordList vs bbzrzCheckRecordList) 区分。
class TroubleService {
  TroubleService(this._api);
  final ApiClient _api;

  int _taskType(String moduleType) => moduleType == 'bbzrz' ? 1 : 0;

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? raw.cast<String, dynamic>() : const {};

  List<dynamic> _asList(dynamic raw) => raw is List ? raw : const [];

  // ============================================================
  // 隐患任务 (danger record)
  // ============================================================

  Future<Map<String, dynamic>> taskList({
    required String moduleType,
    required int status,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRecord/recordList',
      query: {
        'status': status,
        'pageNo': pageNo,
        'pageSize': pageSize,
        'taskType': _taskType(moduleType),
      },
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> taskDetail(String recordId) async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRecord/record',
      query: {'recordId': recordId},
    );
    final map = _asMap(raw);
    final records = _asList(map['records']);
    if (records.isNotEmpty && records.first is Map) {
      return (records.first as Map).cast<String, dynamic>();
    }
    return map;
  }

  Future<Map<String, dynamic>> recordCount({
    required String recordId,
    required String moduleType,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRecord/recordCount',
      query: {'recordId': recordId, 'taskType': _taskType(moduleType)},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> entryList({
    required String recordId,
    required String itemId,
    required int pageNo,
    required String moduleType,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRecord/entryList',
      query: {
        'recordId': recordId,
        'itemId': itemId,
        'pageNo': pageNo,
        'pageSize': pageSize,
        'taskType': _taskType(moduleType),
      },
    );
    return _asMap(raw);
  }

  Future<List<Map<String, dynamic>>> itemList(String recordId) async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRecord/itemList',
      query: {'recordId': recordId},
    );
    return _asList(raw)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  Future<void> submitContent({required int sfyc, required String contentId}) {
    return _api.get(
      '/jeecg-boot/app/dangerRecord/submitContent',
      query: {'sfyc': sfyc, 'contentId': contentId},
    );
  }

  Future<void> checkFinish(Map<String, dynamic> data) {
    return _api.post('/jeecg-boot/app/dangerRecord/checkFinish', data: data);
  }

  Future<void> checkReport(Map<String, dynamic> data) {
    return _api.post('/jeecg-boot/app/dangerRecord/report', data: data);
  }

  Future<List<Map<String, dynamic>>> dangerDict(String dictCode) async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRecord/dict',
      query: {'dictCode': dictCode},
    );
    return _asList(raw)
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  // ============================================================
  // 排查记录 (check record)
  // ============================================================

  Future<Map<String, dynamic>> checkRecordList({
    required String moduleType,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final path = moduleType == 'bbzrz'
        ? '/jeecg-boot/app/dangerRecord/bbzrzCheckRecordList'
        : '/jeecg-boot/app/dangerRecord/checkRecordList';
    final raw = await _api.get(
      path,
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<void> updateCheckRecord(Map<String, dynamic> data) {
    return _api.put(
      '/jeecg-boot/danger/riskcheckrecord/riskCheckRecord/edit',
      data: data,
    );
  }

  // ============================================================
  // 隐患整改 (rectification) + 工作流
  // ============================================================

  Future<Map<String, dynamic>> rectList({
    required String moduleType,
    required int bizTaskType,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRect/list',
      query: {
        'bizTaskType': bizTaskType,
        'pageNo': pageNo,
        'pageSize': pageSize,
        'taskType': _taskType(moduleType),
      },
    );
    return _asMap(raw);
  }

  /// 新增整改,返回生成的 id
  Future<String> addRect(Map<String, dynamic> data) async {
    final raw = await _api.post('/jeecg-boot/app/dangerRect/add', data: data);
    if (raw is String) return raw;
    if (raw is Map) {
      final id = raw['id'] ?? raw['result'];
      if (id is String) return id;
    }
    return '';
  }

  Future<Map<String, dynamic>> rectDetail(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRect/queryPageById',
      query: {'id': id},
    );
    final map = _asMap(raw);
    final records = _asList(map['records']);
    if (records.isNotEmpty && records.first is Map) {
      return (records.first as Map).cast<String, dynamic>();
    }
    return map;
  }

  Future<void> rectDanger(Map<String, dynamic> data) {
    return _api.post('/jeecg-boot/app/dangerRect/rect', data: data);
  }

  Future<void> yanShouDanger(Map<String, dynamic> data) {
    return _api.post('/jeecg-boot/app/dangerRect/yanShou', data: data);
  }

  /// 发起整改流程。formUrl/flowCode 照抄 uniapp addContent.vue。
  Future<void> startMutilProcess({required String id}) {
    return _api.post(
      '/jeecg-boot/act/process/extActProcess/startMutilProcess',
      data: {
        'formUrl': 'scy/danger/rect/modules/TbHiddenDangerCheckRectificationForm',
        'flowCode': 'hidden_danger_check_rectification',
        'id': id,
      },
    );
  }

  Future<Map<String, dynamic>> bizProcessNodeInfo(String dataId) async {
    final raw = await _api.get(
      '/jeecg-boot/act/process/extActProcessNode/getBizProcessNodeInfo',
      query: {
        'flowCode': 'hidden_danger_check_rectification',
        'dataId': dataId,
      },
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> processTaskTransInfo(String taskId) async {
    final raw = await _api.get(
      '/jeecg-boot/act/task/getProcessTaskTransInfo',
      query: {'taskId': taskId},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> bizHisProcessNodeInfo(String dataId) async {
    final raw = await _api.get(
      '/jeecg-boot/act/process/extActProcessNode/getBizHisProcessNodeInfo',
      query: {
        'flowCode': 'hidden_danger_check_rectification',
        'dataId': dataId,
      },
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> hisProcessTaskTransInfo(String procInstId) async {
    final raw = await _api.get(
      '/jeecg-boot/act/task/getHisProcessTaskTransInfo',
      query: {'procInstId': procInstId},
    );
    return _asMap(raw);
  }

  /// 整改责任人权限校验(成功=抛 ApiException 则无权限,返回 result 即通过)
  Future<bool> checkZgr(String id) async {
    try {
      await _api.get(
        '/jeecg-boot/danger/rect/tbHiddenDangerCheckRectification/checkZgr',
        query: {'id': id},
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> checkYsr(String id) async {
    try {
      await _api.get(
        '/jeecg-boot/danger/rect/tbHiddenDangerCheckRectification/checkYsr',
        query: {'id': id},
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 获取移动端表单视图 URL(通常是相对路径,用 host 拼接成完整 URL)
  Future<String> getActModeView(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRect/getActModeView',
      query: {'tbHiddenDangerCheckRectificationId': id},
    );
    if (raw is String) return raw;
    if (raw is Map) {
      final v = raw['url'] ?? raw['result'] ?? raw['message'];
      if (v is String) return v;
    }
    return '';
  }

  // ============================================================
  // 随手拍 / 隐患上报
  // ============================================================

  Future<Map<String, dynamic>> snapshotList({
    required String moduleType,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/snapshot/list',
      query: {
        'pageNo': pageNo,
        'pageSize': pageSize,
        'taskType': _taskType(moduleType),
      },
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> snapshotDetail(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/snapshot/snapshot',
      query: {'id': id},
    );
    final map = _asMap(raw);
    final records = _asList(map['records']);
    if (records.isNotEmpty && records.first is Map) {
      return (records.first as Map).cast<String, dynamic>();
    }
    return map;
  }

  Future<void> addSnapshot(Map<String, dynamic> data) {
    return _api.post('/jeecg-boot/app/snapshot/add', data: data);
  }

  // ============================================================
  // 风险分析
  // ============================================================

  Future<Map<String, dynamic>> riskObjectList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/doublecontrolprevent/riskanalysisobject/riskAnalysisObject/list',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> riskObjectDetail(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/doublecontrolprevent/riskanalysisobject/riskAnalysisObject/queryPageById',
      query: {'id': id},
    );
    final map = _asMap(raw);
    final records = _asList(map['records']);
    if (records.isNotEmpty && records.first is Map) {
      return (records.first as Map).cast<String, dynamic>();
    }
    return map;
  }

  Future<Map<String, dynamic>> riskUnitList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/doublecontrolprevent/riskanalysisunit/riskAnalysisUnit/list',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> riskUnitDetail(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/doublecontrolprevent/riskanalysisunit/riskAnalysisUnit/queryPageById',
      query: {'id': id},
    );
    final map = _asMap(raw);
    final records = _asList(map['records']);
    if (records.isNotEmpty && records.first is Map) {
      return (records.first as Map).cast<String, dynamic>();
    }
    return map;
  }

  Future<Map<String, dynamic>> riskEventList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/doublecontrolprevent/riskanalysisevent/riskAnalysisEvent/list',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> riskMeasureList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/doublecontrolprevent/riskmanagemeasure/riskManageMeasure/list',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> riskMeasureDetail(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/doublecontrolprevent/riskmanagemeasure/riskManageMeasure/queryPageById',
      query: {'id': id},
    );
    final map = _asMap(raw);
    final records = _asList(map['records']);
    if (records.isNotEmpty && records.first is Map) {
      return (records.first as Map).cast<String, dynamic>();
    }
    return map;
  }

  /// 根据风险对象 id 查询管控措施。返回 list 或 {records:[...]}。
  Future<List<Map<String, dynamic>>> riskMeasureByObject(String objectId) async {
    final raw = await _api.get(
      '/jeecg-boot/doublecontrolprevent/riskmanagemeasure/riskManageMeasure/queryByRiskAnalysisObjectId',
      query: {'id': objectId},
    );
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    if (raw is Map) {
      final records = _asList(raw['records']);
      return records
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    return const [];
  }

  // ============================================================
  // 人员列表(责任人/发现人选择)
  // ============================================================

  Future<List<Map<String, dynamic>>> peopleList({
    int pageNo = 1,
    int pageSize = 200,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/person/tbBasePersonInfo/list3',
      query: {
        'auditStatus': '2',
        'pageNo': pageNo,
        'pageSize': pageSize,
      },
    );
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    if (raw is Map) {
      final records = _asList(raw['records']);
      return records
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    return const [];
  }
}

final troubleServiceProvider = Provider<TroubleService>((ref) {
  return TroubleService(ref.read(apiClientProvider));
});
