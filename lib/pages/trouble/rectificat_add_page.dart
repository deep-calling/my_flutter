import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/trouble_service.dart';
import '../../widgets/detail_widgets.dart';
import '../../widgets/image_upload.dart';

class RectificatAddPage extends ConsumerStatefulWidget {
  const RectificatAddPage({super.key, required this.moduleType});
  final String moduleType;

  @override
  ConsumerState<RectificatAddPage> createState() =>
      _RectificatAddPageState();
}

class _RectificatAddPageState extends ConsumerState<RectificatAddPage> {
  final _form = <String, dynamic>{
    'zgbt': '',
    'zgly': '',
    'zgdx': '',
    'bhgys': '',
    'riskAnalysisObjectId': '',
    'riskManageMeasureId': '',
    'yhjb': '',
    'djsj': '',
    'fxr': '',
    'jclyfl': '',
    'zllx': '',
    'zyfl': '',
    'yhms': '',
    'zrr': '',
    'rwglfl': '',
    'fshj': '',
    'yqzgwcrq': '',
    'bz': '',
  };
  final _zgbtCtl = TextEditingController();
  final _zgdxCtl = TextEditingController();
  final _bhgysCtl = TextEditingController();
  final _yhmsCtl = TextEditingController();
  final _bzCtl = TextEditingController();
  final _imgKey = GlobalKey<ImageUploadState>();

  // 联动下拉数据
  List<Map<String, dynamic>> _riskObjects = [];
  List<Map<String, dynamic>> _riskMeasures = [];
  List<Map<String, dynamic>> _people = [];
  List<Map<String, dynamic>> _yhjb = [];
  List<Map<String, dynamic>> _jclyfl = [];
  List<Map<String, dynamic>> _zllx = [];
  List<Map<String, dynamic>> _zyfl = [];
  List<Map<String, dynamic>> _zgly = [];
  List<Map<String, dynamic>> _rwglfl = [];
  List<Map<String, dynamic>> _fshj = [];

  // 显示文本
  final Map<String, String> _labels = {};
  bool _submitting = false;

  bool get _isBbzrz => widget.moduleType == 'bbzrz';

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  @override
  void dispose() {
    _zgbtCtl.dispose();
    _zgdxCtl.dispose();
    _bhgysCtl.dispose();
    _yhmsCtl.dispose();
    _bzCtl.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    final svc = ref.read(troubleServiceProvider);
    try {
      final results = await Future.wait([
        svc.riskObjectList(pageNo: 1, pageSize: 200),
        svc.dangerDict('tb_hidden_danger_yhjb'),
        svc.dangerDict('tb_hidden_danger_jclyfl'),
        svc.dangerDict('tb_hidden_danger_zllx'),
        svc.dangerDict('tb_hidden_danger_zyfl'),
        svc.peopleList(),
        svc.dangerDict('tb_hidden_danger_zgly'),
        svc.dangerDict('tb_hidden_danger_rwglfl'),
        svc.dangerDict('tb_hidden_danger_fshj'),
      ]);
      if (!mounted) return;
      setState(() {
        final objMap = results[0] as Map<String, dynamic>;
        final objList = (objMap['records'] as List?) ?? const [];
        _riskObjects = objList
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
        _yhjb = results[1] as List<Map<String, dynamic>>;
        _jclyfl = results[2] as List<Map<String, dynamic>>;
        _zllx = results[3] as List<Map<String, dynamic>>;
        _zyfl = results[4] as List<Map<String, dynamic>>;
        _people = results[5] as List<Map<String, dynamic>>;
        _zgly = results[6] as List<Map<String, dynamic>>;
        _rwglfl = results[7] as List<Map<String, dynamic>>;
        _fshj = results[8] as List<Map<String, dynamic>>;
      });
    } catch (_) {}
  }

