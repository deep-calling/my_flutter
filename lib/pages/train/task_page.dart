import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/train_service.dart';
import '../../widgets/detail_widgets.dart';

/// /train/task — 线上培训任务列表(旧版)
class TrainTaskPage extends ConsumerStatefulWidget {
  const TrainTaskPage({super.key});

  @override
  ConsumerState<TrainTaskPage> createState() => _TrainTaskPageState();
}

class _TrainTaskPageState extends ConsumerState<TrainTaskPage> {
  int _pageNo = 1;
  final int _pageSize = 10;
  final List<Map<String, dynamic>> _records = [];
  LoadMoreStatus _status = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();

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
      final res = await ref.read(trainServiceProvider).trainingTaskList(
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
                  return _TaskCard(item: _records[i]);
                },
              ),
            ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final gdsc = item['gdsc'] ?? 0;
    final yxxsc = (item['yxxsc'] ?? 0);
    final learnedMins = yxxsc is num ? (yxxsc / 60).toStringAsFixed(2) : '0';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${item['zlbt'] ?? ''}',
            style:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text('培训计划:${item['planId_dictText'] ?? '-'}',
              style:
                  const TextStyle(fontSize: 13, color: Color(0xFF666666))),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text('规定时长:$gdsc 分钟',
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFF999999))),
              ),
              Text('已学:$learnedMins 分钟',
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF2979FF))),
            ],
          ),
          const SizedBox(height: 4),
          Text('完成情况:${item['wcqk_dictText'] ?? '-'}',
              style:
                  const TextStyle(fontSize: 12, color: Color(0xFF999999))),
        ],
      ),
    );
  }
}
