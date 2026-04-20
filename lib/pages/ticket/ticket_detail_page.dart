import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:signature/signature.dart';

import '../../core/api_client_provider.dart';
import '../../core/app_state.dart';
import '../../core/config.dart';
import '../../services/ticket_service.dart';
import '../../widgets/image_upload.dart';
import 'config.dart';

/// 作业票详情页 —— 6 宫格 + 6 步流程 + 摄像头列表,所有类型共用。
///
/// 路由参数:
/// - id: 作业票 id
/// - type: 后端类型值(3/4/5/7/8/10/11/12)
class TicketDetailPage extends ConsumerStatefulWidget {
  const TicketDetailPage({
    super.key,
    required this.ticketId,
    required this.typeValue,
  });
  final String ticketId;
  final String typeValue;

  @override
  ConsumerState<TicketDetailPage> createState() => _TicketDetailPageState();
}

const Map<String, IconData> _stepIcons = {
  'info': Icons.info_outline,
  'detection': Icons.science_outlined,
  'assessment': Icons.security_outlined,
  'clarification': Icons.record_voice_over_outlined,
  'approval': Icons.approval_outlined,
  'acceptance': Icons.check_circle_outline,
};

class _TicketDetailPageState extends ConsumerState<TicketDetailPage> {
  late final TicketTypeConfig _config;
  Map<String, dynamic> _info = {};
  int _currentStep = 0;
  List<Map<String, dynamic>> _cameras = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final cfg = getConfigByTypeValue(widget.typeValue);
    if (cfg == null) {
      _config = ticketTypes['DH']!;
    } else {
      _config = cfg;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final svc = ref.read(ticketServiceProvider);
      final info = await svc.ticketDetail(
        queryPath: _config.queryPath,
        ticketId: widget.ticketId,
      );
      _info = info;
      final step = int.tryParse('${info['step'] ?? 1}') ?? 1;
      _currentStep = (step - 1).clamp(0, 5);

      // 证书编号反查
      for (final code in ['dhzsbh', 'jhrzsbh']) {
        final ids = '${info[code] ?? ''}';
        if (ids.isEmpty) continue;
        final list = ids.split(',').where((x) => x.isNotEmpty).toList();
        if (list.isEmpty) continue;
        try {
          final rows = await svc.getTableData({
            'table': 'tb_base_certificate',
            'columns': 'GROUP_CONCAT(zsbh) zsbh',
            'limits': " id in ('${list.join("','")}')",
          });
          if (rows.isNotEmpty && rows.first['zsbh'] != null) {
            _info['${code}_text'] = rows.first['zsbh'];
          } else {
            _info['${code}_text'] = ids;
          }
        } catch (_) {
          _info['${code}_text'] = ids;
        }
      }

      // 摄像头
      try {
        final cams = await svc.getCameraUrl({
          'id': widget.ticketId,
          'zylb': widget.typeValue,
        });
        _cameras = cams;
      } catch (_) {}
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _canEnterStep(int idx) => idx == 0 || (idx - 1) <= _currentStep;

  Future<void> _showSection(int idx) async {
    if (!_canEnterStep(idx)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先完成前序步骤')),
      );
      return;
    }
    Widget content;
    final label = idx == 1 && _config.analysisTitle.isNotEmpty
        ? _config.analysisTitle
        : detailSteps[idx].label;
    if (idx == 0) {
      content = _InfoSection(config: _config, info: _info);
    } else if (idx == 1) {
      content = _DetectionSection(
        config: _config,
        ticketId: widget.ticketId,
        sfxyKey: _analysisRadioKey(),
        analysisDefault: _config.analysisDefault,
        info: _info,
        onAnyChange: _load,
      );
    } else if (idx == 2) {
      content = _AssessmentSection(
        config: _config,
        ticketId: widget.ticketId,
        info: _info,
        onAnyChange: _load,
      );
    } else if (idx == 3) {
      content = _SignListSection(
        kind: 'confess',
        config: _config,
        ticketId: widget.ticketId,
        step: int.tryParse('${_info['step'] ?? 0}') ?? 0,
        onAnyChange: _load,
      );
    } else if (idx == 4) {
      content = _SignListSection(
        kind: 'approve',
        config: _config,
        ticketId: widget.ticketId,
        step: int.tryParse('${_info['step'] ?? 0}') ?? 0,
        info: _info,
        onAnyChange: _load,
      );
    } else {
      content = _AcceptanceSection(
        config: _config,
        ticketId: widget.ticketId,
        step: int.tryParse('${_info['step'] ?? 0}') ?? 0,
        info: _info,
        onAnyChange: _load,
      );
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.86,
        // ScaffoldMessenger + Scaffold 放在 FractionallySizedBox 内部,
        // 不改变浮窗尺寸的前提下,让 section 里的 showSnackBar
        // 命中浮窗本地 messenger,避免 toast 跑到下层页面被挡住。
        child: ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: Colors.white,
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(child: content),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _analysisRadioKey() {
    switch (_config.code) {
      case 'DH':
        return 'sfxyaqjc';
      case 'SXKJ':
        return 'sfxysxkjfx';
      case 'LSYD':
        return 'sfxylsydfx';
      case 'MBCD':
        return 'sfxymbcdfx';
      case 'DL':
        return 'sfxydlfx';
      case 'DT':
        return 'sfxydtfx';
      default:
        return 'sfxyaqjc';
    }
  }

  // ==========================================================
  // 开始 / 暂停 / 完成
  // ==========================================================

  Future<void> _begin() async {
    final username = ref.read(userInfoProvider)['username'] ?? '';
    try {
      await ref.read(ticketServiceProvider).checkBeginBtn(
            apiPrefix: _config.apiPrefix,
            ticketId: widget.ticketId,
            username: '$username',
          );
      await ref.read(ticketServiceProvider).beginTicket(
            apiPrefix: _config.apiPrefix,
            ticketId: widget.ticketId,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('作业已开始')),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('操作失败: $e')),
      );
    }
  }

