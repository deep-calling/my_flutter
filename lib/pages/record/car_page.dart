import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/record_service.dart';
import '../../widgets/detail_widgets.dart';

/// /record/car — 车辆进出信息
class RecordCarPage extends ConsumerStatefulWidget {
  const RecordCarPage({super.key});

  @override
  ConsumerState<RecordCarPage> createState() => _RecordCarPageState();
}

class _RecordCarPageState extends ConsumerState<RecordCarPage> {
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
      final res = await ref.read(recordServiceProvider).carList(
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
      appBar: AppBar(title: const Text('车辆进出信息'), centerTitle: true),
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
                  return _CarCard(item: _records[i]);
                },
              ),
            ),
    );
  }
}

class _CarCard extends StatelessWidget {
  const _CarCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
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
          _KvText(
            label: '进出时间:',
            value: item['accessTime']?.toString() ?? '-',
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _KvText(
                  label: '车牌号:',
                  value: item['plateNo']?.toString() ?? '-',
                ),
              ),
              Expanded(
                child: _KvText(
                  label: '司机:',
                  value: item['driver']?.toString() ?? '-',
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _KvText(
                  label: '电话:',
                  value: item['phone']?.toString() ?? '-',
                ),
              ),
              Expanded(
                child: _KvText(
                  label: '进出区分:',
                  value: item['accessAction']?.toString() ?? '-',
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _KvText(
            label: '车道:',
            value: item['laneName']?.toString() ?? '-',
          ),
        ],
      ),
    );
  }
}

class _KvText extends StatelessWidget {
  const _KvText({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: const TextStyle(fontSize: 13, color: Color(0xFF333333)),
        children: [
          TextSpan(text: label),
          TextSpan(
            text: value,
            style: const TextStyle(color: Color(0xFF666666)),
          ),
        ],
      ),
    );
  }
}
