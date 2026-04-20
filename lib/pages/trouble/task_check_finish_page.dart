import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/trouble_service.dart';
import '../../widgets/detail_widgets.dart';
import '../../widgets/image_upload.dart';

class TaskCheckFinishPage extends ConsumerStatefulWidget {
  const TaskCheckFinishPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<TaskCheckFinishPage> createState() =>
      _TaskCheckFinishPageState();
}

class _TaskCheckFinishPageState
    extends ConsumerState<TaskCheckFinishPage> {
  final _desc = TextEditingController();
  final _imgKey = GlobalKey<ImageUploadState>();
  List<Map<String, dynamic>> _dict = [];
  String? _jcjlValue;
  String _jcjlLabel = '';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadDict();
  }

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  Future<void> _loadDict() async {
    try {
      final items =
          await ref.read(troubleServiceProvider).dangerDict('check_result');
      if (!mounted) return;
      setState(() => _dict = items);
    } catch (_) {}
  }

  void _pickDict() {
    if (_dict.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final item in _dict)
              ListTile(
                title:
                    Text('${item['text'] ?? item['xm'] ?? ''}'),
                onTap: () {
                  setState(() {
                    _jcjlValue = item['value']?.toString() ??
                        item['id']?.toString();
                    _jcjlLabel =
                        (item['text'] ?? item['xm'] ?? '').toString();
                  });
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_desc.text.trim().isEmpty) {
      _toast('请输入隐患排查记录描述');
      return;
    }
    if (_jcjlValue == null || _jcjlValue!.isEmpty) {
      _toast('请选择检查结论');
      return;
    }
    setState(() => _submitting = true);
    try {
      final paths = _imgKey.currentState?.paths ?? const [];
      await ref.read(troubleServiceProvider).checkFinish({
        'id': widget.id,
        'jcjl': _jcjlValue,
        'yhpcjlms': _desc.text.trim(),
        if (paths.isNotEmpty) 'xczp': paths.join(','),
      });
      if (!mounted) return;
      _toast('提交成功');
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
      appBar: AppBar(title: const Text('检查结论'), centerTitle: true),
      body: ListView(
        children: [
          const SectionTitle('隐患排查记录描述'),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _desc,
              maxLines: 5,
              minLines: 3,
              decoration: const InputDecoration(
                hintText: '请输入隐患排查记录描述',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SectionTitle('检查结论'),
          InkWell(
            onTap: _pickDict,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _jcjlLabel.isEmpty ? '请选择' : _jcjlLabel,
                      style: TextStyle(
                        fontSize: 14,
                        color: _jcjlLabel.isEmpty
                            ? const Color(0xFF999999)
                            : const Color(0xFF333333),
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, color: Color(0xFF999999)),
                ],
              ),
            ),
          ),
          const SectionTitle('现场照片'),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: ImageUpload(key: _imgKey),
          ),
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
}
