import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/trouble_service.dart';
import '../../widgets/detail_widgets.dart';
import '../../widgets/image_upload.dart';

class TaskReportPage extends ConsumerStatefulWidget {
  const TaskReportPage({
    super.key,
    required this.moduleType,
    required this.id,
  });
  final String moduleType;
  final String id;

  @override
  ConsumerState<TaskReportPage> createState() => _TaskReportPageState();
}

class _TaskReportPageState extends ConsumerState<TaskReportPage> {
  final _remark = TextEditingController();
  final _imgKey = GlobalKey<ImageUploadState>();
  DateTime _time = DateTime.now();
  bool _submitting = false;

  @override
  void dispose() {
    _remark.dispose();
    super.dispose();
  }

  String _formatTime(DateTime t) =>
      '${t.year}-${_pad(t.month)}-${_pad(t.day)} '
      '${_pad(t.hour)}:${_pad(t.minute)}:${_pad(t.second)}';
  String _pad(int i) => i.toString().padLeft(2, '0');

  Future<void> _pickTime() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _time,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d == null) return;
    if (!mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_time),
    );
    if (t == null) return;
    setState(() {
      _time = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    });
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final paths = _imgKey.currentState?.paths ?? const [];
      await ref.read(troubleServiceProvider).checkReport({
        'sfyyc': 0,
        'fxsj': _formatTime(_time),
        'yhbz': _remark.text,
        'recordId': widget.id,
        'taskType': widget.moduleType == 'bbzrz' ? 1 : 0,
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
      appBar: AppBar(title: const Text('隐患上报'), centerTitle: true),
      body: ListView(
        children: [
          const SectionTitle('发现时间'),
          InkWell(
            onTap: _pickTime,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _formatTime(_time),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  const Icon(Icons.calendar_today, size: 18),
                ],
              ),
            ),
          ),
          const SectionTitle('隐患备注'),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _remark,
              maxLines: 5,
              minLines: 3,
              decoration: const InputDecoration(
                hintText: '请输入隐患备注',
                border: OutlineInputBorder(),
                isDense: true,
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
