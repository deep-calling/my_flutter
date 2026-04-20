import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';

/// 安全风险分区分级(security)API
/// 覆盖:风险研判 / 应急卡 / 应知卡 / 承诺卡 / 管控清单 / 辨识清单 /
/// 管控方法(hazop/jha/lopa/scl) / 风险点台账 / 风险分区台账 +
/// 研判流程(startMutilProcess / bizProcessNodeInfo / processComplete 等)
class SecurityService {
  SecurityService(this._api);
  final ApiClient _api;

  static const _announcementFlowCode = 'dev_tb_security_announcement_001';
  static const _announcementFormUrl =
      'scy/security/announcement/modules/TbSecurityAnnouncementForm';

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? raw.cast<String, dynamic>() : const {};

  List<dynamic> _asList(dynamic raw) => raw is List ? raw : const [];

  Map<String, dynamic> _firstRecord(Map<String, dynamic> map) {
    final records = _asList(map['records']);
    if (records.isNotEmpty && records.first is Map) {
      return (records.first as Map).cast<String, dynamic>();
    }
    return map;
  }

  List<Map<String, dynamic>> _asRecords(dynamic raw) {
    final list = raw is List ? raw : _asList((raw is Map) ? raw['records'] : null);
    return list
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  // ============================================================
  // 风险研判 (announcement) + 工作流
  // ============================================================

  Future<Map<String, dynamic>> announcementList({
    required int pageNo,
    int pageSize = 10,
    String ypdw = '1',
    String? bizTaskType,
  }) async {
    final query = <String, dynamic>{
      'pageNo': pageNo,
      'pageSize': pageSize,
      'ypdw': ypdw,
    };
    if (bizTaskType != null && bizTaskType.isNotEmpty) {
      query['bizTaskType'] = bizTaskType;
    }
    final raw = await _api.get('/jeecg-boot/app/risk/announcementList', query: query);
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> queryAnnouncementById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryAnnouncementById',
      query: {'id': id},
    );
    return _firstRecord(_asMap(raw));
  }

  /// 新增研判,返回生成的 id(后端通常直接返回 id 字符串)
  Future<String> addAnnouncement(Map<String, dynamic> data) async {
    final raw = await _api.post('/jeecg-boot/app/risk/addAnnouncement', data: data);
    if (raw is String) return raw;
    if (raw is Map) {
      final id = raw['id'] ?? raw['result'];
      if (id is String) return id;
    }
    return '';
  }

  Future<List<Map<String, dynamic>>> yesNoDict() async {
    final raw = await _api.get('/jeecg-boot/sys/dict/getDictItems/yes_no');
    return _asRecords(raw);
  }

  Future<List<Map<String, dynamic>>> securityLevelDict() async {
    final raw = await _api.get('/jeecg-boot/sys/dict/getDictItems/tb_security_fxjb');
    return _asRecords(raw);
  }

  Future<List<Map<String, dynamic>>> personList({
    int pageNo = 1,
    int pageSize = 200,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/person/tbBasePersonInfo/list3',
      query: {'auditStatus': '2', 'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asRecords(raw);
  }

  // 流程相关(对齐 uniapp pages/security/read/add.vue 的 flowCode)
  Future<void> startMutilProcess({required String id}) {
    return _api.post(
      '/jeecg-boot/act/process/extActProcess/startMutilProcess',
      data: {
        'flowCode': _announcementFlowCode,
        'id': id,
        'formUrl': _announcementFormUrl,
      },
    );
  }

  Future<Map<String, dynamic>> bizProcessNodeInfo(String dataId) async {
    final raw = await _api.get(
      '/jeecg-boot/act/process/extActProcessNode/getBizProcessNodeInfo',
      query: {'flowCode': _announcementFlowCode, 'dataId': dataId},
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
      query: {'flowCode': _announcementFlowCode, 'dataId': dataId},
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

  /// taskKey -> 移动端表单视图(通常 URL 字符串;也可能 json)
  Future<String> getActModeView(String taskKey) async {
    final raw = await _api.get(
      '/jeecg-boot/app/dangerRect/getActModeView',
      query: {'taskKey': taskKey},
    );
    if (raw is String) return raw;
    if (raw is Map) {
      final v = raw['url'] ?? raw['result'] ?? raw['message'];
      if (v is String) return v;
    }
    return '';
  }

  Future<void> processComplete(Map<String, dynamic> data) {
    return _api.post('/jeecg-boot/act/task/processComplete', data: data);
  }

  // ============================================================
  // 应急卡 / 应知卡 / 承诺卡
  // ============================================================

  Future<Map<String, dynamic>> emergencyCardList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/emergencyCardList',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> queryEmergencyCardById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryEmergencyCardById',
      query: {'id': id},
    );
    return _firstRecord(_asMap(raw));
  }

  Future<Map<String, dynamic>> knowCardList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/knowCardList',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> queryKnowCardById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryKnowCardById',
      query: {'id': id},
    );
    return _firstRecord(_asMap(raw));
  }

