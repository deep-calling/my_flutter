import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/train_service.dart';
import '../../widgets/detail_widgets.dart';

/// /train/online — 新版线上培训列表
class TrainOnlinePage extends ConsumerStatefulWidget {
  const TrainOnlinePage({super.key});

  @override
  ConsumerState<TrainOnlinePage> createState() => _TrainOnlinePageState();
}

class _TrainOnlinePageState extends ConsumerState<TrainOnlinePage> {
  int _pageNo = 1;
  final int _pageSize = 10;
  final List<Map<String, dynamic>> _records = [];
  LoadMoreStatus _status = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    _sc.dispose();
    _searchCtrl.dispose();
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
      final res = await ref.read(trainServiceProvider).learnListNew(
            jhmc: _keyword,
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
      appBar: AppBar(title: const Text('线上培训'), centerTitle: true),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: SizedBox(
              height: 38,
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) {
                  _keyword = _searchCtrl.text.trim();
                  _load(reset: true);
                },
                decoration: InputDecoration(
                  hintText: '搜索培训名称',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xFFF2F2F4),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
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
                        return GestureDetector(
                          onTap: () {
                            final id = item['id']?.toString() ?? '';
                            context.push(
                                '/train/learn_new/detail?id=$id');
                          },
                          child: Container(
                            margin:
                                const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item['jhmc'] ?? ''}',
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '培训资料:${item['fjzl'] ?? '-'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF666666)),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '规定时长:${item['gdsc'] ?? 0} 分钟',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF999999)),
                                ),
                              ],
                            ),
                          ),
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

/// /train/learn_new/detail — 新版学习详情(倒计时模式)
class TrainLearnNewDetailPage extends ConsumerStatefulWidget {
  const TrainLearnNewDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<TrainLearnNewDetailPage> createState() =>
      _TrainLearnNewDetailPageState();
}

class _TrainLearnNewDetailPageState
    extends ConsumerState<TrainLearnNewDetailPage> {
  Map<String, dynamic>? _info;
  int _remaining = 0;
  int _startStatus = 0; // 0=未开始, 1=学习中, 2=暂停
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
      final d = await ref
          .read(trainServiceProvider)
          .queryLearnRecord(widget.id);
      _info = d;
      final gdsc = int.tryParse('${d['gdsc'] ?? 0}') ?? 0;
      final yxxsc = int.tryParse('${d['yxxsc'] ?? 0}') ?? 0;
      _remaining = (gdsc * 60 - yxxsc).clamp(0, 1 << 31);
      // 有历史进度则自动开始
      if (yxxsc > 0 && _remaining > 0) {
        _startTimer();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('加载失败: $e')));
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  void _startTimer() {
    _startStatus = 1;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_remaining > 0) {
          _remaining--;
        }
        if (_remaining <= 0) {
          _timer?.cancel();
          _startStatus = 0;
        }
      });
    });
  }

  void _toggle() {
    if (_remaining <= 0) return;
    if (_startStatus == 0) {
      setState(() => _startTimer());
    } else if (_startStatus == 1) {
      _timer?.cancel();
      setState(() => _startStatus = 2);
    } else {
      setState(() => _startTimer());
    }
  }

  String _fmt(int s) {
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final r = s % 60;
    String two(int n) => n < 10 ? '0$n' : '$n';
    return '${two(h)}:${two(m)}:${two(r)}';
  }

  Future<void> _tempSave() async {
    _timer?.cancel();
    setState(() => _startStatus = 2);
    try {
      await ref.read(trainServiceProvider).tempSaveLearnRecord({
        'id': widget.id,
        'yxxsc': _remaining,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已暂存')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('暂存失败: $e')));
    }
  }

  Future<void> _save() async {
    _timer?.cancel();
    if (_remaining > 0) {
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('提示'),
          content: const Text('规定的学时未完成,无法保存。'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('确定')),
          ],
        ),
      );
      return;
    }
    try {
      await ref
          .read(trainServiceProvider)
          .saveLearnRecord(_info ?? {});
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('保存成功')));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('保存失败: $e')));
    }
  }

  List<Widget> _buildFileList() {
    final pxzl = _info?['pxzl']?.toString() ?? '';
    if (pxzl.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.all(14),
          child: Text('无资料', style: TextStyle(color: Color(0xFF999999))),
        )
      ];
    }
    final paths = pxzl
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return [
      for (final fp in paths)
        ListTile(
          leading: const Icon(Icons.description, color: Color(0xFF2979FF)),
          title: Text(
            fp.replaceFirst('temp/', '').split('/').last,
            style: const TextStyle(fontSize: 14),
          ),
          trailing: const Icon(Icons.open_in_new,
              size: 18, color: Color(0xFF999999)),
          onTap: () {
            final name = fp.replaceFirst('temp/', '').split('/').last;
            final q = Uri(queryParameters: {'path': fp, 'title': name}).query;
            context.push('/train/file_viewer?$q');
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final info = _info ?? const {};
    String btnText = '开始学习';
    if (_remaining <= 0) {
      btnText = '学习完成';
    } else if (_startStatus == 1) {
      btnText = '暂停学习';
    } else if (_startStatus == 2) {
      btnText = '继续学习';
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('学习详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(20),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      const Text('剩余学习时间',
                          style: TextStyle(
                              fontSize: 14, color: Color(0xFF666666))),
                      const SizedBox(height: 8),
                      Text(_fmt(_remaining),
                          style: const TextStyle(
                              fontSize: 32, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _remaining > 0 ? _toggle : null,
                        child: Text(btnText),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                DetailSection(title: '培训信息', rows: [
                  ReadonlyRow('培训名称',
                      '${info['jhmc'] ?? info['pxjhmc'] ?? ''}'),
                  ReadonlyRow('规定时长', '${info['gdsc'] ?? 0} 分钟'),
                ]),
                const SectionTitle('培训资料'),
                Container(
                  color: Colors.white,
                  child: Column(children: _buildFileList()),
                ),
                const SizedBox(height: 20),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _tempSave,
                  child: const Text('暂存'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _save,
                  child: const Text('保存'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
