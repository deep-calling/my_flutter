import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/trouble_service.dart';
import '../../widgets/detail_widgets.dart';

class TaskDetailPage extends ConsumerStatefulWidget {
  const TaskDetailPage({
    super.key,
    required this.moduleType,
    required this.recordId,
  });

  final String moduleType;
  final String recordId;

  @override
  ConsumerState<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends ConsumerState<TaskDetailPage> {
  Map<String, dynamic> _info = {};
  bool _loading = true;

  bool get _isBbzrz => widget.moduleType == 'bbzrz';
  String get _pathPrefix => _isBbzrz ? '/troublebbzrz' : '/trouble';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final detail =
          await ref.read(troubleServiceProvider).taskDetail(widget.recordId);
      if (!mounted) return;
      setState(() {
        _info = detail;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('加载失败: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final jczt = _info['jczt']?.toString() ?? '';
    final canAct = jczt == '1' || jczt == '4';
    final id = _info['id']?.toString() ?? widget.recordId;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('任务详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 20),
                children: [
                  DetailSection(
                    title: '基本信息',
                    rows: [
                      ReadonlyRow('任务编号', _s('rwbh')),
                      ReadonlyRow('任务名称', _s('rwmc')),
                      ReadonlyRow('检查类型', _s('jclx_dictText')),
                      ReadonlyRow('检查组成员', _s('jczcy_dictText')),
                      ReadonlyRow('受检部门', _s('sjbm_dictText')),
                      ReadonlyRow(
                          '风险分析对象名称', _s('riskAnalysisObjectId_dictText')),
                      ReadonlyRow(
                          '风险分析单元名称', _s('riskAnalysisUnitId_dictText')),
                      ReadonlyRow(
                          '风险分析事件名称', _s('riskAnalysisEventId_dictText')),
                      ReadonlyRow(
                          '风险管控措施', _s('riskManageMeasureId_dictText')),
                      ReadonlyRow('隐患排查内容', _s('hiddenDangerCheckContent')),
                      ReadonlyRow('检查人', _s('jcr_dictText')),
                      ReadonlyRow('创建时间', _s('createTime')),
                      ReadonlyRow(
                          '巡检周期',
                          '${_s('checkCycle')} ${_s('checkCycleUnit_dictText')}'
                              .trim()),
                    ],
                  ),
                  if (canAct)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 30, 16, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => context.push(
                                  '$_pathPrefix/tasks/check_finish?id=$id'),
                              child: const Text('检查结论'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => context.push(
                                  '$_pathPrefix/tasks/report?id=$id'),
                              child: const Text('隐患上报'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: OutlinedButton(
                      onPressed: () => context.push(
                          '$_pathPrefix/tasks/list?recordId=$id'),
                      child: const Text('检查条目列表'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  String _s(String k) {
    final v = _info[k];
    if (v == null) return '';
    return v.toString();
  }
}
