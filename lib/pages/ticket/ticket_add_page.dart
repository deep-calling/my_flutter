import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/ticket_service.dart';
import 'config.dart';
import 'ticket_widgets.dart';

/// 作业票新增 / 编辑页 —— 根据 type 选择字段集,动态渲染表单。
///
/// 路由参数:
/// - type: 后端类型值 (3/4/5/7/8/10/11/12)
/// - sq: 作业申请 id (编辑 / 从申请转化时带入,可空)
class TicketAddPage extends ConsumerStatefulWidget {
  const TicketAddPage({super.key, required this.typeValue, this.sqId = ''});
  final String typeValue;
  final String sqId;

  @override
  ConsumerState<TicketAddPage> createState() => _TicketAddPageState();
}

class _TicketAddPageState extends ConsumerState<TicketAddPage> {
  late final TicketTypeConfig _config;
  late final List<FieldDef> _fields;

  final Map<String, dynamic> _formData = {};

  // 数据源
  final Map<String, List<PickerOption>> _sources = {
    'departs': [],
    'peoples': [],
    'peoplesZS': [],
    'peoplesZSs': [],
    'cameras': [],
    'typeList': [],
    'qttsywbhs': [],
    'zyjbs': [],
    'zylxs': [],
  };

  final Map<String, TextEditingController> _textCtrls = {};

