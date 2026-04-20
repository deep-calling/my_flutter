import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/ticket_service.dart';
import 'config.dart';
import 'ticket_widgets.dart';

/// 作业申请(zysq) 列表页 —— 对应 uniapp `pages/jobTicketSq/zysq.vue`。
/// 顶部"新增";每条记录带修改/发起申请/同意/驳回/删除操作。
class TicketApplyPage extends ConsumerStatefulWidget {
  const TicketApplyPage({super.key});

  @override
  ConsumerState<TicketApplyPage> createState() => _TicketApplyPageState();
}

const Map<String, ({String label, Color color})> _statusMap = {
  '0': (label: '待审核', color: Colors.orange),
  '1': (label: '审核中', color: Colors.blue),
  '2': (label: '已审核', color: Colors.green),
};

class _TicketApplyPageState extends ConsumerState<TicketApplyPage> {
  final _scrollCtrl = ScrollController();
  int _pageNo = 1;
  final int _pageSize = 10;
  int _total = 0;
  final List<Map<String, dynamic>> _items = [];
  bool _loading = false;

  List<PickerOption> _typeOptions = const [];
  List<PickerOption> _departOptions = const [];
  List<PickerOption> _peopleOptions = const [];

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels >=
              _scrollCtrl.position.maxScrollExtent - 200 &&
          !_loading &&
          _items.length < _total) {
        _pageNo++;
        _load();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadSources();
      await _load(reset: true);
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _flattenDeparts(Map<String, dynamic> tree, List<PickerOption> out) {
    if ('${tree['delFlag'] ?? '0'}' != '0') return;
    final children = (tree['children'] as List?) ?? [];
    if (children.isNotEmpty) {
      for (final c in children.whereType<Map>()) {
        _flattenDeparts(c.cast<String, dynamic>(), out);
      }
    } else {
      out.add(
        PickerOption(
          text: '${tree['departName'] ?? ''}',
          value: '${tree['id'] ?? ''}',
        ),
      );
    }
  }

  Future<void> _loadSources() async {
    final svc = ref.read(ticketServiceProvider);
    try {
      final t = await svc.getDictWorkType();
      _typeOptions = t
          .map(
            (r) => PickerOption(
              text: '${r['text'] ?? ''}',
              value: '${r['value'] ?? ''}',
            ),
          )
          .toList();
    } catch (_) {}
    try {
      final tree = await svc.getDepartTree();
      final list = <PickerOption>[];
      if (tree.isNotEmpty) _flattenDeparts(tree.first, list);
      _departOptions = list;
    } catch (_) {}
    try {
      final p = await svc.getPeopleList();
      _peopleOptions = p
          .map(
            (r) => PickerOption(
              text: '${r['xm'] ?? ''}',
              value: '${r['id'] ?? ''}',
            ),
          )
          .toList();
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() => _loading = true);
    if (reset) {
      _pageNo = 1;
      _items.clear();
      _total = 0;
    }
    try {
      final res = await ref.read(ticketServiceProvider).zysqList({
        'pageNo': _pageNo,
        'pageSize': _pageSize,
        'column': 'createTime',
        'order': 'desc',
      });
      final records = (res['records'] as List?)
              ?.whereType<Map>()
              .map((e) => e.cast<String, dynamic>())
              .toList() ??
          [];
      final total = res['total'];
      setState(() {
        _items.addAll(records);
        _total = total is int ? total : int.tryParse('$total') ?? 0;
      });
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

  Future<void> _goForm([Map<String, dynamic>? existing]) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _ApplyFormPage(
          existing: existing,
          typeOptions: _typeOptions,
          departOptions: _departOptions,
          peopleOptions: _peopleOptions,
        ),
      ),
    );
    if (ok == true) _load(reset: true);
  }

  Future<void> _apply(String id) async {
    try {
      await ref.read(ticketServiceProvider).zysqStatus(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('操作成功')),
      );
      _load(reset: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('操作失败: $e')),
      );
    }
  }

  Future<void> _reject(String id) async {
    try {
      await ref.read(ticketServiceProvider).zysqStatusNo(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已驳回')),
      );
      _load(reset: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('操作失败: $e')),
      );
    }
  }

  Future<void> _delete(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定要删除这条申请记录吗?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(ticketServiceProvider).zysqDelete(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('删除成功')),
      );
      _load(reset: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('删除失败: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F7),
      appBar: AppBar(
        title: const Text('作业申请'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: () => _goForm()),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child: _items.isEmpty && !_loading
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 56,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 8),
                        Text('暂无数据', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              )
            : ListView.builder(
                controller: _scrollCtrl,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _items.length + 1,
                itemBuilder: (ctx, i) {
                  if (i == _items.length) {
                    return Padding(
                      padding: const EdgeInsets.all(12),
                      child: Center(
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : _items.length < _total
                                ? const Text(
                                    '上拉加载更多',
                                    style: TextStyle(color: Colors.grey),
                                  )
                                : const SizedBox.shrink(),
                      ),
                    );
                  }
                  return _ApplyCard(
                    item: _items[i],
                    onEdit: () => _goForm(_items[i]),
                    onApply: () => _apply('${_items[i]['id'] ?? ''}'),
                    onReject: () => _reject('${_items[i]['id'] ?? ''}'),
                    onDelete: () => _delete('${_items[i]['id'] ?? ''}'),
                  );
                },
              ),
      ),
    );
  }
}