  Future<void> _onPickObject() async {
    final picked = await _pickFromList(
      title: '风险分析对象',
      items: _riskObjects,
      labelOf: (m) => m['riskAnalysisObjectName']?.toString() ?? '',
    );
    if (picked == null) return;
    final id = picked['id']?.toString() ?? '';
    setState(() {
      _form['riskAnalysisObjectId'] = id;
      _labels['riskAnalysisObjectId'] =
          picked['riskAnalysisObjectName']?.toString() ?? '';
      _form['riskManageMeasureId'] = '';
      _labels['riskManageMeasureId'] = '';
      _riskMeasures = [];
    });
    try {
      final list = await ref
          .read(troubleServiceProvider)
          .riskMeasureByObject(id);
      if (!mounted) return;
      setState(() => _riskMeasures = list);
    } catch (_) {}
  }

  Future<void> _onPickMeasure() async {
    if (_riskMeasures.isEmpty) {
      _toast('请先选择风险分析对象');
      return;
    }
    final picked = await _pickFromList(
      title: '风险管控措施',
      items: _riskMeasures,
      labelOf: (m) => m['manageMeasureDesc']?.toString() ?? '',
    );
    if (picked == null) return;
    setState(() {
      _form['riskManageMeasureId'] = picked['id']?.toString() ?? '';
      _labels['riskManageMeasureId'] =
          picked['manageMeasureDesc']?.toString() ?? '';
    });
  }

  Future<void> _onPickDict(
    String key,
    String label,
    List<Map<String, dynamic>> items,
  ) async {
    final picked = await _pickFromList(
      title: label,
      items: items,
      labelOf: (m) => (m['text'] ?? m['xm'] ?? '').toString(),
    );
    if (picked == null) return;
    setState(() {
      _form[key] =
          picked['value']?.toString() ?? picked['id']?.toString() ?? '';
      _labels[key] = (picked['text'] ?? picked['xm'] ?? '').toString();
    });
  }

  Future<void> _onPickPerson(String key, String label) async {
    final picked = await _pickFromList(
      title: label,
      items: _people,
      labelOf: (m) =>
          (m['xm'] ?? m['realname'] ?? m['text'] ?? '').toString(),
    );
    if (picked == null) return;
    setState(() {
      _form[key] =
          picked['id']?.toString() ?? picked['username']?.toString() ?? '';
      _labels[key] =
          (picked['xm'] ?? picked['realname'] ?? picked['text'] ?? '')
              .toString();
    });
  }