  // 经纬度坐标(JSON 字符串) —— 对齐 uniapp getMapZB:
  // 页面加载时自动从 `tb_base_gis_children_model_info` 取企业一张图初始坐标,
  // 序列化为 `{sysOrgCode, height, locations:[{lng,lat}]}` 存入 _zb,
  // 提交时作为 `_config.coordField` 字段发给后端;若为空提示去配置坐标。
  String _zb = '';

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final cfg = getConfigByTypeValue(widget.typeValue);
    if (cfg == null) {
      _config = ticketTypes['DH']!;
    } else {
      _config = cfg;
    }
    _fields = getAllFields(_config);
    _formData['type'] = widget.typeValue;
    for (final f in _fields) {
      if (f.widget == FieldWidget.radio && f.radioOptions.isNotEmpty) {
        _formData[f.key] = _config.analysisDefault;
      }
      if (f.widget == FieldWidget.input || f.widget == FieldWidget.number) {
        _textCtrls[f.key] = TextEditingController();
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadSources();
      await _loadMapZB();
      if (widget.sqId.isNotEmpty) await _loadExisting();
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    for (final c in _textCtrls.values) {
      c.dispose();
    }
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
    final zyjbDict =
        _config.zyjbDict.isNotEmpty ? _config.zyjbDict : 'ticket_zyjb';
    try {
      final results = await Future.wait([
        svc.getDepartTree(),
        svc.getPeopleList(),
        svc.getCameraList(),
        svc.getDictWorkType(),
        svc.getDictItems(zyjbDict),
        svc.getDictItems('mbcd_zylx'),
        svc.getPeopleZsList(widget.typeValue),
      ]);
      final depart = results[0];
      final peoples = results[1];
      final cameras = results[2];
      final typeList = results[3];
      final zyjbs = results[4];
      final zylxs = results[5];
      final zs = results[6];

      final flatDepart = <PickerOption>[];
      if (depart.isNotEmpty) {
        _flattenDeparts(depart.first, flatDepart);
      }
      _sources['departs'] = flatDepart;
      _sources['peoples'] = peoples
          .map(
            (r) => PickerOption(
              text: '${r['xm'] ?? ''}',
              value: '${r['id'] ?? ''}',
            ),
          )
          .toList();
      _sources['cameras'] = cameras
          .map(
            (r) => PickerOption(
              text: '${r['cameraCode'] ?? ''}',
              value: '${r['id'] ?? ''}',
            ),
          )
          .toList();
      _sources['typeList'] = typeList
          .map(
            (r) => PickerOption(
              text: '${r['text'] ?? ''}',
              value: '${r['value'] ?? ''}',
            ),
          )
          .toList();
      _sources['zyjbs'] = zyjbs
          .map(
            (r) => PickerOption(
              text: '${r['text'] ?? ''}',
              value: '${r['value'] ?? ''}',
            ),
          )
          .toList();
      _sources['zylxs'] = zylxs
          .map(
            (r) => PickerOption(
              text: '${r['text'] ?? ''}',
              value: '${r['value'] ?? ''}',
            ),
          )
          .toList();
      _sources['peoplesZS'] = zs
          .map(
            (r) => PickerOption(
              text: '${r['xm'] ?? ''}',
              value: '${r['id'] ?? ''}',
            ),
          )
          .toList();
    } catch (_) {}
  }

  /// 对齐 uniapp getMapZB —— 从企业一张图配置表取初始坐标,
  /// 结构与 uniapp 完全一致: {sysOrgCode, height, locations}。
  Future<void> _loadMapZB() async {
    try {
      final list = await ref.read(ticketServiceProvider).getTableData({
        'table': 'tb_base_gis_children_model_info',
        'columns': 'longitude lng, latitude lat',
        'limits':
            'del_flag = 0 and audit_status = 2 ORDER BY create_time LIMIT 1',
      });
      if (list.isNotEmpty) {
        _zb = jsonEncode({
          'sysOrgCode': 'A01A01',
          'height': '2',
          'locations': list,
        });
      } else {
        _zb = '';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请配置 企业一张图初始坐标!')),
          );
        }
      }
    } catch (_) {
      _zb = '';
    }
  }

  Future<void> _reloadPeoplesZSs() async {
    final ids = '${_formData['zyr'] ?? ''}';
    if (ids.isEmpty) {
      _sources['peoplesZSs'] = [];
      return;
    }
    try {
      final list = await ref.read(ticketServiceProvider).getUserZs(
            ticketType: widget.typeValue,
            ids: ids,
          );
      _sources['peoplesZSs'] = list
          .map(
            (r) => PickerOption(
              text: '${r['zs'] ?? ''}',
              value: '${r['zsId'] ?? ''}',
            ),
          )
          .toList();
    } catch (_) {
      _sources['peoplesZSs'] = [];
    }
  }

  Future<void> _reloadQttsywbhs() async {
    final zylb = '${_formData['sjdqttszy'] ?? ''}';
    if (zylb.isEmpty) {
      _sources['qttsywbhs'] = [];
      return;
    }
    try {
      final list =
          await ref.read(ticketServiceProvider).getQttszyzbhList(zylb);
      _sources['qttsywbhs'] = list
          .map(
            (r) => PickerOption(
              text: '${r['text'] ?? ''}',
              value: '${r['text'] ?? ''}',
            ),
          )
          .toList();
    } catch (_) {
      _sources['qttsywbhs'] = [];
    }
  }

  Future<void> _loadExisting() async {
    try {
      final res = await ref.read(ticketServiceProvider).ticketDetail(
            queryPath: _config.queryPath,
            ticketId: widget.sqId,
          );
      if (res.isEmpty) return;
      res.forEach((k, v) {
        if (v != null && '$v'.isNotEmpty) {
          _formData[k] = v;
        }
      });
      for (final key in _textCtrls.keys) {
        _textCtrls[key]!.text = '${_formData[key] ?? ''}';
      }
      final raw = res[_config.coordField];
      if (raw != null && '$raw'.isNotEmpty) {
        _zb = raw is String ? raw : jsonEncode(raw);
      }
      await _reloadPeoplesZSs();
      await _reloadQttsywbhs();
    } catch (_) {}
  }

  bool _fieldVisible(FieldDef f) {
    if (f.conditionKey == null) return true;
    return '${_formData[f.conditionKey] ?? ''}' == f.conditionValue;
  }

  String _displayFor(FieldDef f) {
    final v = '${_formData[f.key] ?? ''}';
    if (v.isEmpty) {
      return f.widget == FieldWidget.datetime ? '请选择时间' : '请选择';
    }
    if (f.widget == FieldWidget.selectSingle ||
        f.widget == FieldWidget.selectMulti) {
      final opts = _sources[f.source] ?? const [];
      if (f.widget == FieldWidget.selectMulti) {
        final vals = v.split(',').where((x) => x.isNotEmpty).toSet();
        final names = opts
            .where((o) => vals.contains(o.value))
            .map((o) => o.text)
            .toList();
        return names.isEmpty ? '请选择' : names.join(', ');
      }
      final m = opts.where((o) => o.value == v).toList();
      return m.isEmpty ? '请选择' : m.first.text;
    }
    return v;
  }

  Future<void> _onPickField(FieldDef f) async {
    final opts = _sources[f.source] ?? const [];
    if (f.widget == FieldWidget.selectSingle) {
      final picked = await showSinglePicker(
        context,
        title: f.label,
        options: opts,
        current: _formData[f.key]?.toString(),
      );
      if (picked != null) {
        setState(() => _formData[f.key] = picked);
      }
    } else if (f.widget == FieldWidget.selectMulti) {
      final cur = '${_formData[f.key] ?? ''}'
          .split(',')
          .where((x) => x.isNotEmpty)
          .toList();
      final picked = await showMultiPicker(
        context,
        title: f.label,
        options: opts,
        current: cur,
      );
      if (picked != null) {
        _formData[f.key] = picked.join(',');
        if (f.key == 'zyr') {
          _formData['dhzsbh'] = '';
          await _reloadPeoplesZSs();
        } else if (f.key == 'sjdqttszy') {
          final tailKey =
              _config.code == 'DH' ? 'qttsywbh' : 'sjdqttszyaqzyzbh';
          _formData[tailKey] = '';
          await _reloadQttsywbhs();
        }
        if (mounted) setState(() {});
      }
    } else if (f.widget == FieldWidget.datetime) {
      final picked = await showDateTimePicker(
        context,
        current: _formData[f.key]?.toString(),
      );
      if (picked != null) setState(() => _formData[f.key] = picked);
    }
  }

  Widget _buildField(FieldDef f) {
    switch (f.widget) {
      case FieldWidget.input:
      case FieldWidget.number:
        return TextField(
          controller: _textCtrls[f.key],
          keyboardType: f.widget == FieldWidget.number
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          inputFormatters: f.widget == FieldWidget.number
              ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]'))]
              : null,
          onChanged: (v) => _formData[f.key] = v,
          decoration: const InputDecoration(
            isDense: true,
            border: OutlineInputBorder(),
          ),
        );
      case FieldWidget.selectSingle:
      case FieldWidget.selectMulti:
      case FieldWidget.datetime:
        final txt = _displayFor(f);
        final empty = txt == '请选择' || txt == '请选择时间';
        return InkWell(
          onTap: () => _onPickField(f),
          child: InputDecorator(
            decoration: const InputDecoration(
              isDense: true,
              border: OutlineInputBorder(),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    txt,
                    style: TextStyle(
                      color: empty ? Colors.grey : Colors.black87,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  f.widget == FieldWidget.datetime
                      ? Icons.calendar_today
                      : Icons.arrow_drop_down,
                  size: f.widget == FieldWidget.datetime ? 16 : 20,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        );
      case FieldWidget.radio:
        final val = '${_formData[f.key] ?? _config.analysisDefault}';
        return Row(
          children: [
            for (final o in f.radioOptions) ...[
              Radio<String>(
                value: o.value,
                groupValue: val,
                onChanged: (v) => setState(() => _formData[f.key] = v ?? ''),
              ),
              Text(o.text),
              const SizedBox(width: 16),
            ],
          ],
        );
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

  Future<void> _save() async {
    final missing = <String>[];
    for (final f in _fields) {
      if (!f.required) continue;
      if (!_fieldVisible(f)) continue;
      final v = '${_formData[f.key] ?? ''}';
      if (v.isEmpty) missing.add(f.label);
    }
    if (missing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('请填写: ${missing.take(3).join(", ")}')),
      );
      return;
    }
    if (_zb.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请配置 企业一张图初始坐标!')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{..._formData};
      payload[_config.coordField] = _zb;
      final svc = ref.read(ticketServiceProvider);
      if (widget.sqId.isNotEmpty && (payload['id'] == null ||
          '${payload['id']}'.isEmpty)) {
        payload['id'] = widget.sqId;
      }
      if (widget.sqId.isNotEmpty) {
        await svc.ticketEdit(editPath: _config.editPath, data: payload);
      } else {
        await svc.ticketAdd(addPath: _config.addPath, data: payload);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('保存成功')),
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text('${_config.name} · 新增')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final rows = <Widget>[];
    for (final f in _fields) {
      if (!_fieldVisible(f)) continue;
      rows.add(
        _row(
          label: f.label,
          required: f.required,
          child: _buildField(f),
        ),
      );
      rows.add(const SizedBox(height: 4));
    }
    rows.add(_row(
      label: '作业坐标',
      required: true,
      child: Text(
        _zb.isEmpty ? '未配置 (企业一张图)' : '已从企业一张图读取',
        style: TextStyle(
          fontSize: 13,
          color: _zb.isEmpty ? Colors.redAccent : const Color(0xFF555555),
        ),
      ),
    ));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F7),
      appBar: AppBar(
        title: Text(widget.sqId.isNotEmpty
            ? '编辑${_config.name}'
            : '新增${_config.name}'),
      ),
      body: Column(
        children: [
          Expanded(child: ListView(children: rows)),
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
