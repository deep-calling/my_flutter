import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:signature/signature.dart';

import '../../core/api_client_provider.dart';
import '../../core/config.dart';
import '../../services/ticket_service.dart';
import '../../widgets/image_upload.dart';
import 'config.dart';

/// 作业票签名页 —— 5 种模式:
///   confess / assessment / assessment_other / approve / acceptance
///
/// 导航参数(query):
/// - mode: 字符串,上述之一
/// - type: 作业票类型值(3/4/5/...)
/// - info: URL 编码的 JSON,必须包含 {ticketId, id, status?, opinion?, signArea?, photo?, selected?, aqcs?, applyStatus?}
class TicketSignPage extends ConsumerStatefulWidget {
  const TicketSignPage({
    super.key,
    required this.mode,
    required this.typeValue,
    required this.infoEncoded,
  });
  final String mode;
  final String typeValue;
  final String infoEncoded;

  @override
  ConsumerState<TicketSignPage> createState() => _TicketSignPageState();
}

const _modeTitles = {
  'confess': '安全交底签名',
  'assessment': '安全措施确认',
  'assessment_other': '其他安全措施确认',
  'approve': '审批签名',
  'acceptance': '验收签名',
};

class _TicketSignPageState extends ConsumerState<TicketSignPage> {
  late final Map<String, dynamic> _info;
  late final TicketTypeConfig _config;
  late final bool _isReadonly;
  late final String _ticketId;
  late final String _itemId;

  late SignatureController _signCtrl;
  /// assessment_other 专用:其他安全措施编制人签字 controller
  /// (对齐 uniapp `qtaqcsbzrArea`/提交参数 `text`)。
  late SignatureController _signCtrl2;
  final GlobalKey<ImageUploadState> _photoKey = GlobalKey<ImageUploadState>();

  final TextEditingController _opinionCtrl = TextEditingController();
  final TextEditingController _aqcsCtrl = TextEditingController();
  String _selected = '';
  String _applyStatus = '';
  String _uploadedSignPath = '';
  /// 其他安全措施编制人已上传的签名路径(来自 ticket 详情 `qtaqcsbzrArea`)。
  String _uploadedSignPath2 = '';
  bool _submitting = false;
  bool _uploadingSign = false;

  List<Map<String, dynamic>> _applyStatusOptions = const [];

