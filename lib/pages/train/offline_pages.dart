import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/train_service.dart';
import '../../widgets/detail_widgets.dart';

/// /train/offline — 线下培训列表(待签到 / 已完成)
class TrainOfflinePage extends ConsumerStatefulWidget {
  const TrainOfflinePage({super.key});

  @override
  ConsumerState<TrainOfflinePage> createState() => _TrainOfflinePageState();
}

class _TrainOfflinePageState extends ConsumerState<TrainOfflinePage> {
  static const _tabs = [('待签到', '1'), ('已完成', '2')];

  int _tab = 0;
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
      final res = await ref.read(trainServiceProvider).offlineList(
            type: _tabs[_tab].$2,
            name: _keyword,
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

  void _switchTab(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    _load(reset: true);
  }

  void _onSearch() {
    _keyword = _searchCtrl.text.trim();
    _load(reset: true);
  }

  void _goDetail(Map<String, dynamic> item) {
    final id = item['trainingId']?.toString() ?? '';
    final sign = item['sign']?.toString() ?? '';
    context.push('/train/offline/detail?id=$id&sign=$sign');
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('线下培训'), centerTitle: true),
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
                onSubmitted: (_) => _onSearch(),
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
          Container(
            color: Colors.white,
            child: Row(
              children: [
                for (int i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => _switchTab(i),
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color:
                                  _tab == i ? primary : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          _tabs[i].$1,
                          style: TextStyle(
                            fontSize: 14,
                            color: _tab == i
                                ? primary
                                : const Color(0xFF333333),
                            fontWeight: _tab == i
                                ? FontWeight.w500
                                : FontWeight.normal,
                          ),
                        ),
                      ),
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
                        return _OfflineCard(
                          item: _records[i],
                          onTap: () => _goDetail(_records[i]),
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

class _OfflineCard extends StatelessWidget {
  const _OfflineCard({required this.item, required this.onTap});
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sign = item['sign']?.toString() ?? '';
    final signText = sign == '1' ? '未签到' : '已签到';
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
                    '${item['name'] ?? ''}',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(signText),
              ],
            ),
            const SizedBox(height: 8),
            _row('培训日期', item['trainingDate']?.toString() ?? ''),
            _row('学时', item['classHours']?.toString() ?? ''),
            _row('地点', item['place']?.toString() ?? ''),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label:',
              style:
                  const TextStyle(fontSize: 13, color: Color(0xFF333333))),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value.isEmpty ? '--' : value,
              style:
                  const TextStyle(fontSize: 13, color: Color(0xFF666666)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// /train/offline/detail — 培训详情 + 签到
class TrainOfflineDetailPage extends ConsumerStatefulWidget {
  const TrainOfflineDetailPage({
    super.key,
    required this.trainingId,
    required this.sign,
  });

  final String trainingId;
  final String sign;

  @override
  ConsumerState<TrainOfflineDetailPage> createState() =>
      _TrainOfflineDetailPageState();
}

class _TrainOfflineDetailPageState
    extends ConsumerState<TrainOfflineDetailPage> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _signing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await ref
          .read(trainServiceProvider)
          .trainingDetail(widget.trainingId);
      if (!mounted) return;
      setState(() {
        _data = d;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('加载失败: $e')));
    }
  }

  Future<void> _sign() async {
    if (_signing) return;
    setState(() => _signing = true);
    try {
      await ref.read(trainServiceProvider).signTraining(widget.trainingId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('签到成功')));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _signing = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('签到失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data ?? const {};
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('培训详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(title: '培训信息', rows: [
                  ReadonlyRow('培训名称', '${d['pxmc'] ?? ''}'),
                  ReadonlyRow('培训学时', '${d['pxxs'] ?? ''}'),
                  ReadonlyRow('培训日期', '${d['pxrq'] ?? ''}'),
                  ReadonlyRow('培训单位', '${d['pxdw'] ?? ''}'),
                  ReadonlyRow('培训讲师', '${d['pxjs'] ?? ''}'),
                  ReadonlyRow('及格分数', '${d['jgfs'] ?? ''}'),
                  ReadonlyRow('培训地点', '${d['pxdd'] ?? ''}'),
                  ReadonlyRow('考核单位', '${d['khdw'] ?? ''}'),
                  ReadonlyRow('培训费用', '${d['pxfy'] ?? ''}'),
                ]),
                DetailSection(title: '培训简介', rows: [
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(14),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${d['pxjj'] ?? '暂无'}',
                      style:
                          const TextStyle(fontSize: 14, color: Color(0xFF666666)),
                    ),
                  ),
                ]),
                const SizedBox(height: 20),
              ],
            ),
      bottomNavigationBar: widget.sign == '1'
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: _signing ? null : _sign,
                    child: Text(_signing ? '签到中…' : '签到'),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
