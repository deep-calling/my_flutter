import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/dict_service.dart';
import '../../services/emergency_service.dart';
import '../../widgets/detail_widgets.dart';

/// /emergency/plan — 应急演练计划列表
class EmergencyPlanPage extends ConsumerStatefulWidget {
  const EmergencyPlanPage({super.key});

  @override
  ConsumerState<EmergencyPlanPage> createState() => _EmergencyPlanPageState();
}

class _EmergencyPlanPageState extends ConsumerState<EmergencyPlanPage> {
  int _pageNo = 1;
  final int _pageSize = 10;
  final List<Map<String, dynamic>> _records = [];
  LoadMoreStatus _status = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();

  String _drillName = '';
  String _drillMode = '';
  String _drillLevel = '';
  List<Map<String, dynamic>> _drillModes = [];
  List<Map<String, dynamic>> _drillLevels = [];

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    _init();
  }

  @override
  void dispose() {
    _sc.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final dict = ref.read(dictServiceProvider);
    try {
      _drillModes = await dict.getDictItems('drill_mode');
    } catch (_) {}
    try {
      _drillLevels = await dict.getDictItems('drill_level');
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
      final res = await ref.read(emergencyServiceProvider).planList(
            drillName: _drillName,
            drillMode: _drillMode,
            drillLevel: _drillLevel,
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
      appBar: AppBar(title: const Text('应急演练计划'), centerTitle: true),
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
                  _drillName = _searchCtrl.text.trim();
                  _load(reset: true);
                },
                decoration: InputDecoration(
                  hintText: '搜索演练名称',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xFFF2F2F4),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: DictDropdown(
                    hint: '演练方式',
                    items: _drillModes,
                    value: _drillMode,
                    onChanged: (v) {
                      setState(() => _drillMode = v);
                      _load(reset: true);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DictDropdown(
                    hint: '演练级别',
                    items: _drillLevels,
                    value: _drillLevel,
                    onChanged: (v) {
                      setState(() => _drillLevel = v);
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
                        return _PlanCard(
                          item: item,
                          onTap: () {
                            final id = item['id']?.toString() ?? '';
                            context.push('/emergency/plan_detail?id=$id');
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

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.item, required this.onTap});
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
            Text(
              '${item['drillName'] ?? ''}',
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _KvText(
                    label: '演练方式:',
                    value: item['drillMode_dictText']?.toString() ?? '-',
                  ),
                ),
                Expanded(
                  child: _KvText(
                    label: '演练级别:',
                    value: item['drillLevel_dictText']?.toString() ?? '-',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _KvText(
              label: '计划制定日期:',
              value: item['planCustomDate']?.toString() ?? '-',
            ),
            const SizedBox(height: 4),
            _KvText(
              label: '计划演练日期:',
              value: item['planDrillDate']?.toString() ?? '-',
            ),
            const SizedBox(height: 4),
            _KvText(
              label: '演练地点:',
              value: item['drillPlace']?.toString() ?? '-',
            ),
          ],
        ),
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

/// /emergency/plan_detail?id= — 应急演练计划详情
class EmergencyPlanDetailPage extends ConsumerStatefulWidget {
  const EmergencyPlanDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<EmergencyPlanDetailPage> createState() =>
      _EmergencyPlanDetailPageState();
}

class _EmergencyPlanDetailPageState
    extends ConsumerState<EmergencyPlanDetailPage> {
  Map<String, dynamic> _info = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info =
          await ref.read(emergencyServiceProvider).planDetail(widget.id);
      if (!mounted) return;
      setState(() {
        _info = info;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('加载失败: $e')));
    }
  }

  String _v(String k) => _info[k]?.toString() ?? '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('应急演练计划详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(
                  title: '基本信息',
                  rows: [
                    ReadonlyRow('演练名称', _v('drillName')),
                    ReadonlyRow('演练地点', _v('drillPlace')),
                    ReadonlyRow('主办部门', _v('hostDepart_dictText')),
                    ReadonlyRow('演练方式', _v('drillMode_dictText')),
                    ReadonlyRow('应急预案', _v('emerPlan_dictText')),
                    ReadonlyRow('演练级别', _v('drillLevel_dictText')),
                    ReadonlyRow('计划定制日期', _v('planCustomDate')),
                    ReadonlyRow('计划演练日期', _v('planDrillDate')),
                    ReadonlyRow('计划制定人', _v('planCustomizer_dictText')),
                    ReadonlyRow('备注', _v('remarks')),
                  ],
                ),
                DetailSection(
                  title: '演练计划',
                  rows: [
                    ReadonlyRow('实际演练日期', _v('actualDrillDate')),
                    ReadonlyRow('演练实施人员', _v('drillPerson_dictText')),
                    ReadonlyRow('主要参演人员', _v('mainParticipants_dictText')),
                    ReadonlyRow('其他参演部门', _v('drillDepart_dictText')),
                    ReadonlyRow('演练内容', _v('drillContent')),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }
}
