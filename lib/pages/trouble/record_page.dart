import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/trouble_service.dart';
import '../../widgets/detail_widgets.dart';

class RecordPage extends ConsumerStatefulWidget {
  const RecordPage({super.key, required this.moduleType});
  final String moduleType;

  @override
  ConsumerState<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends ConsumerState<RecordPage> {
  final List<Map<String, dynamic>> _records = [];
  int _pageNo = 1;
  final int _pageSize = 10;
  LoadMoreStatus _status = LoadMoreStatus.loading;
  List<Map<String, dynamic>> _dict = [];
  final ScrollController _sc = ScrollController();

  bool get _isBbzrz => widget.moduleType == 'bbzrz';

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    _loadDict();
    _load(reset: true);
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_sc.position.pixels > _sc.position.maxScrollExtent - 80 &&
        _status == LoadMoreStatus.loadmore) {
      _pageNo++;
      _load();
    }
  }

  Future<void> _loadDict() async {
    try {
      final items =
          await ref.read(troubleServiceProvider).dangerDict('check_result');
      if (!mounted) return;
      setState(() => _dict = items);
    } catch (_) {}
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _records.clear();
        _pageNo = 1;
        _status = LoadMoreStatus.loading;
      });
    }
    try {
      final res = await ref.read(troubleServiceProvider).checkRecordList(
            moduleType: widget.moduleType,
            pageNo: _pageNo,
            pageSize: _pageSize,
          );
      final list = (res['records'] as List?) ?? const [];
      final mapped = list
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      if (!mounted) return;
      setState(() {
        _records.addAll(mapped);
        _status = mapped.length < _pageSize
            ? LoadMoreStatus.nomore
            : LoadMoreStatus.loadmore;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = LoadMoreStatus.nomore);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('加载失败: $e')));
    }
  }

  String _now() {
    final t = DateTime.now();
    String pad(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${pad(t.month)}-${pad(t.day)} '
        '${pad(t.hour)}:${pad(t.minute)}:${pad(t.second)}';
  }

  Future<void> _showEditDialog(Map<String, dynamic> item) async {
    final formData = Map<String, dynamic>.of(item);
    final descCtl =
        TextEditingController(text: item['checkRecordDesc']?.toString() ?? '');
    String? statusVal = item['checkStatus']?.toString();
    String statusLabel =
        item['checkStatus_dictText']?.toString() ?? '';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setS) => AlertDialog(
          title: const Text('检查'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('隐患排查任务名称',
                      style:
                          TextStyle(fontSize: 13, color: Color(0xFF666666))),
                  Text(
                      item['checkTaskId_dictText']?.toString() ??
                          item['taskName']?.toString() ??
                          '--',
                      style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 8),
                  const Text('排查时间',
                      style:
                          TextStyle(fontSize: 13, color: Color(0xFF666666))),
                  Text(item['checkTime']?.toString() ?? '--',
                      style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 12),
                  const Text('排查结果',
                      style:
                          TextStyle(fontSize: 13, color: Color(0xFF666666))),
                  InkWell(
                    onTap: () async {
                      final picked =
                          await showModalBottomSheet<Map<String, dynamic>>(
                        context: ctx2,
                        builder: (c2) => SafeArea(
                          child: ListView(
                            shrinkWrap: true,
                            children: [
                              for (final d in _dict)
                                ListTile(
                                  title: Text(
                                      '${d['text'] ?? d['xm'] ?? ''}'),
                                  onTap: () => Navigator.pop(c2, d),
                                ),
                            ],
                          ),
                        ),
                      );
                      if (picked != null) {
                        setS(() {
                          statusVal = picked['value']?.toString() ??
                              picked['id']?.toString();
                          statusLabel = (picked['text'] ??
                                  picked['xm'] ??
                                  '')
                              .toString();
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: const BoxDecoration(
                        border: Border(
                            bottom:
                                BorderSide(color: Color(0xFFEEEEEE))),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              statusLabel.isEmpty ? '请选择' : statusLabel,
                              style: TextStyle(
                                fontSize: 14,
                                color: statusLabel.isEmpty
                                    ? const Color(0xFF999999)
                                    : const Color(0xFF333333),
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down,
                              color: Color(0xFF999999)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('隐患排查记录描述',
                      style:
                          TextStyle(fontSize: 13, color: Color(0xFF666666))),
                  TextField(
                    controller: descCtl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: '请输入',
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx2, false),
                child: const Text('取消')),
            ElevatedButton(
              onPressed: () async {
                if (statusVal == null || statusVal!.isEmpty) {
                  ScaffoldMessenger.of(ctx2).showSnackBar(
                      const SnackBar(content: Text('请选择排查结果')));
                  return;
                }
                formData['checkTime'] = _now();
                formData['checkRecordDesc'] = descCtl.text;
                formData['checkStatus'] = statusVal;
                formData['checkStatusName'] = statusLabel;
                try {
                  await ref
                      .read(troubleServiceProvider)
                      .updateCheckRecord(formData);
                  if (ctx2.mounted) Navigator.pop(ctx2, true);
                } catch (e) {
                  if (ctx2.mounted) {
                    ScaffoldMessenger.of(ctx2).showSnackBar(
                        SnackBar(content: Text('保存失败: $e')));
                  }
                }
              },
              child: const Text('提交'),
            ),
          ],
        ),
      ),
    );
    descCtl.dispose();
    if (ok == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('添加成功')));
      _load(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(
        title: Text(_isBbzrz ? '包保排查记录' : '隐患排查记录'),
        centerTitle: true,
      ),
      body: _records.isEmpty && _status == LoadMoreStatus.nomore
          ? const EmptyView()
          : RefreshIndicator(
              onRefresh: () => _load(reset: true),
              child: ListView.builder(
                controller: _sc,
                padding: const EdgeInsets.only(top: 10, bottom: 10),
                itemCount: _records.length + 1,
                itemBuilder: (ctx, i) {
                  if (i == _records.length) {
                    return LoadMoreFooter(status: _status);
                  }
                  return _RecordCard(
                    item: _records[i],
                    onTap: () => _showEditDialog(_records[i]),
                  );
                },
              ),
            ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.item, required this.onTap});
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row('隐患排查任务名称',
                item['checkTaskId_dictText']?.toString() ??
                    item['taskName']?.toString() ??
                    ''),
            _row('排查时间', item['checkTime']?.toString() ?? ''),
            _row('排查结果',
                item['checkStatus_dictText']?.toString() ??
                    item['checkStatusName']?.toString() ??
                    ''),
            _row('隐患排查记录描述',
                item['checkRecordDesc']?.toString() ?? ''),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label:',
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF333333),
              )),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value.isEmpty ? '--' : value,
              style:
                  const TextStyle(fontSize: 14, color: Color(0xFF666666)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
