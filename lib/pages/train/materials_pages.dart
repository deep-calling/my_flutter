import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/train_service.dart';
import '../../widgets/detail_widgets.dart';

/// /train/materials — 学习资料列表(含筛选)
class TrainMaterialsPage extends ConsumerStatefulWidget {
  const TrainMaterialsPage({super.key});

  @override
  ConsumerState<TrainMaterialsPage> createState() =>
      _TrainMaterialsPageState();
}

class _TrainMaterialsPageState extends ConsumerState<TrainMaterialsPage> {
  int _pageNo = 1;
  final int _pageSize = 10;
  final List<Map<String, dynamic>> _records = [];
  LoadMoreStatus _status = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();

  String _fileType = '';
  String _type = '';
  List<Map<String, dynamic>> _fileTypeDict = [];
  List<Map<String, dynamic>> _typeDict = [];

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    _init();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final s = ref.read(trainServiceProvider);
    try {
      _fileTypeDict = await s.fileTypeDict();
    } catch (_) {}
    try {
      _typeDict = await s.typeDict();
    } catch (_) {}
    if (mounted) setState(() {});
    _load(reset: true);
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
      final res = await ref.read(trainServiceProvider).onlineLearningList(
            fileType: _fileType,
            type: _type,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('学习资料'), centerTitle: true),
      body: Column(
        children: [
          if (_fileTypeDict.isNotEmpty || _typeDict.isNotEmpty)
            Container(
              color: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  if (_fileTypeDict.isNotEmpty)
                    Expanded(
                      child: _DictDropdown(
                        hint: '所属类别',
                        items: _fileTypeDict,
                        value: _fileType,
                        onChanged: (v) {
                          setState(() => _fileType = v);
                          _load(reset: true);
                        },
                      ),
                    ),
                  if (_fileTypeDict.isNotEmpty && _typeDict.isNotEmpty)
                    const SizedBox(width: 8),
                  if (_typeDict.isNotEmpty)
                    Expanded(
                      child: _DictDropdown(
                        hint: '文件类型',
                        items: _typeDict,
                        value: _type,
                        onChanged: (v) {
                          setState(() => _type = v);
                          _load(reset: true);
                        },
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: _records.isEmpty && _status == LoadMoreStatus.nomore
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
                        final item = _records[i];
                        return _MaterialCard(
                          item: item,
                          onTap: () {
                            final id = item['id']?.toString() ?? '';
                            context.push('/train/learn/detail?id=$id');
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

class _DictDropdown extends StatelessWidget {
  const _DictDropdown({
    required this.hint,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  final String hint;
  final List<Map<String, dynamic>> items;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F4),
        borderRadius: BorderRadius.circular(6),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          hint: Text(hint, style: const TextStyle(fontSize: 13)),
          value: value.isEmpty ? null : value,
          items: [
            const DropdownMenuItem(value: '', child: Text('全部')),
            for (final it in items)
              DropdownMenuItem(
                value: '${it['value'] ?? ''}',
                child: Text(
                  '${it['text'] ?? it['title'] ?? ''}',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
          ],
          onChanged: (v) => onChanged(v ?? ''),
        ),
      ),
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({required this.item, required this.onTap});
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final flag = item['flag']?.toString() ?? '0';
    final text = flag == '1' ? '已学习' : '未学习';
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${item['zlbt'] ?? ''}',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(text),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '类别:${item['sslb_dictText'] ?? '-'}  |  类型:${item['wjlx_dictText'] ?? '-'}',
              style:
                  const TextStyle(fontSize: 13, color: Color(0xFF666666)),
            ),
            const SizedBox(height: 4),
            Text(
              '${item['jcjj'] ?? '暂无简介'}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 12, color: Color(0xFF999999)),
            ),
          ],
        ),
      ),
    );
  }
}

/// /train/learn/detail — 学习详情(旧版,含学习时长计时)
class TrainLearnDetailPage extends ConsumerStatefulWidget {
  const TrainLearnDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<TrainLearnDetailPage> createState() =>
      _TrainLearnDetailPageState();
}

class _TrainLearnDetailPageState extends ConsumerState<TrainLearnDetailPage> {
  Map<String, dynamic>? _info;
  List<Map<String, dynamic>> _files = [];
  String _previewBase = '/preview/onlinePreview';
  Map<String, dynamic>? _selectedFile;

  int _studySec = 0;
  bool _running = false;
  Timer? _timer;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final res = await ref
          .read(trainServiceProvider)
          .onlineLearningList(pageNo: 1, pageSize: 100);
      final list = (res['records'] as List?) ?? const [];
      Map<String, dynamic>? found;
      for (final e in list) {
        if (e is Map && e['id']?.toString() == widget.id) {
          found = e.cast<String, dynamic>();
          break;
        }
      }
      _info = found ?? {};
      final rawFiles = (_info?['files'] as List?) ?? const [];
      _files = rawFiles
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      if (_files.isEmpty) {
        final url = _info?['url']?.toString() ?? '';
        if (url.isNotEmpty) {
          _files = [
            {'name': _info?['zlbt']?.toString() ?? '文件', 'path': url}
          ];
        }
      }
      final base = _info?['url']?.toString() ?? '';
      _previewBase = base.isEmpty ? '/preview/onlinePreview' : base;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('加载失败: $e')));
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  void _toggleTimer() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
    } else {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _studySec++);
      });
      setState(() => _running = true);
    }
  }

  Future<void> _save() async {
    if (_studySec <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请先开始学习')));
      return;
    }
    _timer?.cancel();
    setState(() => _running = false);
    try {
      await ref.read(trainServiceProvider).submitLearningRecord(
            materialId: widget.id,
            xs: _studySec,
            zl: _selectedFile?['path']?.toString(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('学习记录已保存')));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('保存失败: $e')));
    }
  }

  String _fmt(int s) {
    final m = s ~/ 60;
    final r = s % 60;
    return '$m分$r秒';
  }

  @override
  Widget build(BuildContext context) {
    final info = _info ?? const {};
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('学习详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(title: '资料信息', rows: [
                  ReadonlyRow('资料标题', '${info['zlbt'] ?? ''}'),
                  ReadonlyRow('类别', '${info['sslb_dictText'] ?? ''}'),
                  ReadonlyRow('简介', '${info['jcjj'] ?? '暂无'}'),
                ]),
                const SectionTitle('文件列表'),
                Container(
                  color: Colors.white,
                  child: Column(
                    children: [
                      for (final f in _files)
                        ListTile(
                          leading: const Icon(Icons.description,
                              color: Color(0xFF2979FF)),
                          title: Text('${f['name'] ?? f['text'] ?? '文件'}',
                              style: const TextStyle(fontSize: 14)),
                          trailing: const Icon(Icons.open_in_new,
                              size: 18, color: Color(0xFF999999)),
                          onTap: () {
                            _selectedFile = f;
                            final path = f['path']?.toString() ?? '';
                            final name = f['name']?.toString() ??
                                f['text']?.toString() ??
                                '文件';
                            final q = Uri(queryParameters: {
                              'path': path,
                              'title': name,
                              'base': _previewBase,
                            }).query;
                            context.push('/train/file_viewer?$q');
                          },
                        ),
                      if (_files.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(14),
                          child: Text('无文件',
                              style: TextStyle(color: Color(0xFF999999))),
                        ),
                    ],
                  ),
                ),
                Container(
                  color: Colors.white,
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('学习时长:${_fmt(_studySec)}',
                          style: const TextStyle(fontSize: 14)),
                      ElevatedButton(
                        onPressed: _toggleTimer,
                        child: Text(_running ? '暂停学习' : '开始学习'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: _save,
              child: const Text('保存学习记录'),
            ),
          ),
        ),
      ),
    );
  }
}
