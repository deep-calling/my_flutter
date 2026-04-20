import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/alarm_service.dart';
import '../../widgets/detail_widgets.dart';

/// /alarm/indicators — 监测报警列表
class AlarmIndicatorsPage extends ConsumerStatefulWidget {
  const AlarmIndicatorsPage({super.key, this.today = ''});

  /// 工作台跳进来可带 `today=yyyy-MM-dd`,为空则查全部
  final String today;

  @override
  ConsumerState<AlarmIndicatorsPage> createState() =>
      _AlarmIndicatorsPageState();
}

class _AlarmIndicatorsPageState extends ConsumerState<AlarmIndicatorsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl =
      TabController(length: 2, vsync: this);
  int _current = 0;

  int _pageNo = 1;
  final int _pageSize = 10;
  final List<Map<String, dynamic>> _records = [];
  LoadMoreStatus _status = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    _tabCtrl.addListener(() {
      if (_tabCtrl.indexIsChanging) return;
      if (_tabCtrl.index != _current) {
        setState(() => _current = _tabCtrl.index);
        _load(reset: true);
      }
    });
    _load(reset: true);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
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
      final res = await ref.read(alarmServiceProvider).indicatorsList(
            alarmStatus: _current == 0 ? '0' : '',
            today: widget.today,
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
      appBar: AppBar(
        title: const Text('监测报警'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [Tab(text: '待处理'), Tab(text: '所有')],
        ),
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
                  final item = _records[i];
                  return _SensorAlarmCard(
                    item: item,
                    onTap: () async {
                      final id = item['id']?.toString() ?? '';
                      final changed = await context
                          .push<bool>('/alarm/indicators_detail?alarmId=$id');
                      if (changed == true) _load(reset: true);
                    },
                  );
                },
              ),
            ),
    );
  }
}

class _SensorAlarmCard extends StatelessWidget {
  const _SensorAlarmCard({required this.item, required this.onTap});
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
            _KvText(
              label: '点位名称:',
              value: item['pointName']?.toString() ?? '-',
            ),
            const SizedBox(height: 6),
            _KvText(
              label: '点位号:',
              value: item['pointCode']?.toString() ?? '-',
            ),
            const SizedBox(height: 6),
            _KvText(
              label: '报警类型:',
              value: item['alarmType_dictText']?.toString() ?? '-',
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _KvText(
                    label: '当前报警值:',
                    value: item['currentValue']?.toString() ?? '-',
                  ),
                ),
                Expanded(
                  child: _KvText(
                    label: '报警阀值:',
                    value: item['alarmValue']?.toString() ?? '-',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _KvText(
              label: '报警时间:',
              value: item['alarmTime']?.toString() ?? '-',
            ),
          ],
        ),
      ),
    );
  }
}

/// /alarm/indicators_detail?alarmId= — 监测报警处理
class AlarmIndicatorsDetailPage extends ConsumerStatefulWidget {
  const AlarmIndicatorsDetailPage({super.key, required this.alarmId});
  final String alarmId;

  @override
  ConsumerState<AlarmIndicatorsDetailPage> createState() =>
      _AlarmIndicatorsDetailPageState();
}

class _AlarmIndicatorsDetailPageState
    extends ConsumerState<AlarmIndicatorsDetailPage> {
  // haveScreening: '0' = 否, '1' = 是
  String _haveScreening = '';
  final TextEditingController _dealResult = TextEditingController();
  bool _submitting = false;

  static const List<(String, String)> _options = [
    ('0', '否'),
    ('1', '是'),
  ];

  @override
  void dispose() {
    _dealResult.dispose();
    super.dispose();
  }

  String get _statusName => _options
      .firstWhere((e) => e.$1 == _haveScreening, orElse: () => ('', ''))
      .$2;

  Future<void> _pickStatus() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final opt in _options)
              ListTile(
                title: Text(opt.$2),
                onTap: () => Navigator.of(ctx).pop(opt.$1),
              ),
          ],
        ),
      ),
    );
    if (picked != null) {
      setState(() => _haveScreening = picked);
    }
  }

  Future<void> _submit() async {
    if (_haveScreening.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请选择处理状态')));
      return;
    }
    if (_dealResult.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请输入处理结果')));
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(alarmServiceProvider).dealIndicators(
            alarmId: widget.alarmId,
            haveScreening: _haveScreening,
            dealResult: _dealResult.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('操作成功')));
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('提交失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('报警详情'), centerTitle: true),
      body: ListView(
        children: [
          const SizedBox(height: 10),
          Container(
            color: Colors.white,
            child: Column(
              children: [
                InkWell(
                  onTap: _pickStatus,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      border: Border(
                          bottom: BorderSide(color: Color(0xFFF0F0F0))),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 110,
                          child: Text(
                            '处理状态',
                            style: TextStyle(
                                fontSize: 14, color: Color(0xFF333333)),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            _statusName.isEmpty ? '请选择' : _statusName,
                            style: TextStyle(
                              fontSize: 14,
                              color: _statusName.isEmpty
                                  ? const Color(0xFFBBBBBB)
                                  : const Color(0xFF333333),
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right,
                            size: 18, color: Color(0xFFBBBBBB)),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('处理结果',
                          style: TextStyle(
                              fontSize: 14, color: Color(0xFF333333))),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _dealResult,
                        maxLines: 4,
                        maxLength: 300,
                        decoration: InputDecoration(
                          hintText: '请输入处理结果',
                          filled: true,
                          fillColor: const Color(0xFFF7F7F7),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
            child: SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2979FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                child: Text(_submitting ? '提交中…' : '提交'),
              ),
            ),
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
