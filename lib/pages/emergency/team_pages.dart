import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/dict_service.dart';
import '../../services/emergency_service.dart';
import '../../widgets/detail_widgets.dart';

/// /emergency/team — 应急队伍管理列表
class EmergencyTeamPage extends ConsumerStatefulWidget {
  const EmergencyTeamPage({super.key});

  @override
  ConsumerState<EmergencyTeamPage> createState() => _EmergencyTeamPageState();
}

class _EmergencyTeamPageState extends ConsumerState<EmergencyTeamPage> {
  int _pageNo = 1;
  final int _pageSize = 10;
  final List<Map<String, dynamic>> _records = [];
  LoadMoreStatus _status = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();

  String _ranksName = '';
  String _ranksLevel = '';
  List<Map<String, dynamic>> _ranksLevels = [];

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
    try {
      _ranksLevels = await ref
          .read(dictServiceProvider)
          .getDictItems('ranks_level');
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
      final res = await ref.read(emergencyServiceProvider).teamList(
            ranksName: _ranksName,
            ranksLevel: _ranksLevel,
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
      appBar: AppBar(title: const Text('应急队伍管理'), centerTitle: true),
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
                  _ranksName = _searchCtrl.text.trim();
                  _load(reset: true);
                },
                decoration: InputDecoration(
                  hintText: '搜索队伍名称',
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
            child: DictDropdown(
              hint: '队伍级别',
              items: _ranksLevels,
              value: _ranksLevel,
              onChanged: (v) {
                setState(() => _ranksLevel = v);
                _load(reset: true);
              },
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
                        return _TeamCard(
                          item: item,
                          onTap: () {
                            final id = item['id']?.toString() ?? '';
                            context.push('/emergency/team_detail?id=$id');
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

class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.item, required this.onTap});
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
              '${item['ranksName'] ?? ''}',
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
                    label: '队伍级别:',
                    value: item['ranksLevel_dictText']?.toString() ?? '-',
                  ),
                ),
                Expanded(
                  child: _KvText(
                    label: '队伍负责人:',
                    value: item['ranksLeader_dictText']?.toString() ?? '-',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _KvText(
              label: '关联应急预案:',
              value: item['emerPlanId_dictText']?.toString() ?? '-',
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

/// /emergency/team_detail?id= — 应急队伍详情
class EmergencyTeamDetailPage extends ConsumerStatefulWidget {
  const EmergencyTeamDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<EmergencyTeamDetailPage> createState() =>
      _EmergencyTeamDetailPageState();
}

class _EmergencyTeamDetailPageState
    extends ConsumerState<EmergencyTeamDetailPage> {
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
          await ref.read(emergencyServiceProvider).teamDetail(widget.id);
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
      appBar: AppBar(title: const Text('应急队伍详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(
                  title: '基本信息',
                  rows: [
                    ReadonlyRow('队伍名称', _v('ranksName')),
                    ReadonlyRow('队伍级别', _v('ranksLevel_dictText')),
                    ReadonlyRow('队伍负责人', _v('ranksLeader_dictText')),
                    ReadonlyRow('负责人部门', _v('leaderDepart_dictText')),
                    ReadonlyRow('负责人手机', _v('leaderPhone')),
                    ReadonlyRow('固定电话', _v('leaderLinePhone')),
                    ReadonlyRow('关联应急预案', _v('emerPlanId_dictText')),
                    ReadonlyRow('备注', _v('remarks')),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }
}
