import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/trouble_service.dart';
import '../../widgets/detail_widgets.dart';

class RectificatListPage extends ConsumerStatefulWidget {
  const RectificatListPage({super.key, required this.moduleType});
  final String moduleType;

  @override
  ConsumerState<RectificatListPage> createState() =>
      _RectificatListPageState();
}

class _RectificatListPageState extends ConsumerState<RectificatListPage> {
  static const _tabs = [('待处理', 1), ('所有', 2)];
  int _tab = 0;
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
      final res = await ref.read(troubleServiceProvider).rectList(
            moduleType: widget.moduleType,
            bizTaskType: _tabs[_tab].$2,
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

  void _switch(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    _load(reset: true);
  }

  void _goDetail(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    context.push('$_pathPrefix/rectificat/detail?id=$id');
  }

  void _goAdd() {
    context.push('$_pathPrefix/rectificat/add');
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(
        title: Text(_isBbzrz ? '包保责任制整改' : '隐患整改'),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _goAdd, icon: const Icon(Icons.add)),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            child: Row(
              children: [
                for (int i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => _switch(i),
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
                            fontWeight:
                                _tab == i ? FontWeight.w500 : FontWeight.normal,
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
                        return _RectCard(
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

class _RectCard extends StatelessWidget {
  const _RectCard({required this.item, required this.onTap});
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final yhjb = item['yhjb_dictText']?.toString() ?? '';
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
              children: [
                Expanded(
                  child: Text(
                    item['zgbt']?.toString() ?? '',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF333333),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                StatusBadge(yhjb),
              ],
            ),
            const SizedBox(height: 6),
            _row('整改单编号', item['zgdbh']?.toString() ?? ''),
            _row('整改来源', item['zgly_dictText']?.toString() ?? ''),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Text('$label:',
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF666666))),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              value.isEmpty ? '--' : value,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF888888)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
