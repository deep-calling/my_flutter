import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/train_service.dart';
import '../../widgets/detail_widgets.dart';

/// /train/test — 在线考试(待处理 / 已完成)
class TrainTestPage extends ConsumerStatefulWidget {
  const TrainTestPage({super.key});

  @override
  ConsumerState<TrainTestPage> createState() => _TrainTestPageState();
}

class _TrainTestPageState extends ConsumerState<TrainTestPage> {
  static const _tabs = [('待处理', '1'), ('已完成', '2')];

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
      final res = await ref.read(trainServiceProvider).examList(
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

  bool _isExamStarted(String beginDate) {
    if (beginDate.isEmpty) return true;
    try {
      final norm = beginDate.replaceAll('-', '/');
      final dt = DateTime.parse(norm.replaceAll('/', '-'));
      return DateTime.now().isAfter(dt) ||
          DateTime.now().isAtSameMomentAs(dt);
    } catch (_) {
      return true;
    }
  }

  void _onItemTap(Map<String, dynamic> item) {
    if (_tab == 0) {
      if (!_isExamStarted(item['beginDate']?.toString() ?? '')) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('当前考试尚未开始')));
        return;
      }
      final id = item['testPaperId']?.toString() ?? '';
      final am = item['answerMethod']?.toString() ?? '';
      final ex = item['examId']?.toString() ?? '';
      context.push('/train/exam?id=$id&answerMethod=$am&examId=$ex&type=2');
    } else {
      final ex = item['examId']?.toString() ?? '';
      final rid = item['resultId']?.toString() ?? '';
      context.push('/train/details?examId=$ex&type=2&resultId=$rid');
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('在线考试'), centerTitle: true),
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
                  hintText: '搜索考试名称',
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
                      onTap: () {
                        if (i == _tab) return;
                        setState(() => _tab = i);
                        _load(reset: true);
                      },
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
                        final item = _records[i];
                        return GestureDetector(
                          onTap: () => _onItemTap(item),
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
                                  '${item['examName'] ?? ''}',
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '答题时间:${item['answerTime'] ?? '-'} 分钟',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF666666)),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '开始:${item['beginDate'] ?? '-'}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF999999)),
                                      ),
                                    ),
                                    Text(
                                      '结束:${item['endDate'] ?? '-'}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF999999)),
                                    ),
                                  ],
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