  Future<Map<String, dynamic>?> _pickFromList({
    required String title,
    required List<Map<String, dynamic>> items,
    required String Function(Map<String, dynamic>) labelOf,
  }) async {
    if (items.isEmpty) {
      _toast('暂无数据');
      return null;
    }
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 48,
              alignment: Alignment.center,
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500)),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: items.length,
                separatorBuilder: (ctx, idx) => const Divider(height: 1),
                itemBuilder: (c, i) => ListTile(
                  title: Text(labelOf(items[i])),
                  onTap: () => Navigator.pop(ctx, items[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate(String key) async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d == null) return;
    final s = '${d.year}-${_pad(d.month)}-${_pad(d.day)}';
    setState(() => _form[key] = s);
  }

  String _pad(int v) => v.toString().padLeft(2, '0');

  Future<void> _submit() async {
    _form['zgbt'] = _zgbtCtl.text.trim();
    _form['zgdx'] = _zgdxCtl.text.trim();
    _form['bhgys'] = _bhgysCtl.text.trim();
    _form['yhms'] = _yhmsCtl.text.trim();
    _form['bz'] = _bzCtl.text.trim();
    if (_form['zgbt'].toString().isEmpty) {
      _toast('请输入整改标题');
      return;
    }
    if (_form['zgdx'].toString().isEmpty) {
      _toast('请输入整改对象');
      return;
    }
    if (_form['zrr'].toString().isEmpty) {
      _toast('请选择整改责任人');
      return;
    }
    setState(() => _submitting = true);
    try {
      final paths = _imgKey.currentState?.paths ?? const [];
      final payload = <String, dynamic>{
        ..._form,
        'taskType': _isBbzrz ? 1 : 0,
        if (paths.isNotEmpty) 'zgxgzp': paths.join(','),
      };
      final id = await ref.read(troubleServiceProvider).addRect(payload);
      if (id.isNotEmpty) {
        await ref.read(troubleServiceProvider).startMutilProcess(id: id);
      }
      if (!mounted) return;
      _toast('添加成功');
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      _toast('提交失败: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _toast(String m) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(
        title: Text(_isBbzrz ? '新增包保整改' : '新增隐患整改'),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          const SectionTitle('基本信息'),
          _inputRow('整改标题', _zgbtCtl, required: true),
          _pickerRow('整改来源', _labels['zgly'] ?? '',
              () => _onPickDict('zgly', '整改来源', _zgly)),
          _inputRow('整改对象', _zgdxCtl, required: true),
          _inputRow('不合规要素', _bhgysCtl),
          _pickerRow('风险分析对象',
              _labels['riskAnalysisObjectId'] ?? '', _onPickObject),
          _pickerRow('风险管控措施',
              _labels['riskManageMeasureId'] ?? '', _onPickMeasure),
          _pickerRow('隐患级别', _labels['yhjb'] ?? '',
              () => _onPickDict('yhjb', '隐患级别', _yhjb)),
          _dateRow('登记时间', _form['djsj']?.toString() ?? '',
              () => _pickDate('djsj')),
          _pickerRow('发现人', _labels['fxr'] ?? '',
              () => _onPickPerson('fxr', '发现人')),
          _pickerRow('隐患来源', _labels['jclyfl'] ?? '',
              () => _onPickDict('jclyfl', '隐患来源', _jclyfl)),
          _pickerRow('治理类型', _labels['zllx'] ?? '',
              () => _onPickDict('zllx', '治理类型', _zllx)),
          _pickerRow('隐患类型', _labels['zyfl'] ?? '',
              () => _onPickDict('zyfl', '隐患类型', _zyfl)),
          _pickerRow('任务管理分类', _labels['rwglfl'] ?? '',
              () => _onPickDict('rwglfl', '任务管理分类', _rwglfl)),
          _pickerRow('发生环节', _labels['fshj'] ?? '',
              () => _onPickDict('fshj', '发生环节', _fshj)),
          _textareaRow('隐患描述', _yhmsCtl),
          _pickerRow('整改责任人', _labels['zrr'] ?? '',
              () => _onPickPerson('zrr', '整改责任人'),
              required: true),
          _dateRow('要求完成日期', _form['yqzgwcrq']?.toString() ?? '',
              () => _pickDate('yqzgwcrq'),
              required: true),
          const SectionTitle('相关照片'),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: ImageUpload(key: _imgKey),
          ),
          _textareaRow('备注', _bzCtl),
          Padding(
            padding: const EdgeInsets.all(40),
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('提交'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputRow(
    String label,
    TextEditingController ctl, {
    bool required = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: _label(label, required),
          ),
          Expanded(
            child: TextField(
              controller: ctl,
              decoration: const InputDecoration(
                hintText: '请填写',
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _textareaRow(String label, TextEditingController ctl) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: _label(label, false),
          ),
          Expanded(
            child: TextField(
              controller: ctl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: '请输入',
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pickerRow(
    String label,
    String value,
    VoidCallback onTap, {
    bool required = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
        ),
        child: Row(
          children: [
            SizedBox(width: 130, child: _label(label, required)),
            Expanded(
              child: Text(
                value.isEmpty ? '请选择' : value,
                style: TextStyle(
                  fontSize: 14,
                  color: value.isEmpty
                      ? const Color(0xFFBBBBBB)
                      : const Color(0xFF333333),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFFBBBBBB)),
          ],
        ),
      ),
    );
  }

  Widget _dateRow(
    String label,
    String value,
    VoidCallback onTap, {
    bool required = false,
  }) {
    return _pickerRow(label, value, onTap, required: required);
  }

  Widget _label(String label, bool required) {
    return RichText(
      text: TextSpan(
        text: label,
        style: const TextStyle(fontSize: 14, color: Color(0xFF333333)),
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: Colors.red),
            ),
        ],
      ),
    );
  }
}