  Future<Map<String, dynamic>> commitmentCardList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/commitmentCardList',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> queryCommitmentCardById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryCommitmentCardById',
      query: {'id': id},
    );
    return _firstRecord(_asMap(raw));
  }

  // ============================================================
  // 管控清单 / 辨识清单
  // ============================================================

  Future<Map<String, dynamic>> controlList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/controlList',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> identifyList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/identifyList',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  /// 管控/辨识清单详情:返回 {title, method, dataIndex, list:[]}
  Future<Map<String, dynamic>> queryIdentifyById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryIdentifyById',
      query: {'id': id},
    );
    return _asMap(raw);
  }

  // ============================================================
  // 管控方法(hazop/jha/lopa/scl)
  // ============================================================

  Future<List<Map<String, dynamic>>> queryMethodData({
    required String method,
    required String id,
  }) async {
    final path = _methodDataPath(method);
    final raw = await _api.get(path, query: {'id': id});
    return _asRecords(raw);
  }

  Future<Map<String, dynamic>> queryMethodPageById({
    required String method,
    required String id,
  }) async {
    final path = _methodPagePath(method);
    final raw = await _api.get(path, query: {'id': id});
    return _firstRecord(_asMap(raw));
  }

  String _methodDataPath(String method) {
    switch (method.toLowerCase()) {
      case 'hazop':
        return '/jeecg-boot/app/risk/queryHazopData';
      case 'jha':
        return '/jeecg-boot/app/risk/queryJhaData';
      case 'lopa':
        return '/jeecg-boot/app/risk/queryLopaData';
      case 'scl':
        return '/jeecg-boot/app/risk/querySclData';
    }
    return '/jeecg-boot/app/risk/queryHazopData';
  }

  String _methodPagePath(String method) {
    switch (method.toLowerCase()) {
      case 'hazop':
        return '/jeecg-boot/app/risk/queryHazopPageById';
      case 'jha':
        return '/jeecg-boot/app/risk/queryJhaPageById';
      case 'lopa':
        return '/jeecg-boot/app/risk/queryLopaPageById';
      case 'scl':
        return '/jeecg-boot/app/risk/querySclPageById';
    }
    return '/jeecg-boot/app/risk/queryHazopPageById';
  }

  // ============================================================
  // 风险点 / 风险分区台账
  // ============================================================

  Future<Map<String, dynamic>> riskPointList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/pointList',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> queryPointPageById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryPointPageById',
      query: {'id': id},
    );
    return _firstRecord(_asMap(raw));
  }

  /// 风险点详情:风险等级最高级被数据 — 返回 {maxRisk:{...}}
  Future<Map<String, dynamic>> queryMaxRiskById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryMaxRiskById',
      query: {'id': id},
    );
    final map = _asMap(raw);
    final mr = map['maxRisk'];
    if (mr is Map) return mr.cast<String, dynamic>();
    return map;
  }

  Future<Map<String, dynamic>> riskZoningList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/zoningList',
      query: {'pageNo': pageNo, 'pageSize': pageSize},
    );
    return _asMap(raw);
  }

  Future<Map<String, dynamic>> queryZoningById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryZoningById',
      query: {'id': id},
    );
    return _firstRecord(_asMap(raw));
  }

  Future<List<Map<String, dynamic>>> queryRecordsPageById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryRecordsPageById',
      query: {'id': id},
    );
    return _asRecords(raw);
  }

  Future<Map<String, dynamic>> queryRiskLevelVoById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryRiskLevelVoById',
      query: {'id': id},
    );
    return _asMap(raw);
  }

  Future<List<Map<String, dynamic>>> queryFactorsPageById(String id) async {
    final raw = await _api.get(
      '/jeecg-boot/app/risk/queryFactorsPageById',
      query: {'id': id},
    );
    return _asRecords(raw);
  }
}

final securityServiceProvider = Provider<SecurityService>((ref) {
  return SecurityService(ref.read(apiClientProvider));
});
