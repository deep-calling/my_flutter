import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 作业票模块的通用交互组件:单选 / 多选 / 日期时间选择器;
/// 状态文本 / 负责人映射等 pure 函数。

/// 选项一条 (text 显示, value 上送)
class PickerOption {
  const PickerOption({required this.text, required this.value});
  final String text;
  final String value;
}

/// 单选弹窗(带搜索),返回选中 value,取消返回 null。
Future<String?> showSinglePicker(
  BuildContext context, {
  required String title,
  required List<PickerOption> options,
  String? current,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _SinglePickerSheet(
      title: title,
      options: options,
      initial: current,
    ),
  );
}

/// 多选弹窗(带搜索),返回选中 value 列表,取消返回 null。
Future<List<String>?> showMultiPicker(
  BuildContext context, {
  required String title,
  required List<PickerOption> options,
  List<String> current = const [],
}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _MultiPickerSheet(
      title: title,
      options: options,
      initial: current,
    ),
  );
}

/// 中文风格滚轮日期时间选择器(年/月/日/时/分 5 列),
/// 返回 "YYYY-MM-DD HH:mm:ss" 格式字符串;取消返回 null。
Future<String?> showDateTimePicker(
  BuildContext context, {
  String? current,
}) {
  DateTime base = DateTime.now();
  if (current != null && current.isNotEmpty) {
    try {
      base = DateTime.parse(current.replaceFirst(' ', 'T'));
    } catch (_) {}
  }
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.white,
    builder: (ctx) => _DateTimeWheelSheet(initial: base),
  );
}

class _DateTimeWheelSheet extends StatefulWidget {
  const _DateTimeWheelSheet({required this.initial});
  final DateTime initial;

  @override
  State<_DateTimeWheelSheet> createState() => _DateTimeWheelSheetState();
}

class _DateTimeWheelSheetState extends State<_DateTimeWheelSheet> {
  static const int _yearSpanBack = 5;
  static const int _yearSpanForward = 10;

  late int _year;
  late int _month;
  late int _day;
  late int _hour;
  late int _minute;

  late final int _yearStart;
  late final int _yearEnd;

  late FixedExtentScrollController _yCtl;
  late FixedExtentScrollController _mCtl;
  late FixedExtentScrollController _dCtl;
  late FixedExtentScrollController _hCtl;
  late FixedExtentScrollController _miCtl;

  @override
  void initState() {
    super.initState();
    final base = widget.initial;
    _year = base.year;
    _month = base.month;
    _day = base.day;
    _hour = base.hour;
    _minute = base.minute;
    _yearStart = base.year - _yearSpanBack;
    _yearEnd = base.year + _yearSpanForward;
    _yCtl = FixedExtentScrollController(initialItem: _year - _yearStart);
    _mCtl = FixedExtentScrollController(initialItem: _month - 1);
    _dCtl = FixedExtentScrollController(initialItem: _day - 1);
    _hCtl = FixedExtentScrollController(initialItem: _hour);
    _miCtl = FixedExtentScrollController(initialItem: _minute);
  }

  @override
  void dispose() {
    _yCtl.dispose();
    _mCtl.dispose();
    _dCtl.dispose();
    _hCtl.dispose();
    _miCtl.dispose();
    super.dispose();
  }

  int _daysInMonth(int y, int m) {
    final firstNext = (m == 12) ? DateTime(y + 1, 1, 1) : DateTime(y, m + 1, 1);
    return firstNext.subtract(const Duration(days: 1)).day;
  }

  void _clampDay() {
    final max = _daysInMonth(_year, _month);
    if (_day > max) {
      _day = max;
      _dCtl.jumpToItem(_day - 1);
    }
  }