  @override
  void initState() {
    super.initState();
    _config = getConfigByTypeValue(widget.typeValue)!;
    // GoRouter 的 queryParameters 已自动 URL 解码过,所以先直接 jsonDecode;
    // 若遇到未解码的场景(外部拼 URL 传入),再走 decodeComponent 兜底。
    // 之前硬编码再做一次 decodeComponent,碰到大数 id / 中文会让 jsonDecode 失败,
    // _info 变空 → 提交时 id/ticketId/aqcs 全丢。
    Map<String, dynamic>? parsed;
    try {
      parsed = (jsonDecode(widget.infoEncoded) as Map).cast<String, dynamic>();
    } catch (_) {
      try {
        parsed = (jsonDecode(Uri.decodeComponent(widget.infoEncoded)) as Map)
            .cast<String, dynamic>();
      } catch (_) {}
    }
    _info = parsed ?? <String, dynamic>{};
    _isReadonly = '${_info['status'] ?? ''}' == '2';
    _ticketId = '${_info['ticketId'] ?? ''}';
    _itemId = '${_info['id'] ?? ''}';
    _opinionCtrl.text = '${_info['opinion'] ?? ''}';
    final rawAqcs = '${_info['aqcs'] ?? ''}';
    _aqcsCtrl.text = widget.mode == 'assessment_other' &&
            rawAqcs.contains('其他安全措施：')
        ? rawAqcs.split('其他安全措施：').last
        : rawAqcs;
    _selected = '${_info['selected'] ?? ''}';
    _applyStatus = '${_info['applyStatus'] ?? ''}';
    _uploadedSignPath = '${_info['signArea'] ?? ''}';

    _signCtrl = SignatureController(
      penStrokeWidth: 2,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );
    _signCtrl2 = SignatureController(
      penStrokeWidth: 2,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );

    if (widget.mode == 'approve' && !_isReadonly) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadApplyStatus());
    }
    if (widget.mode == 'assessment_other') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadTicketExtra());
    }
  }

  @override
  void dispose() {
    _signCtrl.dispose();
    _signCtrl2.dispose();
    _opinionCtrl.dispose();
    _aqcsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadApplyStatus() async {
    try {
      final list = await ref
          .read(ticketServiceProvider)
          .getDictApplyStatus(_config.apiPrefix);
      setState(() => _applyStatusOptions = list.isEmpty
          ? [
              {'title': '同意', 'value': '1'},
              {'title': '不同意', 'value': '2'},
            ]
          : list);
    } catch (_) {
      setState(() => _applyStatusOptions = [
            {'title': '同意', 'value': '1'},
            {'title': '不同意', 'value': '2'},
          ]);
    }
  }

  /// assessment_other 模式下,先拉 ticket 详情取 `qtaqcsbzrArea`
  /// (其他安全措施编制人签字),对齐 uniapp assessmentOtherSign.vue 的
  /// `initInfo` → `queryPageById` 行为。
  Future<void> _loadTicketExtra() async {
    try {
      final svc = ref.read(ticketServiceProvider);
      final info = await svc.ticketDetail(
        queryPath: _config.queryPath,
        ticketId: _ticketId,
      );
      if (!mounted) return;
      // 若用户在网络往返期间已经自己签字上传,保留用户操作结果,
      // 否则会出现"签字完点确认,过一会自己被清空"的竞态。
      if (_uploadedSignPath2.isNotEmpty) return;
      setState(() {
        _uploadedSignPath2 = '${info['qtaqcsbzrArea'] ?? ''}';
      });
    } catch (_) {}
  }

  Future<String?> _uploadSignature() async {
    if (_uploadedSignPath.isNotEmpty && _signCtrl.isEmpty) {
      return _uploadedSignPath;
    }
    if (_signCtrl.isEmpty) return null;
    setState(() => _uploadingSign = true);
    try {
      final Uint8List? bytes = await _signCtrl.toPngBytes();
      if (bytes == null) return null;
      final api = ref.read(apiClientProvider);
      final path = await api.uploadBytes(
        AppConfig.uploadPath,
        bytes,
        filename: 'sign_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      _uploadedSignPath = path;
      return path;
    } finally {
      if (mounted) setState(() => _uploadingSign = false);
    }
  }

  /// 其他安全措施编制人签字上传(assessment_other 专用)。
  Future<String?> _uploadSignature2() async {
    if (_uploadedSignPath2.isNotEmpty && _signCtrl2.isEmpty) {
      return _uploadedSignPath2;
    }
    if (_signCtrl2.isEmpty) return null;
    setState(() => _uploadingSign = true);
    try {
      final Uint8List? bytes = await _signCtrl2.toPngBytes();
      if (bytes == null) return null;
      final api = ref.read(apiClientProvider);
      final path = await api.uploadBytes(
        AppConfig.uploadPath,
        bytes,
        filename: 'sign_qtbzr_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      _uploadedSignPath2 = path;
      return path;
    } finally {
      if (mounted) setState(() => _uploadingSign = false);
    }
  }

  Future<void> _submit() async {
    if (widget.mode == 'assessment' || widget.mode == 'assessment_other') {
      if (_selected.isEmpty) {
        _snack('请先确认是否涉及');
        return;
      }
    }
    final otherNotInvolved =
        widget.mode == 'assessment_other' && _selected == '2';
    // 签名必须先点"确认"上传拿回路径(对齐 uniapp:提交前 this.signArea 就是上传后路径)。
    // 兜底:用户画了但忘点确认 → 直接代上传,减少"提交被拦"的困惑。
    if (!otherNotInvolved) {
      if (_uploadedSignPath.isEmpty) {
        if (_signCtrl.isNotEmpty) {
          try {
            await _uploadSignature();
          } catch (e) {
            _snack('签名上传失败: $e');
            return;
          }
        }
        if (_uploadedSignPath.isEmpty) {
          _snack(
            widget.mode == 'assessment_other'
                ? '请在"签名"区签字并点击确认'
                : '请先签名并点击"确认"',
          );
          return;
        }
      }
      if (widget.mode == 'assessment_other' && _uploadedSignPath2.isEmpty) {
        if (_signCtrl2.isNotEmpty) {
          try {
            await _uploadSignature2();
          } catch (e) {
            _snack('编制人签字上传失败: $e');
            return;
          }
        }
        if (_uploadedSignPath2.isEmpty) {
          _snack('请在"其他安全措施编制人签字"区签字并点击确认');
          return;
        }
      }
    }
    if (widget.mode == 'approve' && _applyStatus.isEmpty) {
      _snack('请选择审批结果');
      return;
    }

    setState(() => _submitting = true);
    try {
      final String signArea = _uploadedSignPath;
      // selected=2 时其他措施编制人签字清空(对齐 uniapp `this.signArea1 = ''`)。
      final String signArea2 = otherNotInvolved ? '' : _uploadedSignPath2;

      final svc = ref.read(ticketServiceProvider);
      final params = <String, dynamic>{
        'id': _itemId,
        'ticketId': _ticketId,
        'signArea': signArea,
      };
      final photoPaths = _photoKey.currentState?.paths ?? const [];
      final photoStr = photoPaths.join(',');

      // selected 与 uniapp 对齐:发送 int(1/2),后端字段是 Integer;
      // 发 String 会导致字段不落库,measure 列表 selected 永远为 null。
      final selectedInt = int.tryParse(_selected);
      switch (widget.mode) {
        case 'confess':
          params['opinion'] = _opinionCtrl.text;
          params['photo'] = photoStr;
          await svc.confessApply(apiPrefix: _config.apiPrefix, data: params);
          break;
        case 'assessment':
          params['selected'] = selectedInt ?? _selected;
          params['aqcs'] = _aqcsCtrl.text;
          await svc.measuresApply(apiPrefix: _config.apiPrefix, data: params);
          break;
        case 'assessment_other':
          params['selected'] = selectedInt ?? _selected;
          final aqcs = _selected == '2' ? '/' : _aqcsCtrl.text;
          params['aqcs'] = '其他安全措施：$aqcs';
          // `text` 对应 uniapp 提交参数名:其他措施编制人签字(qtaqcsbzrArea)。
          params['text'] = signArea2;
          await svc.measuresApply(apiPrefix: _config.apiPrefix, data: params);
          break;
        case 'approve':
          params['opinion'] = _opinionCtrl.text;
          params['applyStatus'] = _applyStatus;
          params['photo'] = photoStr;
          await svc.approveApply(apiPrefix: _config.apiPrefix, data: params);
          break;
        case 'acceptance':
          params['opinion'] = _opinionCtrl.text;
          params['photo'] = photoStr;
          await svc.signTicket(apiPrefix: _config.apiPrefix, data: params);
          break;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('提交成功')),
      );
      // go_router 下用 context.pop 把 true 正确回传给 context.push 的 Future。
      context.pop(true);
    } catch (e) {
      _snack('提交失败: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _forward() async {
    List<Map<String, dynamic>> list = const [];
    try {
      list = await ref
          .read(ticketServiceProvider)
          .getPeopleListForForward(_config.apiPrefix);
    } catch (e) {
      _snack('加载人员失败: $e');
      return;
    }
    if (list.isEmpty) {
      _snack('暂无可转办人员');
      return;
    }
    if (!mounted) return;
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                '选择转办人',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            const Divider(height: 1),
            for (final p in list)
              ListTile(
                title: Text(
                  '${p['xm'] ?? p['realname'] ?? p['name'] ?? p['username'] ?? '(未命名)'}',
                ),
                subtitle: Text('${p['username'] ?? ''}'),
                onTap: () => Navigator.pop(
                  ctx,
                  '${p['id'] ?? p['value'] ?? p['userId'] ?? ''}',
                ),
              ),
          ],
        ),
      ),
    );
    if (picked == null || picked.isEmpty) return;
    try {
      await ref.read(ticketServiceProvider).forwardApprove(
        apiPrefix: _config.apiPrefix,
        data: {'id': _itemId, 'person': picked},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('转办成功')),
      );
      context.pop(true);
    } catch (e) {
      _snack('转办失败: $e');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _card({required List<Widget> children}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      );

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          t,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      );

  Widget _bluebar(String t) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFE7F0FE),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          t,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF1565C0),
            fontStyle: FontStyle.italic,
          ),
        ),
      );

  /// 通用签字面板 —— 对齐 uniapp `<sign>` 组件:
  ///   - 未确认:展示手写画板,带"清除"+"确认"按钮,
  ///     点"确认"立即上传拿路径,随后画板消失换成图片。
  ///   - 已确认:展示签名图,带"重新签字"按钮可重画。
  Widget _signCard({
    required String title,
    required SignatureController ctrl,
    required String uploaded,
    required VoidCallback onReset,
    required Future<void> Function() onConfirm,
  }) {
    final hasUploaded = uploaded.isNotEmpty;
    return _card(
      children: [
        _title(title),
        if (hasUploaded)
          Image.network(
            uploaded.startsWith('http')
                ? uploaded
                : '${AppConfig.host}${AppConfig.staticPath}'
                    '${uploaded.startsWith('/') ? uploaded.substring(1) : uploaded}',
            height: 180,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox(
              height: 180,
              child: Center(child: Text('签名加载失败')),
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
              controller: ctrl,
              height: 180,
              backgroundColor: Colors.white,
            ),
          ),
        if (!_isReadonly) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (hasUploaded)
                TextButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('重新签字'),
                  onPressed: onReset,
                )
              else ...[
                TextButton.icon(
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('清除'),
                  onPressed: () => ctrl.clear(),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _uploadingSign ? null : () => onConfirm(),
                  child: _uploadingSign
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
            ],
          ),
        ],
      ],
    );
  }

  /// 上传画笔内容拿回路径,并切到"已确认"状态。
  Future<void> _confirmSign1() async {
    if (_signCtrl.isEmpty) {
      _snack('请先签名');
      return;
    }
    try {
      final path = await _uploadSignature();
      if (path == null || path.isEmpty) return;
      if (!mounted) return;
      setState(() {
        _uploadedSignPath = path;
        _signCtrl.clear();
      });
    } catch (e) {
      _snack('签名上传失败: $e');
    }
  }

  Future<void> _confirmSign2() async {
    if (_signCtrl2.isEmpty) {
      _snack('请先签名');
      return;
    }
    try {
      final path = await _uploadSignature2();
      if (path == null || path.isEmpty) return;
      if (!mounted) return;
      setState(() {
        _uploadedSignPath2 = path;
        _signCtrl2.clear();
      });
    } catch (e) {
      _snack('签名上传失败: $e');
    }
  }

  Widget _radioInvolvement() {
    // 顺序对齐 uniapp:`不涉及`(2) 在前,`涉及`(1) 在后。
    // 切到"不涉及"时把 aqcs 置 "/",编制人签字清空(对应 changeAQCS)。
    return Row(
      children: [
        Radio<String>(
          value: '2',
          groupValue: _selected,
          onChanged: (v) => setState(() {
            _selected = v ?? '';
            if (widget.mode == 'assessment_other' && _selected == '2') {
              _aqcsCtrl.text = '/';
              _uploadedSignPath2 = '';
              _signCtrl2.clear();
            }
          }),
        ),
        const Text('不涉及'),
        const SizedBox(width: 16),
        Radio<String>(
          value: '1',
          groupValue: _selected,
          onChanged: (v) => setState(() => _selected = v ?? ''),
        ),
        const Text('涉及'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _modeTitles[widget.mode] ?? '签名';
    final initialPhotos = '${_info['photo'] ?? ''}'
        .split(',')
        .where((p) => p.isNotEmpty)
        .toList();
    final needPhoto = widget.mode == 'confess' ||
        widget.mode == 'approve' ||
        widget.mode == 'acceptance';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F7),
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (widget.mode == 'approve' && !_isReadonly)
            TextButton(
              onPressed: _submitting ? null : _forward,
              child: const Text('转办', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [
                if (widget.mode == 'confess')
                  _bluebar(
                    '确认已经传达交底内容,已经向工作负责人和作业人员告知区域风险及预防措施',
                  ),
                if (widget.mode == 'acceptance')
                  _bluebar('本许可证工作执行完毕,现场处于安全、清洁状态'),
                if (widget.mode == 'confess' ||
                    widget.mode == 'approve' ||
                    widget.mode == 'acceptance')
                  _card(
                    children: [
                      _title(
                        widget.mode == 'approve' ? '审批意见' : '意见',
                      ),
                      TextField(
                        controller: _opinionCtrl,
                        readOnly: _isReadonly,
                        minLines: 3,
                        maxLines: 6,
                        decoration: InputDecoration(
                          hintText: widget.mode == 'approve'
                              ? '请输入审批意见'
                              : widget.mode == 'acceptance'
                                  ? '请输入验收意见'
                                  : '请输入交底内容',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                if (widget.mode == 'assessment')
                  _card(
                    children: [
                      _title('安全措施'),
                      Text(
                        _aqcsCtrl.text,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF555555),
                        ),
                      ),
                    ],
                  ),
                if (widget.mode == 'assessment_other')
                  _card(
                    children: [
                      _title('其他安全措施'),
                      // 对齐 uniapp `<u-input v-model="info.aqcs">`:
                      // 没有独立确认按钮,直接随底部"提交"一起生效。
                      TextField(
                        controller: _aqcsCtrl,
                        readOnly: _isReadonly,
                        minLines: 3,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          hintText: '请输入安全措施',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                if ((widget.mode == 'assessment' ||
                        widget.mode == 'assessment_other') &&
                    !_isReadonly)
                  _card(
                    children: [
                      _title('是否涉及'),
                      _radioInvolvement(),
                    ],
                  ),
                if (widget.mode == 'approve')
                  _card(
                    children: [
                      _title('审批结果'),
                      if (_isReadonly)
                        Text(
                          _applyStatusOptions
                              .firstWhere(
                                (o) => '${o['value']}' == _applyStatus,
                                orElse: () => {'title': _applyStatus},
                              )['title']
                              .toString(),
                          style: const TextStyle(fontSize: 14),
                        )
                      else
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final o in _applyStatusOptions)
                              ChoiceChip(
                                label: Text(
                                  '${o['title'] ?? o['text'] ?? ''}',
                                ),
                                selected:
                                    _applyStatus == '${o['value'] ?? ''}',
                                onSelected: (v) => setState(
                                  () => _applyStatus = '${o['value'] ?? ''}',
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                // assessment_other 模式:
                //   - selected == '1': 依次展示 `其他安全措施编制人签字` + `签名`(作业人)
                //   - selected == '2': 全部隐藏(对齐 uniapp v-if="selected == 1")
                // 其他模式:单个签名区。
                if (widget.mode == 'assessment_other') ...[
                  if (_selected == '1') ...[
                    _signCard(
                      title: '其他安全措施编制人签字',
                      ctrl: _signCtrl2,
                      uploaded: _uploadedSignPath2,
                      onReset: () {
                        _signCtrl2.clear();
                        setState(() => _uploadedSignPath2 = '');
                      },
                      onConfirm: _confirmSign2,
                    ),
                    _signCard(
                      title: '签名',
                      ctrl: _signCtrl,
                      uploaded: _uploadedSignPath,
                      onReset: () {
                        _signCtrl.clear();
                        setState(() => _uploadedSignPath = '');
                      },
                      onConfirm: _confirmSign1,
                    ),
                  ],
                ] else
                  _signCard(
                    title: '签名',
                    ctrl: _signCtrl,
                    uploaded: _uploadedSignPath,
                    onReset: () {
                      _signCtrl.clear();
                      setState(() => _uploadedSignPath = '');
                    },
                    onConfirm: _confirmSign1,
                  ),
                if (needPhoto)
                  _card(
                    children: [
                      _title('现场照片'),
                      ImageUpload(
                        key: _photoKey,
                        initial: initialPhotos,
                        disabled: _isReadonly,
                        maxCount: 9,
                      ),
                    ],
                  ),
                const SizedBox(height: 80),
              ],
            ),
          ),
          if (!_isReadonly)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(12),
                color: Colors.white,
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed:
                        _submitting || _uploadingSign ? null : _submit,
                    child: _submitting || _uploadingSign
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('提交'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
