import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/security_service.dart';
import '../../widgets/detail_widgets.dart';
import '../../widgets/image_upload.dart';

/// /security/read — 风险研判与承诺公告列表
class SecurityReadListPage extends ConsumerStatefulWidget {
  const SecurityReadListPage({super.key});

  @override
  ConsumerState<SecurityReadListPage> createState() =>
      _SecurityReadListPageState();
}

class _SecurityReadListPageState extends ConsumerState<SecurityReadListPage> {
  static const _tabs = [('待处理', 1), ('所有', 2)];
  static const _ypdws = [
    ('1', '班组'),
    ('2', '部门/车间'),
    ('3', '公司'),
  ];

  int _tab = 0;
  String _ypdw = '1';

  final List<Map<String, dynamic>> _records = [];
  int _pageNo = 1;
  static const _pageSize = 10;
  bool _loading = false;
  bool _isBottom = false;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom || _loading) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
      _load();
    }
  }

  Future<void> _reload() async {
    setState(() {
      _records.clear();
      _pageNo = 1;
      _isBottom = false;
    });
    await _load();
  }

  Future<void> _load() async {
    if (_loading || _isBottom) return;
    setState(() => _loading = true);
    try {
      final resp = await ref.read(securityServiceProvider).announcementList(
            pageNo: _pageNo,
            pageSize: _pageSize,
            ypdw: _ypdw,
            bizTaskType: _tab == 0 ? '1' : null,
          );
      final records = (resp['records'] as List? ?? [])
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      if (!mounted) return;
      setState(() {
        _records.addAll(records);
        if (records.length < _pageSize) {
          _isBottom = true;
        } else {
          _pageNo++;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('加载失败: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickYpdw() async {
    final val = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final y in _ypdws)
              ListTile(
                title: Text(y.$2),
                trailing: y.$1 == _ypdw ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, y.$1),
              ),
          ],
        ),
      ),
    );
    if (val != null && val != _ypdw) {
      _ypdw = val;
      await _reload();
    }
  }

  String _ypdwLabel() => _ypdws.firstWhere((y) => y.$1 == _ypdw).$2;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('风险研判与承诺公告'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: '新增',
            onPressed: () =>
                context.push('/security/read/add?ypdw=$_ypdw').then((_) => _reload()),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            child: Row(
              children: [
                for (int i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        if (_tab == i) return;
                        setState(() => _tab = i);
                        _reload();
                      },
                      child: Container(
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _tab == i
                                  ? const Color(0xFF2979FF)
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          _tabs[i].$1,
                          style: TextStyle(
                            color: _tab == i
                                ? const Color(0xFF2979FF)
                                : const Color(0xFF666666),
                            fontWeight:
                                _tab == i ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          InkWell(
            onTap: _pickYpdw,
            child: Container(
              color: Colors.white,
              height: 44,
              margin: const EdgeInsets.only(top: 5),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_ypdwLabel(),
                      style: const TextStyle(
                          fontSize: 14, color: Color(0xFF333333))),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_drop_down, color: Color(0xFFBABABA)),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _reload,
              child: _records.isEmpty && !_loading
                  ? ListView(children: const [EmptyView()])
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _records.length + 1,
                      itemBuilder: (_, i) {
                        if (i == _records.length) {
                          return LoadMoreFooter(
                            status: _loading
                                ? LoadMoreStatus.loading
                                : _isBottom
                                    ? LoadMoreStatus.nomore
                                    : LoadMoreStatus.loadmore,
                          );
                        }
                        return _ReadCard(
                          item: _records[i],
                          onTap: () {
                            final id = _records[i]['id'] ?? '';
                            final disabled = _tab == 1 ? '1' : '0';
                            context
                                .push(
                                    '/security/read/detail?id=$id&disabled=$disabled')
                                .then((_) => _reload());
                          },
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadCard extends StatelessWidget {
  const _ReadCard({required this.item, required this.onTap});
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget row(String l, dynamic v) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$l:',
                  style: const TextStyle(
                      color: Color(0xFF000000), fontSize: 14)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${v ?? ''}',
                  style: const TextStyle(
                      color: Color(0xFF666666), fontSize: 14),
                ),
              ),
            ],
          ),
        );

    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            row('公告编号', item['id']),
            row('风险级别', item['fxjb_dictText']),
            row('承诺日期', item['cnrq']),
            row('承诺人', item['cnr_dictText']),
            row('有无重大隐患', item['ywzdyh_dictText']),
          ],
        ),
      ),
    );
  }
}

