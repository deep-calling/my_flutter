import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';
import '../core/app_state.dart';

/// 培训考试模块 API (train)
/// 覆盖:线下培训 / 学习资料 / 旧版线上培训任务 / 新版线上培训 / 在线刷题 / 在线考试 / 试卷解析
class TrainService {
  TrainService(this._api, this._ref);
  final ApiClient _api;
  final Ref _ref;

  String get _username =>
      (_ref.read(userInfoProvider)['username'] ?? '').toString();
  String get _personId =>
      (_ref.read(userInfoProvider)['personId'] ?? '').toString();

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? raw.cast<String, dynamic>() : const {};

  List<Map<String, dynamic>> _asRecords(dynamic raw) {
    final list = raw is List
        ? raw
        : (raw is Map ? (raw['records'] is List ? raw['records'] as List : const []) : const []);
    return list
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  // =========================================================
  // 线下培训
  // =========================================================

  /// 线下培训列表(type=1 待签到, type=2 已完成)
  Future<Map<String, dynamic>> offlineList({
    required String type,
    String? name,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/appList',
      query: {
        'type': type,
        'username': _username,
        'pageNo': pageNo,
        'pageSize': pageSize,
        if (name != null && name.isNotEmpty) 'name': name,
      },
    );
    return _asMap(res);
  }

  /// 培训详情(返回 records[0])
  Future<Map<String, dynamic>> trainingDetail(String id) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/trainingById',
      query: {'id': id},
    );
    final records = _asRecords(_asMap(res)['records']);
    return records.isNotEmpty ? records.first : _asMap(res);
  }

  /// 签到
  Future<void> signTraining(String trainingId) async {
    await _api.post(
      '/jeecg-boot/app/edu/new/sign',
      data: {'trainingId': trainingId, 'username': _username},
    );
  }

  // =========================================================
  // 学习资料(旧版在线学习)
  // =========================================================

  Future<List<Map<String, dynamic>>> fileTypeDict() async {
    final res = await _api.get('/jeecg-boot/app/edu/new/fileTypeDict');
    return (res is List)
        ? res.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
        : const [];
  }

  Future<List<Map<String, dynamic>>> typeDict() async {
    final res = await _api.get('/jeecg-boot/app/edu/new/typeDict');
    return (res is List)
        ? res.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
        : const [];
  }

  Future<Map<String, dynamic>> onlineLearningList({
    String? fileType,
    String? type,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/onlineLearning',
      query: {
        'userId': _personId,
        'pageNo': pageNo,
        'pageSize': pageSize,
        if (fileType != null && fileType.isNotEmpty) 'fileType': fileType,
        if (type != null && type.isNotEmpty) 'type': type,
      },
    );
    return _asMap(res);
  }

  /// 提交学习记录
  Future<void> submitLearningRecord({
    required String materialId,
    required int xs,
    String? zl,
  }) async {
    await _api.post(
      '/jeecg-boot/app/edu/new/learning',
      data: {
        'materialId': materialId,
        'xs': xs,
        'username': _username,
        if (zl != null && zl.isNotEmpty) 'zl': zl,
      },
    );
  }

  // =========================================================
  // 线上培训任务(旧版)
  // =========================================================

  Future<Map<String, dynamic>> trainingTaskList({
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/trainingTask',
      query: {
        'pxr': _personId,
        'pageNo': pageNo,
        'pageSize': pageSize,
        'column': 'wcqk',
        'order': 'desc',
      },
    );
    return _asMap(res);
  }

  Future<void> submitTaskRecord(Map<String, dynamic> data) async {
    await _api.post('/jeecg-boot/app/edu/new/task', data: data);
  }

  // =========================================================
  // 新版线上培训
  // =========================================================

  Future<Map<String, dynamic>> learnListNew({
    String? jhmc,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/appLearnList',
      query: {
        'userId': _personId,
        'pageNo': pageNo,
        'pageSize': pageSize,
        if (jhmc != null && jhmc.isNotEmpty) 'jhmc': jhmc,
      },
    );
    return _asMap(res);
  }

  Future<Map<String, dynamic>> queryLearnRecord(String id) async {
    final res = await _api.get(
      '/jeecg-boot/edunew/task/tbEduTrainingTask/queryById',
      query: {'id': id},
    );
    return _asMap(res);
  }

  Future<void> tempSaveLearnRecord(Map<String, dynamic> data) async {
    await _api.put(
      '/jeecg-boot/edunew/task/tbEduTrainingTask/temporary',
      data: data,
    );
  }

  Future<void> saveLearnRecord(Map<String, dynamic> data) async {
    await _api.put(
      '/jeecg-boot/edunew/task/tbEduTrainingTask/edit',
      data: data,
    );
  }

  // =========================================================
  // 在线刷题
  // =========================================================

  Future<Map<String, dynamic>> brushList({
    String? name,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/brushList',
      query: {
        'username': _username,
        'pageNo': pageNo,
        'pageSize': pageSize,
        if (name != null && name.isNotEmpty) 'name': name,
      },
    );
    return _asMap(res);
  }

  Future<Map<String, dynamic>> brushCompleteList({
    String? name,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/brushCompleteList',
      query: {
        'username': _username,
        'pageNo': pageNo,
        'pageSize': pageSize,
        if (name != null && name.isNotEmpty) 'name': name,
      },
    );
    return _asMap(res);
  }

  // =========================================================
  // 在线考试
  // =========================================================

  Future<Map<String, dynamic>> examList({
    required String type,
    String? name,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/examList',
      query: {
        'type': type,
        'username': _username,
        'pageNo': pageNo,
        'pageSize': pageSize,
        if (name != null && name.isNotEmpty) 'name': name,
      },
    );
    return _asMap(res);
  }

  /// 获取试卷题目
  Future<Map<String, dynamic>> examItems({
    required String testPaperId,
    required String examId,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/examItemsById',
      query: {
        'id': testPaperId,
        'examId': examId,
        'username': _username,
      },
    );
    return _asMap(res);
  }

  /// 确认单题答案(后端为 GET)
  Future<Map<String, dynamic>> confirmAnswer({
    required String questionId,
    required String examId,
    required String score,
    required String choose,
    String? resultId,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/confirm',
      query: {
        'questionId': questionId,
        'examId': examId,
        'score': score,
        'choose': choose,
        'username': _username,
        if (resultId != null && resultId.isNotEmpty) 'resultId': resultId,
      },
    );
    return _asMap(res);
  }

  /// 交卷
  Future<void> submitExam({
    required String examId,
    String? resultId,
  }) async {
    await _api.post(
      '/jeecg-boot/app/edu/new/assignment',
      data: {
        'examId': examId,
        'username': _username,
        if (resultId != null && resultId.isNotEmpty) 'resultId': resultId,
      },
    );
  }

  // =========================================================
  // 考试结果 / 详情
  // =========================================================

  Future<Map<String, dynamic>> examDetails({
    required String examId,
    String? resultId,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/examDetails',
      query: {
        'examId': examId,
        'username': _username,
        if (resultId != null && resultId.isNotEmpty) 'resultId': resultId,
      },
    );
    return _asMap(res);
  }

  Future<Map<String, dynamic>> examItemDetails({
    String? examId,
    String? resultId,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/examItemDetails',
      query: {
        'username': _username,
        'pageNo': pageNo,
        'pageSize': pageSize,
        if (examId != null && examId.isNotEmpty) 'examId': examId,
        if (resultId != null && resultId.isNotEmpty) 'resultId': resultId,
      },
    );
    return _asMap(res);
  }

  Future<Map<String, dynamic>> brushItemDetails({
    required String resultId,
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/edu/new/brushExamItemDetails',
      query: {
        'username': _username,
        'resultId': resultId,
        'pageNo': pageNo,
        'pageSize': pageSize,
      },
    );
    return _asMap(res);
  }
}

final trainServiceProvider = Provider<TrainService>(
  (ref) => TrainService(ref.read(apiClientProvider), ref),
);
