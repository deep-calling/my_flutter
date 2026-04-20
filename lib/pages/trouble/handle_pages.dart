import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/trouble_service.dart';
import '../../widgets/detail_widgets.dart';
import '../../widgets/image_upload.dart';

class HandleListPage extends ConsumerStatefulWidget {
  const HandleListPage({super.key, required this.moduleType});
  final String moduleType;

  @override
  ConsumerState<HandleListPage> createState() => _HandleListPageState();
}

class _HandleListPageState extends ConsumerState<HandleListPage> {
  final List<Map<String, dynamic>> _records = [];
  int _pageNo = 1;
  final int _pageSize = 10;
  LoadMoreStatus _status = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();

  bool get _isBbzrz => widget.moduleType == 'bbzrz';
  String get _pathPrefix => _isBbzrz ? '/troublebbzrz' : '/trouble';

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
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

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _records.clear();
        _pageNo = 1;
        _status = LoadMoreStatus.loading;
      });
    }
    try {
      final res = await ref.read(troubleServiceProvider).snapshotList(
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

  Future<void> _showAddSheet() async {
    final remarkCtl = TextEditingController();
    final imgKey = GlobalKey<ImageUploadState>();
    final now = DateTime.now();
    String pad(int v) => v.toString().padLeft(2, '0');
    final nowStr = '${now.year}-${pad(now.month)}-${pad(now.day)} '
        '${pad(now.hour)}:${pad(now.minute)}:${pad(now.second)}';

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text('新增',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w500)),
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Text('* 发现时间',
                  style: TextStyle(
                      fontSize: 13, color: Color(0xFF666666))),
              const SizedBox(width: 12),
              Text(nowStr, style: const TextStyle(fontSize: 14)),
            ]),
            const SizedBox(height: 16),
            const Text('* 隐患备注',
                style: TextStyle(fontSize: 13, color: Color(0xFF666666))),
            TextField(
              controller: remarkCtl,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: '请输入隐患备注',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            const Text('现场照片',
                style: TextStyle(fontSize: 13, color: Color(0xFF666666))),
            const SizedBox(height: 8),
            ImageUpload(key: imgKey),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (remarkCtl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('请输入隐患备注')));
                    return;
                  }
                  try {
                    final paths = imgKey.currentState?.paths ?? const [];
                    await ref.read(troubleServiceProvider).addSnapshot({
                      'fxsj': nowStr,
                      'yhbz': remarkCtl.text.trim(),
                      'taskType': _isBbzrz ? 1 : 0,
                      if (paths.isNotEmpty) 'xczp': paths.join(','),
                    });
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('上报失败: $e')));
                    }
                  }
                },
                child: const Text('新增'),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    remarkCtl.dispose();
    if (ok == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('添加成功')));
      _load(reset: true);
    }
  }

  void _goDetail(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    context.push('$_pathPrefix/handle/detail?id=$id');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(
        title: Text(_isBbzrz ? '包保隐患上报' : '隐患上报'),
        centerTitle: true,
        actions: [
          IconButton(
              onPressed: _showAddSheet, icon: const Icon(Icons.add)),
        ],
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
                  return _HandleCard(
                    item: _records[i],
                    onTap: () => _goDetail(_records[i]),
                  );
                },
              ),
            ),
    );
  }
}

class _HandleCard extends StatelessWidget {
  const _HandleCard({required this.item, required this.onTap});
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
            _row('发现时间', item['fxsj']?.toString() ?? ''),
            Row(
              children: [
                Expanded(
                  child: _row('隐患状态',
                      item['yhzt_dictText']?.toString() ?? ''),
                ),
                Expanded(
                  child: _row('隐患来源',
                      item['yhly_dictText']?.toString() ?? ''),
                ),
              ],
            ),
            _row('隐患备注', item['yhbz']?.toString() ?? ''),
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
                  fontSize: 14, color: Color(0xFF333333))),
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

class HandleDetailPage extends ConsumerStatefulWidget {
  const HandleDetailPage({
    super.key,
    required this.moduleType,
    required this.id,
  });
  final String moduleType;
  final String id;

  @override
  ConsumerState<HandleDetailPage> createState() => _HandleDetailPageState();
}

class _HandleDetailPageState extends ConsumerState<HandleDetailPage> {
  Map<String, dynamic> _info = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d =
          await ref.read(troubleServiceProvider).snapshotDetail(widget.id);
      if (!mounted) return;
      setState(() {
        _info = d;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('加载失败: $e')));
    }
  }

  String _s(String k) => _info[k]?.toString() ?? '';

  List<String> _photos() {
    final raw = _info['xczp']?.toString() ?? '';
    return raw.split(',').where((e) => e.trim().isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isBbzrz = widget.moduleType == 'bbzrz';
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(
        title: Text(isBbzrz ? '包保上报详情' : '隐患上报详情'),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(
                  title: '基本信息',
                  rows: [
                    ReadonlyRow('发现时间', _s('fxsj')),
                    ReadonlyRow('上报人', _s('sbr_dictText')),
                    ReadonlyRow('隐患备注',
                        _s('yhzt_dictText').isNotEmpty
                            ? _s('yhzt_dictText')
                            : _s('yhbz')),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                            bottom:
                                BorderSide(color: Color(0xFFF0F0F0))),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(
                            width: 130,
                            child: Text('现场照片',
                                style: TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF333333))),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ImageGalleryReadonly(paths: _photos()),
                          ),
                        ],
                      ),
                    ),
                    ReadonlyRow('处理意见', _s('clyj')),
                    ReadonlyRow('隐患来源', _s('yhly_dictText')),
                  ],
                ),
              ],
            ),
    );
  }
}
