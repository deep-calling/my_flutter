import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/dict_service.dart';
import '../../services/emergency_service.dart';
import '../../widgets/detail_widgets.dart';

/// /emergency/material — 应急物资管理列表
class EmergencyMaterialPage extends ConsumerStatefulWidget {
  const EmergencyMaterialPage({super.key});

  @override
  ConsumerState<EmergencyMaterialPage> createState() =>
      _EmergencyMaterialPageState();
}

class _EmergencyMaterialPageState extends ConsumerState<EmergencyMaterialPage> {
  int _pageNo = 1;
  final int _pageSize = 10;
  final List<Map<String, dynamic>> _records = [];
  LoadMoreStatus _status = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();

  String _materialName = '';
  String _materialType = '';
  String _materialStatus = '';
  List<Map<String, dynamic>> _materialTypes = [];
  List<Map<String, dynamic>> _materialStatuses = [];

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
      _materialTypes = await dict.getDictItems('material_type');
    } catch (_) {}
    try {
      _materialStatuses = await dict.getDictItems('material_status');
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
      final res = await ref.read(emergencyServiceProvider).materialList(
            materialName: _materialName,
            materialType: _materialType,
            materialStatus: _materialStatus,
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
      appBar: AppBar(title: const Text('应急物资管理'), centerTitle: true),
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
                  _materialName = _searchCtrl.text.trim();
                  _load(reset: true);
                },
                decoration: InputDecoration(
                  hintText: '搜索物资名称',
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
                    hint: '所有物资分类',
                    items: _materialTypes,
                    value: _materialType,
                    onChanged: (v) {
                      setState(() => _materialType = v);
                      _load(reset: true);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DictDropdown(
                    hint: '所有物资状态',
                    items: _materialStatuses,
                    value: _materialStatus,
                    onChanged: (v) {
                      setState(() => _materialStatus = v);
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
                        return _MaterialCard(
                          item: item,
                          onTap: () {
                            final id = item['id']?.toString() ?? '';
                            context.push('/emergency/material_detail?id=$id');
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

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({required this.item, required this.onTap});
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
              '${item['materialName'] ?? ''}',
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
                    label: '物资编号:',
                    value: item['materialNumber']?.toString() ?? '-',
                  ),
                ),
                Expanded(
                  child: _KvText(
                    label: '物资用途:',
                    value: item['materialPurpose_dictText']?.toString() ?? '-',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _KvText(
              label: '物资分类:',
              value: item['materialType_dictText']?.toString() ?? '-',
            ),
            const SizedBox(height: 4),
            _KvText(
              label: '物资状态:',
              value: item['materialStatus_dictText']?.toString() ?? '-',
            ),
            const SizedBox(height: 4),
            _KvText(
              label: '生产日期:',
              value: item['manufactureDate']?.toString() ?? '-',
            ),
            const SizedBox(height: 4),
            _KvText(
              label: '投用日期:',
              value: item['commissionDate']?.toString() ?? '-',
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

/// /emergency/material_detail?id= — 应急物资详情
class EmergencyMaterialDetailPage extends ConsumerStatefulWidget {
  const EmergencyMaterialDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<EmergencyMaterialDetailPage> createState() =>
      _EmergencyMaterialDetailPageState();
}

class _EmergencyMaterialDetailPageState
    extends ConsumerState<EmergencyMaterialDetailPage> {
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
          await ref.read(emergencyServiceProvider).materialDetail(widget.id);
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
      appBar: AppBar(title: const Text('应急物资详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(
                  title: '基本信息',
                  rows: [
                    ReadonlyRow('物资名称', _v('materialName')),
                    ReadonlyRow('物资编号', _v('materialNumber')),
                    ReadonlyRow('物资用途', _v('materialPurpose_dictText')),
                    ReadonlyRow('物资型号', _v('materialModel')),
                    ReadonlyRow('负责人', _v('leader_dictText')),
                    ReadonlyRow('负责部门', _v('leaderDepart_dictText')),
                    ReadonlyRow('物资分类', _v('materialType_dictText')),
                    ReadonlyRow('存放位置', _v('storageLocation')),
                    ReadonlyRow('存储数量', _v('storageAmount')),
                    ReadonlyRow('生产日期', _v('manufactureDate')),
                    ReadonlyRow('使用期限(天)', _v('usefulLife')),
                    ReadonlyRow('生命周期', _v('lifeCycle_dictText')),
                    ReadonlyRow('物资状态', _v('materialStatus_dictText')),
                    ReadonlyRow('投用日期', _v('commissionDate')),
                    ReadonlyRow('检查周期(天)', _v('inspectionCycle')),
                    ReadonlyRow('保养周期(天)', _v('maintenanceCycle')),
                    ReadonlyRow('使用说明', _v('instructions')),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }
}
