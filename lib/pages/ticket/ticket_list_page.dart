import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../services/ticket_service.dart';
import 'config.dart';
import 'ticket_widgets.dart';

/// 作业票列表页 —— 三 Tab(待处理/已完成/预约待完善) + 类型筛选。
class TicketListPage extends ConsumerStatefulWidget {
  const TicketListPage({super.key});

  @override
  ConsumerState<TicketListPage> createState() => _TicketListPageState();
}

const _tabs = [
  (label: '待处理', value: '1'),
  (label: '已完成', value: '2'),
  (label: '预约待完善', value: '3'),
];

class _TicketListPageState extends ConsumerState<TicketListPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl =
      TabController(length: _tabs.length, vsync: this);
  final _scrollCtrl = ScrollController();

  String _currentTab = '1';
  String _currentType = '3'; // 默认动火
  int _pageNo = 1;
  final int _pageSize = 10;
  final List<Map<String, dynamic>> _items = [];
  int _total = 0;
  bool _loading = false;

  List<PickerOption> _typeOptions = const [];

  @override
  void initState() {
    super.initState();
    _tabCtrl.addListener(() {
      if (_tabCtrl.indexIsChanging) return;
      final v = _tabs[_tabCtrl.index].value;
      if (v != _currentTab) {
        setState(() => _currentTab = v);
        _load(reset: true);
      }
    });
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels >=
              _scrollCtrl.position.maxScrollExtent - 200 &&
          !_loading &&
          _items.length < _total) {
        _pageNo++;
        _load();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadTypes();
      await _load(reset: true);
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTypes() async {
    try {
      final list = await ref.read(ticketServiceProvider).getDictWorkType();
      setState(() {
        _typeOptions = list
            .map(
              (r) => PickerOption(
                text: '${r['text'] ?? ''}',
                value: '${r['value'] ?? ''}',
              ),
            )
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() => _loading = true);
    if (reset) {
      _pageNo = 1;
      _items.clear();
      _total = 0;
    }
    try {
      final svc = ref.read(ticketServiceProvider);
      Map<String, dynamic> res;
      if (_currentTab == '3') {
        res = await svc.zysqSqList({
          'column': 'createTime',
          'order': 'desc',
          'field': 'id,',
          'zylx': _currentType,
          'sqStatus': 2,
          'pageNo': _pageNo,
          'pageSize': _pageSize,
        });
      } else {
        final cfg = getConfigByTypeValue(_currentType);
        final prefix = cfg?.apiPrefix ?? '/jeecg-boot/app/ticket';
        final username = ref.read(userInfoProvider)['username'] ?? '';
        res = await svc.ticketList(
          apiPrefix: prefix,
          params: {
            'type': _currentTab,
            'workType': _currentType,
            'username': username,
            'pageNo': _pageNo,
            'pageSize': _pageSize,
          },
        );
      }
      final records = (res['records'] as List?)
              ?.whereType<Map>()
              .map((e) => e.cast<String, dynamic>())
              .toList() ??
          [];
      final total = res['total'];
      setState(() {
        _items.addAll(records);
        _total = total is int ? total : int.tryParse('$total') ?? 0;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickType() async {
    final picked = await showSinglePicker(
      context,
      title: '选择作业类型',
      options: _typeOptions,
      current: _currentType,
    );
    if (picked != null && picked != _currentType) {
      setState(() => _currentType = picked);
      _load(reset: true);
    }
  }

  void _goDetail(Map<String, dynamic> item) {
    final id = '${item['id'] ?? ''}';
    final t = '${item['type'] ?? _currentType}';
    final hasYsr = '${item['ysr'] ?? ''}'.isNotEmpty;
    if (hasYsr) {
      context.push('/ticket/detail?id=$id&type=$t');
    } else {
      context.push('/ticket/add?type=$t&sq=$id');
    }
  }

  void _onAdd() {
    context.push('/ticket/add?type=$_currentType');
  }

  @override
  Widget build(BuildContext context) {
    final typeName = _typeOptions
        .firstWhere(
          (o) => o.value == _currentType,
          orElse: () => const PickerOption(text: '动火作业', value: '3'),
        )
        .text;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F7),
      appBar: AppBar(
        title: const Text('作业票'),
        actions: [
          IconButton(
            icon: const Icon(Icons.assignment_outlined),
            tooltip: '作业申请',
            onPressed: () => context.push('/ticket/apply'),
          ),
          IconButton(icon: const Icon(Icons.add), onPressed: _onAdd),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: [for (final t in _tabs) Tab(text: t.label)],
        ),
      ),
      body: Column(
        children: [
          InkWell(
            onTap: _pickType,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.white,
              child: Row(
                children: [
                  const Icon(Icons.filter_list, size: 18, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(typeName),
                  const Icon(Icons.arrow_drop_down, color: Colors.grey),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(reset: true),
              child: _items.isEmpty && !_loading
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.inbox_outlined,
                                size: 56,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 8),
                              Text('暂无数据', style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      controller: _scrollCtrl,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _items.length + 1,
                      itemBuilder: (ctx, i) {
                        if (i == _items.length) {
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: Center(
                              child: _loading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : _items.length < _total
                                      ? const Text(
                                          '上拉加载更多',
                                          style: TextStyle(color: Colors.grey),
                                        )
                                      : const SizedBox.shrink(),
                            ),
                          );
                        }
                        return _TicketCard(
                          item: _items[i],
                          onTap: () => _goDetail(_items[i]),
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

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.item, required this.onTap});
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final st = statusLabel(item);
    final ticketNo = '${item['zyzbh'] ?? ''}';
    final sqdw = '${item['sqdw_dictText'] ?? ''}';
    final sqr = '${item['sqr_dictText'] ?? ''}';
    final fzr = responsiblePersonText(item);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: st.color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      st.label,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ticketNo,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '申请单位: $sqdw',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF666666),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '申请人: $sqr',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF666666),
                    ),
                  ),
                ],
              ),
              if (fzr.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '作业负责人: $fzr',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF666666),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