  Future<void> _pause() async {
    try {
      await ref.read(ticketServiceProvider).pauseTicket(
            apiPrefix: _config.apiPrefix,
            ticketId: widget.ticketId,
          );
      if (!mounted) return;
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('操作失败: $e')),
      );
    }
  }

  Future<void> _complete() async {
    try {
      await ref.read(ticketServiceProvider).completeTicket(
            apiPrefix: _config.apiPrefix,
            ticketId: widget.ticketId,
          );
      if (!mounted) return;
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('操作失败: $e')),
      );
    }
  }

  // ==========================================================
  // UI
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text('${_config.name} · 详情')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F7),
      appBar: AppBar(title: Text('${_config.name} · 详情')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            _buildStepIndicator(),
            const SizedBox(height: 8),
            _buildGrid(),
            const SizedBox(height: 8),
            _buildCameraCard(),
            const SizedBox(height: 12),
            _buildActionButtons(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          for (int i = 0; i < detailSteps.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color:
                          i <= _currentStep ? Colors.blue : Colors.grey[400],
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    i == 1 && _config.analysisTitle.isNotEmpty
                        ? _config.analysisTitle
                        : detailSteps[i].label,
                    style: TextStyle(
                      fontSize: 10,
                      color: i <= _currentStep
                          ? Colors.blue
                          : Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            if (i < detailSteps.length - 1)
              Container(
                width: 12,
                height: 1,
                color: i < _currentStep ? Colors.blue : Colors.grey[300],
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildGrid() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          for (final start in [0, 3])
            Row(
              children: [
                for (int i = start; i < start + 3; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => _showSection(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          children: [
                            Icon(
                              _stepIcons[detailSteps[i].icon] ??
                                  Icons.circle_outlined,
                              size: 32,
                              color: Colors.blue,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              i == 1 && _config.analysisTitle.isNotEmpty
                                  ? _config.analysisTitle
                                  : detailSteps[i].label,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildCameraCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '摄像头',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          if (_cameras.isEmpty)
            const Text('未配置摄像头', style: TextStyle(color: Colors.grey))
          else
            for (final c in _cameras)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('相机编码: ${c['cameraCode'] ?? ''}'),
                          Text(
                            '安装位置: ${c['location'] ?? ''}',
                            style: const TextStyle(
                              color: Color(0xFF666666),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.play_circle_outline,
                      color: Colors.blue,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    final step = int.tryParse('${_info['step'] ?? 0}') ?? 0;
    final approval = '${_info['approvalStatus'] ?? ''}';
    final begin = _info['beginTime'] ?? _info['dhBeginTime'];
    final pause = '${_info['pauseStatus'] ?? ''}';
    final complete = '${_info['completeStatus'] ?? ''}';

    final buttons = <Widget>[];
    if (step == 5 && approval == '1') {
      if (begin == null || '$begin'.isEmpty) {
        buttons.add(
          ElevatedButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('开始作业'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: _begin,
          ),
        );
      } else if (pause == '1') {
        buttons.add(
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: _pause,
            child: const Text('继续作业', style: TextStyle(color: Colors.white)),
          ),
        );
      } else if (complete != '1') {
        buttons
          ..add(
            OutlinedButton(
              onPressed: _pause,
              child: const Text('暂停作业'),
            ),
          )
          ..add(const SizedBox(width: 12))
          ..add(
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: _complete,
              child: const Text('完成作业', style: TextStyle(color: Colors.white)),
            ),
          );
      }
    }

    if (buttons.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: buttons,
      ),
    );
  }
}

// ============================================================
// 基本信息
// ============================================================

class _InfoSection extends StatelessWidget {
  const _InfoSection({required this.config, required this.info});
  final TicketTypeConfig config;
  final Map<String, dynamic> info;

  String _value(FieldDef f) {
    if (f.key == 'dhzsbh' || f.key == 'jhrzsbh') {
      final v = info['${f.key}_text'];
      if (v != null && '$v'.isNotEmpty) return '$v';
    }
    final dict = info['${f.key}_dictText'];
    if (dict != null && '$dict'.isNotEmpty) return '$dict';
    final raw = info[f.key];
    return raw == null ? '' : '$raw';
  }

  @override
  Widget build(BuildContext context) {
    final fields = getDetailDisplayFields(config);
    return ListView(
      children: [
        for (final f in fields)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 130,
                  child: Text(
                    f.label,
                    style: const TextStyle(color: Color(0xFF888888)),
                  ),
                ),
                Expanded(
                  child: Text(
                    _value(f).isEmpty ? '-' : _value(f),
                    style: const TextStyle(color: Color(0xFF333333)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ============================================================
// 安全分析
// ============================================================

class _DetectionSection extends ConsumerStatefulWidget {
  const _DetectionSection({
    required this.config,
    required this.ticketId,
    required this.sfxyKey,
    required this.analysisDefault,
    required this.info,
    required this.onAnyChange,
  });
  final TicketTypeConfig config;
  final String ticketId;
  final String sfxyKey;
  final String analysisDefault;
  final Map<String, dynamic> info;
  final Future<void> Function() onAnyChange;

  @override
  ConsumerState<_DetectionSection> createState() =>
      _DetectionSectionState();
}

class _DetectionSectionState extends ConsumerState<_DetectionSection> {
  List<Map<String, dynamic>> _items = const [];
  bool _permissions = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(ticketServiceProvider).getInspectionById(
            apiPrefix: widget.config.apiPrefix,
            ticketId: widget.ticketId,
          );
      final data = res['data'];
      final permissions = res['permissions'];
      _items = data is List
          ? data
              .whereType<Map>()
              .map((e) => e.cast<String, dynamic>())
              .toList()
          : const [];
      _permissions = permissions == true;
    } catch (_) {
      _items = const [];
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    try {
      await ref.read(ticketServiceProvider).submitInspection(
            apiPrefix: widget.config.apiPrefix,
            ticketId: widget.ticketId,
          );
      if (!mounted) return;
      // 对齐 uniapp detection.vue submitAssessment:提交后留在面板,
      // 刷新本地列表 + 通知父页面重取详情,不关闭浮窗。
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('提交成功')),
      );
      await _load();
      await widget.onAnyChange();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('提交失败: $e')),
      );
    }
  }

  Future<void> _openForm([Map<String, dynamic>? existing]) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _DetectionFormPage(
          config: widget.config,
          ticketId: widget.ticketId,
          existing: existing,
        ),
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final need = '${widget.info[widget.sfxyKey] ?? widget.analysisDefault}' ==
        '1';
    if (!need) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('不需要进行分析!', style: TextStyle(color: Colors.grey)),
        ),
      );
    }
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    // 对齐 uniapp detection.vue:
    //   - 顶部三列表头 `分析点 / 分析人 / 分析时间`
    //   - 每条单行 cell:左 fxdmc,右 fxrName + submitTime
    //   - 点击任意条目都进入编辑(权限校验由后端在 edit/add 时把关)
    //   - 底部两个按钮:`添加安全检测` / `提交`,文案与 uniapp 完全一致
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Text(
            '安全检测',
            style: TextStyle(fontSize: 14, color: Color(0xFF666666)),
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: const Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  '分析点',
                  style: TextStyle(fontSize: 13, color: Color(0xFF333333)),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  '分析人',
                  style: TextStyle(fontSize: 13, color: Color(0xFF333333)),
                ),
              ),
              Expanded(
                flex: 4,
                child: Text(
                  '分析时间',
                  style: TextStyle(fontSize: 13, color: Color(0xFF333333)),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _items.isEmpty
              ? const Center(child: Text('暂无分析数据'))
              : ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final it = _items[i];
                    return InkWell(
                      // 对齐 uniapp detection.vue:点击任意条目直接进入编辑弹窗,
                      // 是否允许保存由后端 editInspection 接口兜底校验。
                      onTap: () => _permissions
                          ? _openForm(it)
                          : _showDetail(context, it),
                      child: Container(
                        color: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                '${it['fxdmc'] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF333333),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                '${it['fxrName'] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF666666),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Text(
                                '${it['submitTime'] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF999999),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        // 对齐 uniapp detection.vue:
        //   添加按钮  —— `v-if="permissions && aqjc == 1"`
        //   提交按钮  —— `v-if="permissions && aqjc == 1 && list.length > 0"`
        // 只要后端还把 permissions 置为 true(默认在验收完成前都保持 true),
        // 就一直露出"添加安全检测";本地 step 不再提前隐藏按钮。
        if (_permissions)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.add),
                      onPressed: () => _openForm(),
                      label: const Text('添加安全检测'),
                    ),
                  ),
                  if (_items.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submit,
                        child: const Text('提交'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _showDetail(BuildContext ctx, Map<String, dynamic> it) {
    final specs =
        _detectionExtraFields[widget.config.code] ?? const <_DetectionFieldSpec>[];
    showDialog<void>(
      context: ctx,
      builder: (c) => AlertDialog(
        title: Text('分析点: ${it['fxdmc'] ?? ''}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('分析人: ${it['fxrName'] ?? '-'}'),
              for (final s in specs)
                if (s.kind != _DetectionFieldKind.photos)
                  Text('${s.label}: ${it[s.key] ?? '-'}'),
              Text('分析结果: ${it['fxjg'] ?? '-'}'),
              Text('备注: ${it['remark'] ?? '-'}'),
              Text('提交时间: ${it['submitTime'] ?? '-'}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}

// 各类作业的安全检测表单字段(与 uniapp jobTicket / jobTicketProcess 下各
// detection.vue 的 form 对象 1:1 对齐)。fxdmc / fxrName / fxjg / remark /
// photo / signArea 为所有类型共有,这里只声明差异字段。
enum _DetectionFieldKind { text, photos }

class _DetectionFieldSpec {
  const _DetectionFieldSpec(this.key, this.label,
      [this.kind = _DetectionFieldKind.text]);
  final String key;
  final String label;
  final _DetectionFieldKind kind;
}

const Map<String, List<_DetectionFieldSpec>> _detectionExtraFields = {
  'DH': [
    _DetectionFieldSpec('dbxqt', '代表性气体'),
  ],
  // 受限空间气体分析:两组有毒有害气体 + 两组可燃气体 + 氧含量 + 部位。
  'SXKJ': [
    _DetectionFieldSpec('ydyhjz1', '有毒有害气体名称'),
    _DetectionFieldSpec('ydyhjzhgbz1', '有毒有害气体合格标准'),
    _DetectionFieldSpec('ydyhjzsj1', '有毒有害气体数据'),
    _DetectionFieldSpec('ydyhjz2', '有毒有害气体名称'),
    _DetectionFieldSpec('ydyhjzhgbz2', '有毒有害气体合格标准'),
    _DetectionFieldSpec('ydyhjzsj2', '有毒有害气体数据'),
    _DetectionFieldSpec('krq1', '可燃气体名称'),
    _DetectionFieldSpec('krqhgbz1', '可燃气体合格标准'),
    _DetectionFieldSpec('krqsj1', '可燃气体数据'),
    _DetectionFieldSpec('krq2', '可燃气体名称'),
    _DetectionFieldSpec('krqhgbz2', '可燃气体合格标准'),
    _DetectionFieldSpec('krqsj2', '可燃气体数据'),
    _DetectionFieldSpec('yhl', '氧含量'),
    _DetectionFieldSpec('bw', '部位'),
  ],
  'GC': [
    _DetectionFieldSpec('krqt', '可燃气体'),
    _DetectionFieldSpec('krqtcf', '可燃气体成分'),
    _DetectionFieldSpec('yq', '氧气'),
    _DetectionFieldSpec('ydqt', '有毒气体'),
    _DetectionFieldSpec('ydqtcf', '有毒气体成分'),
  ],
  'DZ': [
    _DetectionFieldSpec('krqt', '可燃气体'),
    _DetectionFieldSpec('krqtcf', '可燃气体成分'),
    _DetectionFieldSpec('yq', '氧气'),
    _DetectionFieldSpec('ydqt', '有毒气体'),
    _DetectionFieldSpec('ydqtcf', '有毒气体成分'),
  ],
  'LSYD': [
    _DetectionFieldSpec('krqt', '可燃气体'),
  ],
  'MBCD': [
    _DetectionFieldSpec('mbwzt', '盲板位置图', _DetectionFieldKind.photos),
    _DetectionFieldSpec('mbbh', '盲板编号'),
  ],
  'DL': [
    _DetectionFieldSpec('sytphoto', '断路地段示意图', _DetectionFieldKind.photos),
  ],
  'DT': [
    _DetectionFieldSpec('zyfw', '作业范围'),
    _DetectionFieldSpec('zysd', '作业深度'),
    _DetectionFieldSpec('zymj', '作业面积'),
    _DetectionFieldSpec('zynr', '作业内容'),
    _DetectionFieldSpec('zyfs', '作业方式'),
    _DetectionFieldSpec('zyjt', '作业简图', _DetectionFieldKind.photos),
  ],
};

class _DetectionFormPage extends ConsumerStatefulWidget {
  const _DetectionFormPage({
    required this.config,
    required this.ticketId,
    this.existing,
  });
  final TicketTypeConfig config;
  final String ticketId;
  final Map<String, dynamic>? existing;

  @override
  ConsumerState<_DetectionFormPage> createState() =>
      _DetectionFormPageState();
}

class _DetectionFormPageState extends ConsumerState<_DetectionFormPage> {
  late final bool _isEdit = widget.existing != null;
  final Map<String, dynamic> _form = {};
  late final SignatureController _signCtrl;
  final GlobalKey<ImageUploadState> _photoKey = GlobalKey<ImageUploadState>();
  // 各 photo 类字段(如 MBCD 的 mbwzt、DL 的 sytphoto、DT 的 zyjt)单独的
  // ImageUpload 控件 key,按 spec.key 索引。
  final Map<String, GlobalKey<ImageUploadState>> _extraPhotoKeys = {};
  late final List<_DetectionFieldSpec> _extraSpecs;
  bool _saving = false;
  bool _confirmingSign = false;
  List<Map<String, dynamic>> _peoples = const [];

  @override
  void initState() {
    super.initState();
    _signCtrl = SignatureController(
      penStrokeWidth: 2,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );
    _extraSpecs =
        _detectionExtraFields[widget.config.code] ?? const <_DetectionFieldSpec>[];
    final d = widget.existing ?? const <String, dynamic>{};
    for (final k in [
      'id',
      'fxdmc',
      'fxr',
      'fxrName',
      'fxjg',
      'remark',
      'photo',
      'signArea',
    ]) {
      _form[k] = '${d[k] ?? ''}';
    }
    for (final s in _extraSpecs) {
      _form[s.key] = '${d[s.key] ?? ''}';
      if (s.kind == _DetectionFieldKind.photos) {
        _extraPhotoKeys[s.key] = GlobalKey<ImageUploadState>();
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPeoples());
  }

  Future<void> _loadPeoples() async {
    try {
      final list = await ref
          .read(ticketServiceProvider)
          .getDetectionPeopleList();
      if (!mounted) return;
      setState(() => _peoples = list);
    } catch (_) {}
  }

  /// 选分析人(对齐 uniapp detection.vue 的 bottom sheet 人员选择)。
  /// uniapp 同时把 `peoples[i].id` 存进 fxr、`peoples[i].xm` 存进 fxrName。
  Future<void> _pickPerson() async {
    if (_peoples.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('分析人列表加载中或为空')),
      );
      return;
    }
    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 48,
              alignment: Alignment.center,
              child: const Text('选择分析人',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500)),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _peoples.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (c, i) {
                  final p = _peoples[i];
                  final name = '${p['xm'] ?? p['realname'] ?? ''}';
                  return ListTile(
                    title: Text(name),
                    onTap: () => Navigator.pop(ctx, p),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    setState(() {
      _form['fxr'] = '${picked['id'] ?? ''}';
      _form['fxrName'] = '${picked['xm'] ?? picked['realname'] ?? ''}';
    });
  }

  @override
  void dispose() {
    _signCtrl.dispose();
    super.dispose();
  }

  /// 对齐 uniapp sign1.vue 的「确认」按钮 —— 点按立刻上传签名,
  /// 成功后把返回路径存入 `_form['signArea']`,并提示「签名成功」。
  Future<void> _confirmSign() async {
    if (_signCtrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先签名')),
      );
      return;
    }
    setState(() => _confirmingSign = true);
    try {
      final Uint8List? bytes = await _signCtrl.toPngBytes();
      if (bytes == null) throw Exception('签名导出失败');
      final path = await ref.read(apiClientProvider).uploadBytes(
            AppConfig.uploadPath,
            bytes,
            filename: 'sign_${DateTime.now().millisecondsSinceEpoch}.png',
          );
      if (!mounted) return;
      setState(() => _form['signArea'] = path);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('签名成功')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('签名上传失败: $e')),
      );
    } finally {
      if (mounted) setState(() => _confirmingSign = false);
    }
  }

  Future<void> _save() async {
    // 对齐 uniapp detection.vue 的 rules:只强校验 `fxrName`,
    // 其余字段(分析点名称、结果等)允许空 —— 后端会在添加/编辑时再校验。
    if ('${_form['fxrName']}'.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择分析人')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final api = ref.read(apiClientProvider);
      // 若用户未点「确认」而直接保存,兜底一次性上传签名。
      if ('${_form['signArea'] ?? ''}'.isEmpty && _signCtrl.isNotEmpty) {
        final Uint8List? bytes = await _signCtrl.toPngBytes();
        if (bytes != null) {
          _form['signArea'] = await api.uploadBytes(
            AppConfig.uploadPath,
            bytes,
            filename: 'sign_${DateTime.now().millisecondsSinceEpoch}.png',
          );
        }
      }
      _form['photo'] = _photoKey.currentState?.paths.join(',') ?? '';
      for (final s in _extraSpecs) {
        if (s.kind == _DetectionFieldKind.photos) {
          _form[s.key] =
              _extraPhotoKeys[s.key]?.currentState?.paths.join(',') ?? '';
        }
      }
      _form['ticketId'] = widget.ticketId;
      final svc = ref.read(ticketServiceProvider);
      if (_isEdit) {
        await svc.editInspection(
          apiPrefix: widget.config.apiPrefix,
          data: _form,
        );
      } else {
        _form.remove('id');
        await svc.addInspection(
          apiPrefix: widget.config.apiPrefix,
          data: _form,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEdit ? '编辑成功' : '添加成功')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('失败: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 6),
        child: Text(
          t,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final isDh = widget.config.code == 'DH';
    final initialPhotos = '${_form['photo'] ?? ''}'
        .split(',')
        .where((p) => p.isNotEmpty)
        .toList();

    // 注意:uniapp 的新增/编辑是同一个 u-modal,标题文字改了但流程一致;
    // dart 改为独立页,保留 AppBar 语义。
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? '编辑安全检测' : '添加安全检测')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _label('分析点名称'),
          TextFormField(
            initialValue: '${_form['fxdmc'] ?? ''}',
            onChanged: (v) => _form['fxdmc'] = v,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          _label('分析人'),
          InkWell(
            onTap: _pickPerson,
            child: InputDecorator(
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
                suffixIcon: Icon(Icons.arrow_drop_down),
              ),
              child: Text(
                '${_form['fxrName'] ?? ''}'.isEmpty
                    ? '请选择分析人'
                    : '${_form['fxrName']}',
                style: TextStyle(
                  color: '${_form['fxrName'] ?? ''}'.isEmpty
                      ? const Color(0xFFBBBBBB)
                      : const Color(0xFF333333),
                ),
              ),
            ),
          ),
          // 各票类特有字段 —— 与 uniapp 同类 detection.vue 的表单项一一对应。
          for (final s in _extraSpecs) ...[
            _label(s.label),
            if (s.kind == _DetectionFieldKind.photos)
              ImageUpload(
                key: _extraPhotoKeys[s.key],
                initial: '${_form[s.key] ?? ''}'
                    .split(',')
                    .where((p) => p.isNotEmpty)
                    .toList(),
                maxCount: 3,
              )
            else
              TextFormField(
                initialValue: '${_form[s.key] ?? ''}',
                onChanged: (v) => _form[s.key] = v,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
          ],
          _label(isDh ? '分析结果 / %' : '分析结果'),
          TextFormField(
            initialValue: '${_form['fxjg'] ?? ''}',
            onChanged: (v) => _form['fxjg'] = v,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          _label('结果备注'),
          TextFormField(
            initialValue: '${_form['remark'] ?? ''}',
            onChanged: (v) => _form['remark'] = v,
            maxLines: 3,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
            ),
          ),
          _label('现场照片'),
          ImageUpload(
            key: _photoKey,
            initial: initialPhotos,
            maxCount: 9,
          ),
          _label('分析人签字'),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFDCDCDC)),
              borderRadius: BorderRadius.circular(6),
            ),
            clipBehavior: Clip.antiAlias,
            child: Signature(
              controller: _signCtrl,
              height: 160,
              backgroundColor: Colors.white,
            ),
          ),
          // 对齐 uniapp sign1.vue 底部「清除 / 确认」双按钮。
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('清除'),
                  onPressed: _confirmingSign
                      ? null
                      : () {
                          _signCtrl.clear();
                          setState(() => _form['signArea'] = '');
                        },
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  icon: _confirmingSign
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check, size: 16),
                  label: Text(
                    '${_form['signArea'] ?? ''}'.isNotEmpty ? '已确认' : '确认',
                  ),
                  onPressed: _confirmingSign ? null : _confirmSign,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEdit ? '保存' : '添加'),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 安全评估
// ============================================================

class _AssessmentSection extends ConsumerStatefulWidget {
  const _AssessmentSection({
    required this.config,
    required this.ticketId,
    required this.info,
    required this.onAnyChange,
  });
  final TicketTypeConfig config;
  final String ticketId;
  final Map<String, dynamic> info;
  final Future<void> Function() onAnyChange;

  @override
  ConsumerState<_AssessmentSection> createState() =>
      _AssessmentSectionState();
}

class _AssessmentSectionState extends ConsumerState<_AssessmentSection> {
  /// 危害辨识字典(每项含 text/value)。
  List<Map<String, dynamic>> _harms = const [];
  /// 当前勾选的危害辨识 text 集合(uniapp 用 text 匹配 whbs_dictText 回填,
  /// 提交时换成 value 拼串)。
  final Set<String> _checkedHazards = <String>{};
  /// 安全措施列表(每项含 aqcs/selected/signArea/id/...)。
  List<Map<String, dynamic>> _measures = const [];
  int _step = 0;
  bool _permissions = false;
  bool _zyrPermissions = false;
  String _zyrSignArea = '';
  bool _loading = true;
  bool _submitting = false;
  bool _uploadingZyrSign = false;

  late final SignatureController _zyrSignCtrl = SignatureController(
    penStrokeWidth: 2,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _zyrSignCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final svc = ref.read(ticketServiceProvider);
      final harms = await svc.getDictHarm(
        apiPrefix: widget.config.apiPrefix,
        ticketId: widget.ticketId,
      );
      final measureMap = await svc.getMeasureById(
        apiPrefix: widget.config.apiPrefix,
        ticketId: widget.ticketId,
      );
      _harms = harms;
      _step = int.tryParse('${measureMap['step'] ?? 0}') ?? 0;
      _permissions = measureMap['permissions'] == true;
      _zyrPermissions = measureMap['zyrPermissions'] == true;
      _zyrSignArea = '${measureMap['zyrSignArea'] ?? ''}';
      final data = measureMap['data'];
      if (data is List) {
        _measures = data
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      } else {
        _measures = const [];
      }
      // 从 whbs_dictText 回填已勾选危害辨识(对齐 uniapp: text 匹配)。
      _checkedHazards.clear();
      final seed = '${widget.info['whbs_dictText'] ?? ''}'
          .split(',')
          .where((s) => s.isNotEmpty)
          .toSet();
      _checkedHazards.addAll(seed);
    } catch (_) {
      _harms = const [];
      _measures = const [];
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// 打开危险辨识多选弹窗。
  Future<void> _pickHazards() async {
    if (!_permissions) return;
    final local = Set<String>.from(_checkedHazards);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setSt) {
          return FractionallySizedBox(
            heightFactor: 0.8,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    '危险辨识',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final h in _harms)
                        CheckboxListTile(
                          title: Text('${h['text'] ?? ''}'),
                          value: local.contains('${h['text'] ?? ''}'),
                          onChanged: (v) {
                            setSt(() {
                              final t = '${h['text'] ?? ''}';
                              if (v == true) {
                                local.add(t);
                              } else {
                                local.remove(t);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('确认'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
    setState(() {
      _checkedHazards
        ..clear()
        ..addAll(local);
    });
  }

  /// 从当前勾选构建 whbs(对齐 uniapp: item.value + ',')。
  /// 结尾带逗号是 uniapp 原样行为,后端兼容。
  String _buildWhbs() {
    final buf = StringBuffer();
    for (final h in _harms) {
      final text = '${h['text'] ?? ''}';
      final value = '${h['value'] ?? ''}';
      if (_checkedHazards.contains(text) && value.isNotEmpty) {
        buf.write('$value,');
      }
    }
    return buf.toString();
  }

  Future<String?> _uploadZyrSign() async {
    if (_zyrSignCtrl.isEmpty) return null;
    final Uint8List? bytes = await _zyrSignCtrl.toPngBytes();
    if (bytes == null) return null;
    final api = ref.read(apiClientProvider);
    return api.uploadBytes(
      AppConfig.uploadPath,
      bytes,
      filename: 'zyr_sign_${DateTime.now().millisecondsSinceEpoch}.png',
    );
  }

  /// 作业人签字"确认":对齐 uniapp `<sign>` 组件 confirm 行为,
  /// 立即上传 canvas 拿路径回填 `_zyrSignArea`,随后画板切成图片视图。
  Future<void> _confirmZyrSign() async {
    if (!_zyrPermissions) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('您没有权限签字')),
      );
      return;
    }
    if (_zyrSignCtrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先签名')),
      );
      return;
    }
    setState(() => _uploadingZyrSign = true);
    try {
      final path = await _uploadZyrSign();
      if (path == null || path.isEmpty) return;
      if (!mounted) return;
      setState(() {
        _zyrSignArea = path;
        _zyrSignCtrl.clear();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('签名上传失败: $e')),
      );
    } finally {
      if (mounted) setState(() => _uploadingZyrSign = false);
    }
  }

  Future<void> _doSubmit(int sign) async {
    if (_step != 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已提交的流程不可再修改')),
      );
      return;
    }
    if (sign == 1) {
      // 提交校验(对齐 uniapp submit 逻辑):每条措施都要有签名,
      // "其他安全措施" 行 selected==2 时免签。
      for (final m in _measures) {
        final aqcs = '${m['aqcs'] ?? ''}';
        final selected = '${m['selected'] ?? ''}';
        final signArea = '${m['signArea'] ?? ''}';
        if (aqcs.contains('其他安全措施：')) {
          if (selected != '2' && signArea.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('请确认所有的安全措施!')),
            );
            return;
          }
        } else if (signArea.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请确认所有的安全措施!')),
          );
          return;
        }
      }
    }

    setState(() => _submitting = true);
    try {
      // 作业人若刚签过,把 PNG 上传拿回路径覆盖 _zyrSignArea。
      if (_zyrSignCtrl.isNotEmpty) {
        final path = await _uploadZyrSign();
        if (path != null && path.isNotEmpty) _zyrSignArea = path;
      }
      if (sign == 1 && _zyrSignArea.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请作业人进行签字!')),
          );
        }
        return;
      }
      final whbs = _buildWhbs();
      if (sign == 1 && whbs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请选择作业危险辨识!')),
          );
        }
        return;
      }
      final payload = <String, dynamic>{
        'id': widget.ticketId,
        'measuresList': _measures,
        'sign': sign,
        'whbs': whbs,
        'zyrSignArea': _zyrSignArea,
      };
      final svc = ref.read(ticketServiceProvider);
      if (sign == 1) {
        await svc.submitAssessment(
          apiPrefix: widget.config.apiPrefix,
          data: payload,
        );
      } else {
        await svc.saveAssessment(
          apiPrefix: widget.config.apiPrefix,
          data: payload,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(sign == 1 ? '提交成功' : '保存成功')),
      );
      if (sign == 1) {
        Navigator.pop(context);
        await widget.onAnyChange();
      } else {
        await _load();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${sign == 1 ? '提交' : '保存'}失败: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _goSign(Map<String, dynamic> m) async {
    final isOther = '${m['aqcs'] ?? ''}'.startsWith('其他安全措施：');
    final info = {
      'ticketId': widget.ticketId,
      'id': m['id'],
      'aqcs': m['aqcs'] ?? '',
      'selected': m['selected'] ?? '',
      'signArea': m['signArea'] ?? '',
      'status': m['status'] ?? '',
    };
    final encoded = Uri.encodeComponent(jsonEncode(info));
    final ok = await context.push<bool>(
      '/ticket/sign?mode=${isOther ? 'assessment_other' : 'assessment'}'
      '&type=${widget.config.typeValue}&info=$encoded',
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final canOperate = _permissions || _zyrPermissions;
    final hazardSummary = _checkedHazards.isEmpty
        ? '请选择'
        : _checkedHazards.join(',');
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              const Text(
                '基本信息',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _permissions ? _pickHazards : null,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFE0E0E0)),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      const Text('危险辨识',
                          style: TextStyle(fontSize: 13)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          hazardSummary,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 13,
                            color: _checkedHazards.isEmpty
                                ? Colors.grey
                                : const Color(0xFF333333),
                          ),
                        ),
                      ),
                      if (_permissions) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right,
                            size: 18, color: Colors.grey),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '安全措施',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              if (_measures.isEmpty)
                const Text('暂无数据', style: TextStyle(color: Colors.grey))
              else
                for (final m in _measures)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: _permissions ? () => _goSign(m) : null,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${m['aqcs'] ?? ''}'),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  '状态: ${_selectedText(m['selected'])}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _selectedColor(m['selected']),
                                  ),
                                ),
                                const Spacer(),
                                if ('${m['signArea'] ?? ''}'.isEmpty)
                                  Text(
                                    _permissions ? '去签字 →' : '未签字',
                                    style: TextStyle(
                                        color: _permissions
                                            ? Colors.blue
                                            : Colors.grey),
                                  )
                                else
                                  const Text(
                                    '已签字',
                                    style: TextStyle(color: Colors.green),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              const SizedBox(height: 16),
              const Text(
                '作业人签字',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              // 对齐 uniapp `<sign :signArea=...>`:
              //   有 signArea → 展示图片 + "重新签字";
              //   无 signArea → 展示画板 + "清除" + "确认"(确认立即上传拿路径)。
              if (_zyrSignArea.isNotEmpty)
                Container(
                  height: 160,
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE0E0E0)),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: Image.network(
                    _zyrSignArea.startsWith('http')
                        ? _zyrSignArea
                        : '${AppConfig.host}${AppConfig.staticPath}'
                            '${_zyrSignArea.startsWith('/') ? _zyrSignArea.substring(1) : _zyrSignArea}',
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Text('签名图加载失败'),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFDCDCDC)),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Signature(
                    controller: _zyrSignCtrl,
                    height: 160,
                    backgroundColor: Colors.white,
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: _zyrSignArea.isNotEmpty
                    ? [
                        TextButton.icon(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('重新签字'),
                          onPressed: () {
                            _zyrSignCtrl.clear();
                            setState(() => _zyrSignArea = '');
                          },
                        ),
                      ]
                    : [
                        TextButton.icon(
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('清除'),
                          onPressed: () => _zyrSignCtrl.clear(),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed:
                              _uploadingZyrSign ? null : _confirmZyrSign,
                          child: _uploadingZyrSign
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('确认'),
                        ),
                      ],
              ),
            ],
          ),
        ),
        if (canOperate && _step == 2)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitting || _uploadingZyrSign
                          ? null
                          : () => _doSubmit(2),
                      child: const Text('保存'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submitting || _uploadingZyrSign
                          ? null
                          : () => _doSubmit(1),
                      child: Text(_submitting ? '处理中...' : '提交'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _selectedText(dynamic v) {
    switch ('${v ?? ''}') {
      case '1':
        return '涉及';
      case '2':
        return '不涉及';
      default:
        return '未确认';
    }
  }

  Color _selectedColor(dynamic v) {
    switch ('${v ?? ''}') {
      case '1':
        return Colors.blue;
      case '2':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }
}

// ============================================================
// 交底 / 审批 列表(二者结构接近,用 kind 切换)
//
// 对齐 uniapp pages/jobTicket/compoments/clarificaiton.vue + approval.vue:
// 后端 getConfess/getApprove 返回的是按"分组"聚合的 [{title, object:[...]}],
// 每个 object 条目携带 personText / status(1未签/2已签) / statusText /
// updateTime / flag(是否轮到我签) / ticketId / id / signArea / opinion / photo。
// 之前的 dart 实现把分组误当作扁平人员列表,导致标题条显示成"--"、
// 未签字颜色/时间缺失、点空白处也能进签字页,与 uniapp 明显不一致。
// ============================================================

class _SignListSection extends ConsumerStatefulWidget {
  const _SignListSection({
    required this.kind,
    required this.config,
    required this.ticketId,
    required this.step,
    required this.onAnyChange,
    this.info = const {},
  });
  final String kind; // confess / approve
  final TicketTypeConfig config;
  final String ticketId;
  /// 当前作业票 step,用于决定"提交交底"是否允许(uniapp 只允许 step==3 时提交)。
  final int step;
  /// 作业票详情(approve 面板要用 status / startTime / dhEndTime 渲染状态栏)。
  final Map<String, dynamic> info;
  final Future<void> Function() onAnyChange;

  @override
  ConsumerState<_SignListSection> createState() => _SignListSectionState();
}

class _SignListSectionState extends ConsumerState<_SignListSection> {
  List<Map<String, dynamic>> _groups = const [];
  bool _loading = true;

  /// approve 面板专用:1 有权限 / 2 无权限(对齐 uniapp `checkStatus`)。
  int _checkStatus = 2;

  /// approve 面板专用:1 存在未审批 / 2 全部已审批(对齐 uniapp `approveStatus`)。
  int _approveStatus = 1;

  /// approve 面板专用:作业中按钮是否在转菊花。
  bool _opBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final svc = ref.read(ticketServiceProvider);
      _groups = widget.kind == 'confess'
          ? await svc.getConfess(
              apiPrefix: widget.config.apiPrefix,
              ticketId: widget.ticketId,
            )
          : await svc.getApprove(
              apiPrefix: widget.config.apiPrefix,
              ticketId: widget.ticketId,
            );
      if (widget.kind == 'approve') {
        _recomputeApproveStatus();
        // 单独起,不阻塞列表显示;失败默认 2(无权限)。
        unawaited(_loadCheckBeginBtn());
      }
    } catch (_) {
      _groups = const [];
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// 对齐 uniapp:遍历分组第一个人,任一 status==1 → 存在未审批。
  void _recomputeApproveStatus() {
    var s = 2;
    for (final g in _groups) {
      final first = _objectOf(g);
      if (first.isEmpty) continue;
      final st = int.tryParse('${first.first['status'] ?? ''}') ?? 0;
      if (st == 1) {
        s = 1;
        break;
      }
      if (st == 2) {
        s = 2;
      }
    }
    _approveStatus = s;
  }

  Future<void> _loadCheckBeginBtn() async {
    try {
      final username =
          '${ref.read(userInfoProvider)['username'] ?? ''}';
      final res = await ref.read(ticketServiceProvider).checkBeginBtn(
            apiPrefix: widget.config.apiPrefix,
            ticketId: widget.ticketId,
            username: username,
          );
      if (!mounted) return;
      setState(() => _checkStatus = int.tryParse('$res') ?? 2);
    } catch (_) {
      if (!mounted) return;
      setState(() => _checkStatus = 2);
    }
  }

  List<Map<String, dynamic>> _objectOf(Map<String, dynamic> g) {
    final raw = g['object'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submit() async {
    // 对齐 uniapp:step != 3 时提示"已提交的流程不可再修改",不发请求。
    if (widget.step != 3) {
      _toast('已提交的流程不可再修改');
      return;
    }
    try {
      await ref.read(ticketServiceProvider).confessSubmit(
            apiPrefix: widget.config.apiPrefix,
            ticketId: widget.ticketId,
          );
      if (!mounted) return;
      _toast('提交成功');
      Navigator.pop(context);
      await widget.onAnyChange();
    } catch (e) {
      _toast('提交失败: $e');
    }
  }

  /// approve 面板:开始/暂停/完成 三按钮共用的守卫。
  /// 对齐 uniapp approval.vue 中 beiginTickets/pauseTickets/completeTickets。
  bool _opGuardOk() {
    if (_checkStatus == 2) {
      _toast('您无权限操作');
      return false;
    }
    if (_approveStatus == 1) {
      _toast('需要所有人都审批通过,才可操作');
      return false;
    }
    final ticketStatus = '${widget.info['status'] ?? ''}';
    if (ticketStatus == '3') {
      _toast('作业票已完成');
      return false;
    }
    if (ticketStatus == '4') {
      _toast('作业票已作废');
      return false;
    }
    return true;
  }

  Future<void> _runOp(
    Future<dynamic> Function() call,
  ) async {
    if (!_opGuardOk()) return;
    if (_opBusy) return;
    setState(() => _opBusy = true);
    try {
      await call();
      if (!mounted) return;
      _toast('操作成功');
      await widget.onAnyChange();
      await _load();
    } catch (e) {
      _toast('操作失败: $e');
    } finally {
      if (mounted) setState(() => _opBusy = false);
    }
  }

  Future<void> _onBegin() => _runOp(
        () => ref.read(ticketServiceProvider).beginTicket(
              apiPrefix: widget.config.apiPrefix,
              ticketId: widget.ticketId,
            ),
      );

  Future<void> _onPause() => _runOp(
        () => ref.read(ticketServiceProvider).pauseTicket(
              apiPrefix: widget.config.apiPrefix,
              ticketId: widget.ticketId,
            ),
      );

  Future<void> _onComplete() => _runOp(
        () => ref.read(ticketServiceProvider).completeTicket(
              apiPrefix: widget.config.apiPrefix,
              ticketId: widget.ticketId,
            ),
      );

  /// 对齐 uniapp approval.vue 的状态文案映射。
  (String, String) _ticketStatusAndEndTime() {
    final status = '${widget.info['status'] ?? ''}';
    final dhEnd = '${widget.info['dhEndTime'] ?? ''}';
    switch (status) {
      case '5':
        return ('暂停', dhEnd);
      case '2':
        return ('作业中', '');
      case '3':
        return ('已完成', dhEnd);
      default:
        return ('未开始', '');
    }
  }

  Future<void> _goSign(Map<String, dynamic> m) async {
    // 对齐 uniapp:flag=false 表示尚未轮到当前用户,点一下只弹 toast。
    if (m['flag'] != true) {
      _toast('您未有权限!');
      return;
    }
    final info = <String, dynamic>{
      'ticketId': m['ticketId'] ?? widget.ticketId,
      'id': m['id'],
      'opinion': m['opinion'] ?? '',
      'signArea': m['signArea'] ?? '',
      'photo': m['photo'] ?? '',
      'status': m['status'] ?? '',
      'applyStatus': m['applyStatus'] ?? '',
    };
    final encoded = Uri.encodeComponent(jsonEncode(info));
    final ok = await context.push<bool>(
      '/ticket/sign?mode=${widget.kind}'
      '&type=${widget.config.typeValue}&info=$encoded',
    );
    if (ok == true) _load();
  }

  Widget _personTile(Map<String, dynamic> p) {
    final status = int.tryParse('${p['status'] ?? ''}') ?? 0;
    final flag = p['flag'] == true;
    final statusText = '${p['statusText'] ?? ''}';
    // approval.vue 用 applyTime,clarificaiton.vue 用 updateTime;二者择一。
    final timeText = '${p['updateTime'] ?? p['applyTime'] ?? ''}';
    final signed = status == 2;
    final active = status == 1 && flag;
    return InkWell(
      onTap: () => _goSign(p),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Color(0xFFF0F0F0)),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${p['personText'] ?? ''}',
                style: const TextStyle(fontSize: 14, color: Color(0xFF333333)),
              ),
            ),
            if (signed && timeText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text(
                  timeText,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF999999),
                  ),
                ),
              ),
            Text(
              statusText,
              style: TextStyle(
                fontSize: 13,
                color: active
                    ? const Color(0xFF2979FF)
                    : signed
                        ? const Color(0xFF52C41A)
                        : const Color(0xFF999999),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Text(
        widget.kind == 'confess' ? '安全交底(请按顺序审批)' : '安全审批(请按顺序审批)',
        style: const TextStyle(fontSize: 14, color: Color(0xFF666666)),
      ),
    );
    return Column(
      children: [
        Expanded(
          child: _groups.isEmpty
              ? const Center(child: Text('暂无数据'))
              : ListView(
                  padding: const EdgeInsets.only(bottom: 12),
                  children: [
                    header,
                    for (var i = 0; i < _groups.length; i++)
                      Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: i == 0,
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          childrenPadding: EdgeInsets.zero,
                          title: Text(
                            '${_groups[i]['title'] ?? ''}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          children: [
                            for (final p in _objectOf(_groups[i]))
                              _personTile(p),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        if (widget.kind == 'confess')
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _groups.isEmpty ? null : _submit,
                  child: const Text('提交'),
                ),
              ),
            ),
          ),
        if (widget.kind == 'approve') _approveFooter(),
      ],
    );
  }

  Widget _approveFooter() {
    final (statusText, endTime) = _ticketStatusAndEndTime();
    final startTime = '${widget.info['startTime'] ?? ''}';
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _opInfoRow('作业状态', statusText),
            _opInfoRow('作业开始时间', startTime),
            _opInfoRow('作业结束时间', endTime),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _opBusy ? null : _onBegin,
                    child: const Text('开始作业'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _opBusy ? null : _onPause,
                    child: const Text('暂停作业'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _opBusy ? null : _onComplete,
                    child: const Text('完成作业'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _opInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label：',
              style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '--' : value,
              style: const TextStyle(fontSize: 13, color: Color(0xFF333333)),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 作业验收
// ============================================================

class _AcceptanceSection extends ConsumerStatefulWidget {
  const _AcceptanceSection({
    required this.config,
    required this.ticketId,
    required this.step,
    required this.info,
    required this.onAnyChange,
  });
  final TicketTypeConfig config;
  final String ticketId;
  /// 作业票当前 step(1-based,与 uniapp `_data.step` 一致)。
  /// uniapp 中 `disabled = current >= 5`,换算即 step >= 6。
  final int step;
  /// 作业票详情:用 status / dhEndTime 决定是否允许验收。
  final Map<String, dynamic> info;
  final Future<void> Function() onAnyChange;

  @override
  ConsumerState<_AcceptanceSection> createState() =>
      _AcceptanceSectionState();
}

class _AcceptanceSectionState extends ConsumerState<_AcceptanceSection> {
  List<Map<String, dynamic>> _groups = const [];
  bool _loading = true;

  /// 对齐 uniapp acceptance.vue:
  /// 只有作业票 status==3(已完成作业)且 dhEndTime 存在时才显示验收列表,
  /// 否则提示"请先完成作业!"并禁用提交。
  bool get _ready {
    final status = '${widget.info['status'] ?? ''}';
    final dhEnd = '${widget.info['dhEndTime'] ?? ''}';
    return status == '3' && dhEnd.isNotEmpty;
  }

  /// 对齐 uniapp:disabled = current >= 5 <=> step >= 6(验收已完成)。
  bool get _disabled => widget.step >= 6;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 对齐 uniapp queryPageByIds:status==4 时整张作业票已作废,弹提示并关闭面板。
      final status = '${widget.info['status'] ?? ''}';
      if (status == '4') {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('作业票已作废')),
        );
        Future.delayed(const Duration(milliseconds: 1200), () {
          if (mounted) Navigator.of(context).maybePop();
        });
        return;
      }
      _load();
    });
  }

  Future<void> _load() async {
    if (!_ready) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final username = ref.read(userInfoProvider)['username'] ?? '';
      _groups = await ref.read(ticketServiceProvider).getAcceptance(
            apiPrefix: widget.config.apiPrefix,
            ticketId: widget.ticketId,
            username: '$username',
          );
    } catch (_) {
      _groups = const [];
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _objectOf(Map<String, dynamic> g) {
    final raw = g['object'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submit() async {
    try {
      await ref.read(ticketServiceProvider).acceptanceSubmit(
            apiPrefix: widget.config.apiPrefix,
            ticketId: widget.ticketId,
          );
      if (!mounted) return;
      _toast('提交成功');
      Navigator.pop(context);
      await widget.onAnyChange();
    } catch (e) {
      _toast('提交失败: $e');
    }
  }

  Future<void> _goSign(Map<String, dynamic> m) async {
    // 对齐 uniapp acceptance.vue sign(item):!item.flag 时仅 toast,不跳转。
    if (m['flag'] != true) {
      _toast('您未有权限!');
      return;
    }
    final info = <String, dynamic>{
      'ticketId': m['ticketId'] ?? widget.ticketId,
      'id': m['id'],
      'opinion': m['opinion'] ?? '',
      'signArea': m['signArea'] ?? '',
      'photo': m['photo'] ?? '',
      'status': m['status'] ?? '',
    };
    final encoded = Uri.encodeComponent(jsonEncode(info));
    final ok = await context.push<bool>(
      '/ticket/sign?mode=acceptance'
      '&type=${widget.config.typeValue}&info=$encoded',
    );
    if (ok == true) _load();
  }

  Widget _personTile(Map<String, dynamic> p) {
    final status = int.tryParse('${p['status'] ?? ''}') ?? 0;
    final flag = p['flag'] == true;
    final statusText = '${p['statusText'] ?? ''}';
    final signTime = '${p['signTime'] ?? ''}';
    final signed = status == 2;
    final active = status == 1 && flag;
    return InkWell(
      onTap: () => _goSign(p),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Color(0xFFF0F0F0)),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${p['personText'] ?? ''}',
                style: const TextStyle(fontSize: 14, color: Color(0xFF333333)),
              ),
            ),
            if (signed && signTime.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text(
                  signTime,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF999999),
                  ),
                ),
              ),
            Text(
              statusText,
              style: TextStyle(
                fontSize: 13,
                color: active
                    ? const Color(0xFF2979FF)
                    : signed
                        ? const Color(0xFF52C41A)
                        : const Color(0xFF999999),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    // 未完成作业时,对齐 uniapp:仅展示一个禁用的 "请先完成作业!" 按钮。
    if (!_ready) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFBFBFBF),
                disabledBackgroundColor: const Color(0xFFBFBFBF),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
              ),
              child: const Text('请先完成作业!'),
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: _groups.isEmpty
              ? const Center(child: Text('暂无数据'))
              : ListView(
                  padding: const EdgeInsets.only(bottom: 12),
                  children: [
                    for (var i = 0; i < _groups.length; i++)
                      Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: i == 0,
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          childrenPadding: EdgeInsets.zero,
                          title: Text(
                            '${_groups[i]['title'] ?? ''}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          children: [
                            for (final p in _objectOf(_groups[i]))
                              _personTile(p),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        // 对齐 uniapp `<u-button v-if="!disabled">提交</u-button>`:
        // 仅在作业票尚未验收完成时渲染提交按钮。
        if (!_disabled)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  child: const Text('提交'),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