class _ApplyCard extends StatelessWidget {
  const _ApplyCard({
    required this.item,
    required this.onEdit,
    required this.onApply,
    required this.onReject,
    required this.onDelete,
  });
  final Map<String, dynamic> item;
  final VoidCallback onEdit;
  final VoidCallback onApply;
  final VoidCallback onReject;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final sq = '${item['sqStatus'] ?? '0'}';
    final st = _statusMap[sq] ?? (label: '未知', color: Colors.grey);
    final typeName = typeValueNames['${item['zylx'] ?? ''}'] ?? '';
    final actions = <Widget>[];
    if (sq == '0') {
      actions
        ..add(TextButton(onPressed: onEdit, child: const Text('修改')))
        ..add(TextButton(onPressed: onApply, child: const Text('发起申请')))
        ..add(
          TextButton(
            onPressed: onDelete,
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        );
    } else if (sq == '1') {
      actions
        ..add(
          TextButton(
            onPressed: onApply,
            style: TextButton.styleFrom(foregroundColor: Colors.green),
            child: const Text('同意'),
          ),
        )
        ..add(
          TextButton(
            onPressed: onReject,
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('驳回'),
          ),
        );
    } else if (sq == '2') {
      actions.add(
        TextButton(
          onPressed: onDelete,
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: const Text('删除'),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: st.color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    st.label,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  typeName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Text(
                  '${item['zyzbh'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF666666),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '申请时间: ${item['createTime'] ?? ''}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF666666)),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '申请人: ${item['sqr_dictText'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF666666),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '审核人: ${item['shry_dictText'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF666666),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '作业内容: ${item['zynr'] ?? ''}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF444444)),
            ),
            if (actions.isNotEmpty) Row(children: actions),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 新增 / 编辑 表单页
// ============================================================

class _ApplyFormPage extends ConsumerStatefulWidget {
  const _ApplyFormPage({
    this.existing,
    required this.typeOptions,
    required this.departOptions,
    required this.peopleOptions,
  });
  final Map<String, dynamic>? existing;
  final List<PickerOption> typeOptions;
  final List<PickerOption> departOptions;
  final List<PickerOption> peopleOptions;

  @override
  ConsumerState<_ApplyFormPage> createState() => _ApplyFormPageState();
}

class _ApplyFormPageState extends ConsumerState<_ApplyFormPage> {
  final Map<String, dynamic> _form = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing ?? const <String, dynamic>{};
    for (final k in [
      'id',
      'zyzbh',
      'zylx',
      'sqdw',
      'sqr',
      'shry',
      'zydd',
      'zydw',
      'zynr',
      'zykssj',
      'zyjssj',
    ]) {
      _form[k] = '${e[k] ?? ''}';
    }
  }

  String _displayName(String key, List<PickerOption> opts, {bool multi = false}) {
    final val = '${_form[key] ?? ''}';
    if (val.isEmpty) return '请选择';
    if (multi) {
      final vals = val.split(',').where((v) => v.isNotEmpty).toSet();
      final names = opts
          .where((o) => vals.contains(o.value))
          .map((o) => o.text)
          .toList();
      return names.isEmpty ? '请选择' : names.join(', ');
    }
    final m = opts.where((o) => o.value == val).toList();
    return m.isEmpty ? '请选择' : m.first.text;
  }

  Future<void> _pickSingle(
    String key,
    String title,
    List<PickerOption> opts,
  ) async {
    final picked = await showSinglePicker(
      context,
      title: title,
      options: opts,
      current: _form[key]?.toString(),
    );
    if (picked != null) setState(() => _form[key] = picked);
  }

  Future<void> _pickMulti(
    String key,
    String title,
    List<PickerOption> opts,
  ) async {
    final cur = '${_form[key] ?? ''}'
        .split(',')
        .where((v) => v.isNotEmpty)
        .toList();
    final picked = await showMultiPicker(
      context,
      title: title,
      options: opts,
      current: cur,
    );
    if (picked != null) setState(() => _form[key] = picked.join(','));
  }

  Future<void> _pickDateTime(String key) async {
    final picked = await showDateTimePicker(
      context,
      current: _form[key]?.toString(),
    );
    if (picked != null) setState(() => _form[key] = picked);
  }

  Future<void> _save() async {
    final missing = <String>[];
    if ('${_form['zylx'] ?? ''}'.isEmpty) missing.add('作业类型');
    if ('${_form['sqdw'] ?? ''}'.isEmpty) missing.add('申请部门');
    if ('${_form['sqr'] ?? ''}'.isEmpty) missing.add('申请人');
    if ('${_form['shry'] ?? ''}'.isEmpty) missing.add('审核人');
    if ('${_form['zydd'] ?? ''}'.isEmpty) missing.add('作业地点');
    if ('${_form['zydw'] ?? ''}'.isEmpty) missing.add('作业单位');
    if ('${_form['zynr'] ?? ''}'.isEmpty) missing.add('作业内容');
    if ('${_form['zykssj'] ?? ''}'.isEmpty) missing.add('预计作业开始时间');
    if ('${_form['zyjssj'] ?? ''}'.isEmpty) missing.add('预计作业结束时间');
    if (missing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('请填写: ${missing.take(3).join(", ")}')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{};
      _form.forEach((k, v) {
        if (k == 'id' && (v == null || v.toString().isEmpty)) return;
        payload[k] = v;
      });
      final svc = ref.read(ticketServiceProvider);
      if ('${_form['id'] ?? ''}'.isNotEmpty) {
        await svc.zysqEdit(payload);
      } else {
        await svc.zysqAdd(payload);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('操作成功!')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('保存失败: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _row({
    required String label,
    required bool required,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.white,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Row(
              children: [
                if (required)
                  const Text('* ', style: TextStyle(color: Colors.red)),
                Flexible(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF555555),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _text(String key, String hint, {bool readOnly = false}) {
    return TextFormField(
      initialValue: _form[key]?.toString() ?? '',
      readOnly: readOnly,
      onChanged: (v) => _form[key] = v,
      decoration: InputDecoration(
        hintText: hint,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _picker(String key, List<PickerOption> opts, String title, bool multi) {
    final name = _displayName(key, opts, multi: multi);
    final empty = name == '请选择';
    return InkWell(
      onTap: () => multi
          ? _pickMulti(key, title, opts)
          : _pickSingle(key, title, opts),
      child: InputDecorator(
        decoration: const InputDecoration(
          isDense: true,
          border: OutlineInputBorder(),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  color: empty ? Colors.grey : Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _dt(String key) {
    final val = '${_form[key] ?? ''}';
    return InkWell(
      onTap: () => _pickDateTime(key),
      child: InputDecorator(
        decoration: const InputDecoration(
          isDense: true,
          border: OutlineInputBorder(),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                val.isEmpty ? '请选择时间' : val,
                style: TextStyle(
                  color: val.isEmpty ? Colors.grey : Colors.black87,
                ),
              ),
            ),
            const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F7),
      appBar: AppBar(title: Text(isEdit ? '编辑申请' : '新增申请')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                _row(
                  label: '作业证编号',
                  required: false,
                  child: _text('zyzbh', '自动生成,无需输入', readOnly: true),
                ),
                const SizedBox(height: 4),
                _row(
                  label: '作业类型',
                  required: true,
                  child: _picker('zylx', widget.typeOptions, '选择作业类型', false),
                ),
                const SizedBox(height: 4),
                _row(
                  label: '申请部门',
                  required: true,
                  child:
                      _picker('sqdw', widget.departOptions, '选择申请部门', false),
                ),
                const SizedBox(height: 4),
                _row(
                  label: '申请人',
                  required: true,
                  child: _picker('sqr', widget.peopleOptions, '选择申请人', false),
                ),
                const SizedBox(height: 4),
                _row(
                  label: '审核人',
                  required: true,
                  child: _picker('shry', widget.peopleOptions, '选择审核人', true),
                ),
                const SizedBox(height: 4),
                _row(
                  label: '作业地点',
                  required: true,
                  child: _text('zydd', '请输入作业地点'),
                ),
                const SizedBox(height: 4),
                _row(
                  label: '作业单位',
                  required: true,
                  child: _text('zydw', '请输入作业单位'),
                ),
                const SizedBox(height: 4),
                _row(
                  label: '作业内容',
                  required: true,
                  child: _text('zynr', '请输入作业内容'),
                ),
                const SizedBox(height: 4),
                _row(
                  label: '预计作业开始时间',
                  required: true,
                  child: _dt('zykssj'),
                ),
                const SizedBox(height: 4),
                _row(
                  label: '预计作业结束时间',
                  required: true,
                  child: _dt('zyjssj'),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(12),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: const Text('取消'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('保存'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