// ==========================================================================
// /security/read/add — 新增风险研判
// ==========================================================================

class SecurityReadAddPage extends ConsumerStatefulWidget {
  const SecurityReadAddPage({super.key, required this.ypdw});
  final String ypdw;

  @override
  ConsumerState<SecurityReadAddPage> createState() =>
      _SecurityReadAddPageState();
}

class _SecurityReadAddPageState extends ConsumerState<SecurityReadAddPage> {
  static const _numberFields = [
    ('sczz', '生产装置', '套'),
    ('yxts', '运行套数', '套'),
    ('tcts', '停车套数', '套'),
    ('dlzy', '断路作业', '套'),
    ('tsdhzy', '特殊动火作业', '处'),
    ('yjdhzy', '一级动火作业', '处'),
    ('ejdhzy', '二级动火作业', '处'),
    ('sxkjzy', '受限空间作业', '处'),
    ('yjgkzy', '一级高处作业', '处'),
    ('ejgczy', '二级高处作业', '处'),
    ('sjgczy', '三级高处作业', '处'),
    ('lsydzy', '临时用电作业', '处'),
    ('yjdzzy', '一级吊装作业', '处'),
    ('ejdzzy', '二级吊装作业', '处'),
    ('sjdzzy', '三级吊装作业', '处'),
    ('mbzy', '盲板作业', '处'),
    ('jwxzy', '检维修作业', '处'),
    ('dtzy', '动土作业', '处'),
  ];

  static const _radioFields = [
    ('sfycbszy', '是否有承包商作业'),
    ('sfcysscq', '是否处于试生产期'),
    ('sfcyktczt', '是否处于开停车状态'),
    ('sfkzzs', '是否开展中(扩)试'),
    ('ywzdyh', '有无重大隐患'),
  ];

  final Map<String, String> _form = {};
  final Map<String, TextEditingController> _controllers = {};

  List<Map<String, dynamic>> _yesNo = [];
  List<Map<String, dynamic>> _levels = [];
  List<Map<String, dynamic>> _persons = [];

  String _fxjbName = '';
  String _ypryName = '';
  String _cnrName = '';