  String _pad(int v) => v.toString().padLeft(2, '0');

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int itemCount,
    required String Function(int index) label,
    required ValueChanged<int> onChanged,
  }) {
    return Expanded(
      child: CupertinoPicker(
        scrollController: controller,
        itemExtent: 36,
        useMagnifier: true,
        magnification: 1.08,
        squeeze: 1.1,
        selectionOverlay: const CupertinoPickerDefaultSelectionOverlay(
          background: Color(0x14409EFF),
        ),
        onSelectedItemChanged: onChanged,
        children: List.generate(
          itemCount,
          (i) => Center(
            child: Text(
              label(i),
              style: const TextStyle(fontSize: 16, color: Color(0xFF333333)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final yearCount = _yearEnd - _yearStart + 1;
    final dayCount = _daysInMonth(_year, _month);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFEEEEEE)),
              ),
            ),
            child: Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    '取消',
                    style: TextStyle(color: Color(0xFF909399), fontSize: 15),
                  ),
                ),
                const Expanded(
                  child: Center(
                    child: Text(
                      '请选择时间',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF303133),
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final result =
                        '$_year-${_pad(_month)}-${_pad(_day)} '
                        '${_pad(_hour)}:${_pad(_minute)}:00';
                    Navigator.pop(context, result);
                  },
                  child: const Text(
                    '确定',
                    style: TextStyle(color: Color(0xFF409EFF), fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 220,
            child: Row(
              children: [
                _wheel(
                  controller: _yCtl,
                  itemCount: yearCount,
                  label: (i) => '${_yearStart + i}年',
                  onChanged: (i) => setState(() {
                    _year = _yearStart + i;
                    _clampDay();
                  }),
                ),
                _wheel(
                  controller: _mCtl,
                  itemCount: 12,
                  label: (i) => '${i + 1}月',
                  onChanged: (i) => setState(() {
                    _month = i + 1;
                    _clampDay();
                  }),
                ),
                _wheel(
                  controller: _dCtl,
                  itemCount: dayCount,
                  label: (i) => '${i + 1}日',
                  onChanged: (i) => setState(() => _day = i + 1),
                ),
                _wheel(
                  controller: _hCtl,
                  itemCount: 24,
                  label: (i) => '${_pad(i)}时',
                  onChanged: (i) => setState(() => _hour = i),
                ),
                _wheel(
                  controller: _miCtl,
                  itemCount: 60,
                  label: (i) => '${_pad(i)}分',
                  onChanged: (i) => setState(() => _minute = i),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SinglePickerSheet extends StatefulWidget {
  const _SinglePickerSheet({
    required this.title,
    required this.options,
    this.initial,
  });
  final String title;
  final List<PickerOption> options;
  final String? initial;

  @override
  State<_SinglePickerSheet> createState() => _SinglePickerSheetState();
}

class _SinglePickerSheetState extends State<_SinglePickerSheet> {
  late String? _selected = widget.initial;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.options
        .where((o) => _query.isEmpty || o.text.contains(_query))
        .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: '搜索',
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          const Divider(height: 12),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('无匹配项'))
                : ListView.builder(
                    controller: controller,
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final o = filtered[i];
                      final sel = o.value == _selected;
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          sel
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: sel ? Colors.blue : Colors.grey,
                          size: 20,
                        ),
                        title: Text(o.text),
                        onTap: () => setState(() => _selected = o.value),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('取消'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _selected == null
                          ? null
                          : () => Navigator.pop(context, _selected),
                      child: const Text('确定'),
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

class _MultiPickerSheet extends StatefulWidget {
  const _MultiPickerSheet({
    required this.title,
    required this.options,
    required this.initial,
  });
  final String title;
  final List<PickerOption> options;
  final List<String> initial;

  @override
  State<_MultiPickerSheet> createState() => _MultiPickerSheetState();
}

class _MultiPickerSheetState extends State<_MultiPickerSheet> {
  late final Set<String> _selected = {...widget.initial};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.options
        .where((o) => _query.isEmpty || o.text.contains(_query))
        .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: '搜索',
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          const Divider(height: 12),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('无匹配项'))
                : ListView.builder(
                    controller: controller,
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final o = filtered[i];
                      final sel = _selected.contains(o.value);
                      return CheckboxListTile(
                        dense: true,
                        value: sel,
                        title: Text(o.text),
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            _selected.add(o.value);
                          } else {
                            _selected.remove(o.value);
                          }
                        }),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => setState(_selected.clear),
                    child: const Text('清空'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('取消'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.pop(context, _selected.toList()),
                      child: const Text('确定'),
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

// ============================================================
// 列表状态 / 负责人文本映射(对齐 flet ticket_list.py)
// ============================================================

/// (标签, 颜色) —— 根据 status/step/审批/暂停 综合判断
({String label, Color color}) statusLabel(Map<String, dynamic> item) {
  final status = item['status'];
  final step = int.tryParse('${item['step'] ?? 0}') ?? 0;
  final acceptance = '${item['acceptanceStatus'] ?? ''}';

  if (status == false || '$status' == 'false') {
    return (label: '待完善', color: Colors.grey);
  }
  if ('$status' == '4') {
    return (label: '已作废', color: Colors.grey);
  }
  if (step > 0 && step < 5) {
    return (label: '审批中', color: const Color(0xFF789262));
  }
  if (step == 5) {
    final approval = '${item['approvalStatus'] ?? ''}';
    if (approval == '1') {
      final begin = item['beginTime'] ?? item['dhBeginTime'];
      final pause = '${item['pauseStatus'] ?? ''}';
      final complete = '${item['completeStatus'] ?? ''}';
      if (begin == null || '$begin'.isEmpty) {
        return (label: '可开始', color: const Color(0xFF00C853));
      }
      if (pause == '1') {
        return (label: '作业暂停', color: const Color(0xFFFFA000));
      }
      if (complete == '1') {
        return (label: '作业待验收', color: const Color(0xFF00C853));
      }
      return (label: '作业中', color: const Color(0xFF00C853));
    }
  }
  if (step == 6 && acceptance == '2') {
    return (label: '已完成', color: Colors.black87);
  }
  return (label: '处理中', color: Colors.blue);
}

/// 根据 type 拿到 "作业负责人" 显示文本(飞机部分类型的字段不同)
String responsiblePersonText(Map<String, dynamic> item) {
  final t = '${item['type'] ?? ''}';
  if (t == '7') return '${item['zyzh_dictText'] ?? ''}';
  if (t == '11') return '${item['zydwfzr_dictText'] ?? ''}';
  return '${item['zyfzr_dictText'] ?? ''}';
}