  final _ypclKey = GlobalKey<MaterialUploadState>();

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    for (final f in _numberFields) {
      _controllers[f.$1] = TextEditingController();
    }
    _loadDicts();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadDicts() async {
    final svc = ref.read(securityServiceProvider);
    try {
      final results = await Future.wait([
        svc.yesNoDict(),
        svc.securityLevelDict(),
        svc.personList(),
      ]);
      if (!mounted) return;
      setState(() {
        _yesNo = results[0];
        _levels = results[1];
        _persons = results[2];
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('字典加载失败: $e')));
      }
    }
  }

  Future<T?> _pickFromList<T>({
    required String title,
    required List<Map<String, dynamic>> list,
    required String Function(Map<String, dynamic>) labelOf,
    required T Function(Map<String, dynamic>) valueOf,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            const Divider(height: 1),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 380),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: list.length,
                separatorBuilder: (ctx, idx) => const Divider(height: 1),
                itemBuilder: (_, i) => ListTile(
                  title: Text(labelOf(list[i])),
                  onTap: () => Navigator.pop(context, valueOf(list[i])),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    for (final f in _numberFields) {
      _form[f.$1] = _controllers[f.$1]!.text.trim();
    }
    final ypcl = _ypclKey.currentState?.path ?? '';
    if (ypcl.isNotEmpty) {
      _form['ypcl'] = ypcl;
    }

    final payload = {..._form, 'ypdw': widget.ypdw};
    try {
      final svc = ref.read(securityServiceProvider);
      final id = await svc.addAnnouncement(payload);
      if (id.isNotEmpty) {
        await svc.startMutilProcess(id: id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('添加成功')));
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('提交失败: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('新增风险研判与承诺公告')),
      body: ListView(
        children: [
          const SectionTitle('基本信息'),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (final f in _numberFields) _numberRow(f.$1, f.$2, f.$3),
                for (final f in _radioFields) _radioRow(f.$1, f.$2),
                _pickerRow(
                  '风险级别',
                  _fxjbName,
                  () async {
                    final sel = await _pickFromList<Map<String, dynamic>>(
                      title: '风险级别',
                      list: _levels,
                      labelOf: (m) => '${m['text'] ?? m['label'] ?? ''}',
                      valueOf: (m) => m,
                    );
                    if (sel != null) {
                      setState(() {
                        _form['fxjb'] = '${sel['value'] ?? ''}';
                        _fxjbName = '${sel['text'] ?? sel['label'] ?? ''}';
                      });
                    }
                  },
                ),
                _pickerRow(
                  '研判人员',
                  _ypryName,
                  () async {
                    final sel = await _pickFromList<Map<String, dynamic>>(
                      title: '研判人员',
                      list: _persons,
                      labelOf: (m) =>
                          '${m['xm'] ?? m['realname'] ?? m['name'] ?? ''}',
                      valueOf: (m) => m,
                    );
                    if (sel != null) {
                      setState(() {
                        _form['ypry'] = '${sel['id'] ?? ''}';
                        _ypryName = '${sel['xm'] ?? sel['realname'] ?? ''}';
                      });
                    }
                  },
                ),
                _ypclRow(),
                _pickerRow(
                  '承诺人',
                  _cnrName,
                  () async {
                    final sel = await _pickFromList<Map<String, dynamic>>(
                      title: '承诺人',
                      list: _persons,
                      labelOf: (m) =>
                          '${m['xm'] ?? m['realname'] ?? m['name'] ?? ''}',
                      valueOf: (m) => m,
                    );
                    if (sel != null) {
                      setState(() {
                        _form['cnr'] = '${sel['id'] ?? ''}';
                        _cnrName = '${sel['xm'] ?? sel['realname'] ?? ''}';
                      });
                    }
                  },
                ),
                _dateRow('承诺日期', _form['cnrq'] ?? '', (v) {
                  setState(() => _form['cnrq'] = v);
                }),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 60),
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2979FF),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(44),
              ),
              child: Text(_submitting ? '提交中…' : '提交'),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _numberRow(String key, String label, String suffix) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 14, color: Color(0xFF333333))),
          ),
          Expanded(
            child: TextField(
              controller: _controllers[key],
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: '请填写',
                isDense: true,
                border: InputBorder.none,
              ),
            ),
          ),
          Text(suffix,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF999999))),
        ],
      ),
    );
  }

  Widget _radioRow(String key, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: RadioGroup<String>(
        groupValue: _form[key],
        onChanged: (v) => setState(() => _form[key] = v ?? ''),
        child: Row(
          children: [
            SizedBox(
              width: 160,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF333333))),
            ),
            for (final opt in _yesNo)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  children: [
                    Radio<String>(value: '${opt['value'] ?? ''}'),
                    Text('${opt['text'] ?? opt['label'] ?? ''}',
                        style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _pickerRow(String label, String display, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 140,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF333333))),
            ),
            Expanded(
              child: Text(
                display.isEmpty ? '请选择' : display,
                style: TextStyle(
                  fontSize: 14,
                  color:
                      display.isEmpty ? const Color(0xFFCCCCCC) : const Color(0xFF666666),
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFFCCCCCC)),
          ],
        ),
      ),
    );
  }

  Widget _dateRow(String label, String value, ValueChanged<String> onPick) {
    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: now,
          firstDate: DateTime(now.year - 5),
          lastDate: DateTime(now.year + 30),
        );
        if (picked != null) {
          onPick(
              '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 140,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF333333))),
            ),
            Expanded(
              child: Text(
                value.isEmpty ? '请选择' : value,
                style: TextStyle(
                  fontSize: 14,
                  color:
                      value.isEmpty ? const Color(0xFFCCCCCC) : const Color(0xFF666666),
                ),
              ),
            ),
            const Icon(Icons.calendar_today_outlined,
                size: 18, color: Color(0xFF999999)),
          ],
        ),
      ),
    );
  }

  Widget _ypclRow() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: 140,
            child: Text('研判材料',
                style: TextStyle(fontSize: 14, color: Color(0xFF333333))),
          ),
          Expanded(
            child: MaterialUpload(key: _ypclKey),
          ),
        ],
      ),
    );
  }
}

// ==========================================================================
// /security/read/detail — 详情 + 步骤 + 处理入口
// ==========================================================================

class SecurityReadDetailPage extends ConsumerStatefulWidget {
  const SecurityReadDetailPage({
    super.key,
    required this.id,
    required this.disabled,
  });
  final String id;
  final bool disabled;

  @override
  ConsumerState<SecurityReadDetailPage> createState() =>
      _SecurityReadDetailPageState();
}

class _SecurityReadDetailPageState
    extends ConsumerState<SecurityReadDetailPage> {
  Map<String, dynamic> _info = {};
  List<String> _stepNames = [];
  int _currentStep = 0;
  String _taskId = '';
  String _taskKey = '';
  List<Map<String, dynamic>> _transitions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final svc = ref.read(securityServiceProvider);
    try {
      final info = await svc.queryAnnouncementById(widget.id);
      if (!mounted) return;
      setState(() => _info = info);

      final bpm = '${info['bpmStatus'] ?? ''}';
      if (bpm == '1') {
        setState(() => _loading = false);
        return;
      }

      if (!widget.disabled) {
        final node = await svc.bizProcessNodeInfo(widget.id);
        final taskId = '${node['taskId'] ?? ''}';
        final taskKey = '${node['taskDefKey'] ?? ''}';
        if (taskId.isEmpty) {
          setState(() => _loading = false);
          return;
        }
        final trans = await svc.processTaskTransInfo(taskId);
        final transList = (trans['transitionList'] as List? ?? [])
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
        final steps = (trans['bpmLogStepList'] as List? ?? [])
            .whereType<Map>()
            .map((e) => '${e['taskName'] ?? ''}')
            .toList();
        final names = steps.isEmpty ? ['${trans['taskName'] ?? ''}'] : steps;
        names.add('...');
        if (!mounted) return;
        setState(() {
          _taskId = taskId;
          _taskKey = taskKey;
          _transitions = transList;
          _stepNames = names;
          _currentStep = names.length - 1;
          _loading = false;
        });
      } else {
        final his = await svc.bizHisProcessNodeInfo(widget.id);
        final procInsId = '${his['procInsId'] ?? ''}';
        if (procInsId.isEmpty) {
          setState(() => _loading = false);
          return;
        }
        final trans = await svc.hisProcessTaskTransInfo(procInsId);
        final steps = (trans['bpmLogStepList'] as List? ?? [])
            .whereType<Map>()
            .map((e) => '${e['taskName'] ?? ''}')
            .toList();
        if (!mounted) return;
        setState(() {
          _stepNames = steps.isEmpty
              ? ['${trans['currTaskName'] ?? ''}']
              : steps;
          _currentStep = _stepNames.length - 1;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('加载失败: $e')));
    }
  }

  Future<void> _deal() async {
    try {
      final svc = ref.read(securityServiceProvider);
      final _ = await svc.getActModeView(_taskKey);
      // uniapp 传 step 仅用于页面标题,实际提交不依赖;我们跳到 deal 页,
      // 把 taskId + transitionList 带过去,由 deal 页调用 processComplete。
      if (!mounted) return;
      final encoded = Uri.encodeComponent(jsonEncode(_transitions));
      await context.push(
        '/security/read/deal?taskId=$_taskId&transitions=$encoded',
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('操作失败: $e')));
      }
    }
  }

  static const _rows = [
    ('sczz', '生产装置'),
    ('yxts', '运行套数'),
    ('tcts', '停车套数'),
    ('dlzy', '断路作业'),
    ('tsdhzy', '特殊动火作业'),
    ('yjdhzy', '一级动火作业'),
    ('ejdhzy', '二级动火作业'),
    ('sxkjzy', '受限空间作业'),
    ('yjgkzy', '一级高处作业'),
    ('ejgczy', '二级高处作业'),
    ('sjgczy', '三级高处作业'),
    ('lsydzy', '临时用电作业'),
    ('yjdzzy', '一级吊装作业'),
    ('ejdzzy', '二级吊装作业'),
    ('sjdzzy', '三级吊装作业'),
    ('mbzy', '盲板作业'),
    ('jwxzy', '检维修作业'),
    ('dtzy', '动土作业'),
    ('sfycbszy_dictText', '是否有承包商作业'),
    ('sfcysscq_dictText', '是否处于试生产期'),
    ('sfcyktczt_dictText', '是否处于开停车状态'),
    ('sfkzzs_dictText', '是否开展中(扩)试'),
    ('ywzdyh_dictText', '有无重大隐患'),
    ('fxjb_dictText', '风险级别'),
    ('ypry_dictText', '研判人员'),
    ('ypcl', '研判材料'),
    ('cnr_dictText', '承诺人'),
    ('cnrq', '承诺日期'),
  ];

  @override
  Widget build(BuildContext context) {
    final bpm = '${_info['bpmStatus'] ?? ''}';
    final canDeal =
        !widget.disabled && bpm == '2' && _taskId.isNotEmpty && _transitions.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('风险研判与承诺公告详情')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                if (_stepNames.isNotEmpty)
                  Container(
                    color: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (int i = 0; i < _stepNames.length; i++)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: i <= _currentStep
                                  ? const Color(0xFF2979FF)
                                  : const Color(0xFFE0E0E0),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _stepNames[i],
                              style: TextStyle(
                                fontSize: 12,
                                color: i <= _currentStep
                                    ? Colors.white
                                    : const Color(0xFF666666),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                DetailSection(
                  title: '基本信息',
                  rows: [
                    for (final r in _rows)
                      ReadonlyRow(r.$2, '${_info[r.$1] ?? ''}'),
                  ],
                ),
                const SizedBox(height: 24),
                if (canDeal)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 60),
                    child: ElevatedButton(
                      onPressed: _deal,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2979FF),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: const Text('处理'),
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

// ==========================================================================
// /security/read/deal — 审批处理
// ==========================================================================

class SecurityReadDealPage extends ConsumerStatefulWidget {
  const SecurityReadDealPage({
    super.key,
    required this.taskId,
    required this.transitions,
  });
  final String taskId;
  final List<Map<String, dynamic>> transitions;

  @override
  ConsumerState<SecurityReadDealPage> createState() =>
      _SecurityReadDealPageState();
}

class _SecurityReadDealPageState extends ConsumerState<SecurityReadDealPage> {
  final _reason = TextEditingController();
  final _fileKey = GlobalKey<ImageUploadState>();
  bool _submitting = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit(Map<String, dynamic> transition) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final files = (_fileKey.currentState?.paths ?? const [])
          .map((p) => {
                'fileName': p.split('/').last,
                'filePath': p,
              })
          .toList();
      await ref.read(securityServiceProvider).processComplete({
        'taskId': widget.taskId,
        'reason': _reason.text.trim(),
        'fileList': jsonEncode(files),
        'nextnode': transition['nextnode'] ?? '',
        'processModel': 1,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('提交成功')));
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('提交失败: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('风险研判与承诺处理')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                const SectionTitle('风险研判与承诺审核'),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('处理意见',
                          style: TextStyle(
                              fontSize: 14, color: Color(0xFF333333))),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _reason,
                        minLines: 3,
                        maxLines: 6,
                        maxLength: 300,
                        decoration: const InputDecoration(
                          hintText: '请输入处理意见',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('附件',
                          style: TextStyle(
                              fontSize: 14, color: Color(0xFF333333))),
                      const SizedBox(height: 6),
                      ImageUpload(key: _fileKey, maxCount: 5),
                    ],
                  ),
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
          SafeArea(
            child: Container(
              color: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  for (int i = 0; i < widget.transitions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submitting
                            ? null
                            : () => _submit(widget.transitions[i]),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2979FF),
                          foregroundColor: Colors.white,
                        ),
                        child: Text(
                            '${widget.transitions[i]['Transition'] ?? '提交'}'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
