import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/trouble_service.dart';
import '../../widgets/detail_widgets.dart';

typedef _ListLoader = Future<Map<String, dynamic>> Function(int pageNo, int pageSize);
typedef _ItemBuilder = Widget Function(
    BuildContext ctx, Map<String, dynamic> item, VoidCallback? onTap);

class _GenericRiskList extends ConsumerStatefulWidget {
  const _GenericRiskList({
    required this.title,
    required this.loader,
    required this.itemBuilder,
    this.onTap,
  });

  final String title;
  final _ListLoader loader;
  final _ItemBuilder itemBuilder;
  final void Function(Map<String, dynamic> item)? onTap;

  @override
  ConsumerState<_GenericRiskList> createState() => _GenericRiskListState();
}

class _GenericRiskListState extends ConsumerState<_GenericRiskList> {
  final List<Map<String, dynamic>> _records = [];
  int _pageNo = 1;
  final int _pageSize = 10;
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
      final res = await widget.loader(_pageNo, _pageSize);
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
      appBar: AppBar(title: Text(widget.title), centerTitle: true),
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
                  return widget.itemBuilder(
                    ctx,
                    _records[i],
                    widget.onTap == null
                        ? null
                        : () => widget.onTap!(_records[i]),
                  );
                },
              ),
            ),
    );
  }
}

Widget _card({
  required List<(String, String)> rows,
  VoidCallback? onTap,
}) {
  final content = Container(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${r.$1}:',
                    style: const TextStyle(
                        fontSize: 14, color: Color(0xFF333333))),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    r.$2.isEmpty ? '--' : r.$2,
                    style: const TextStyle(
                        fontSize: 14, color: Color(0xFF666666)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
  if (onTap == null) return content;
  return GestureDetector(onTap: onTap, child: content);
}

// ============================================================
// 风险分析对象
// ============================================================

class RiskObjectPage extends ConsumerWidget {
  const RiskObjectPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _GenericRiskList(
      title: '风险分析对象',
      loader: (pn, ps) =>
          ref.read(troubleServiceProvider).riskObjectList(pageNo: pn, pageSize: ps),
      itemBuilder: (ctx, item, onTap) => _card(
        onTap: onTap,
        rows: [
          ('风险分析对象名称', item['riskAnalysisObjectName']?.toString() ?? ''),
          ('风险分析对象类型',
              item['riskAnalysisObjectType_dictText']?.toString() ?? ''),
          ('风险等级', item['majorHazardLevel_dictText']?.toString() ?? ''),
          ('工艺类型', item['processType_dictText']?.toString() ?? ''),
        ],
      ),
      onTap: (item) {
        final id = item['id']?.toString() ?? '';
        context.push('/trouble/risk_analysis_object/detail?id=$id');
      },
    );
  }
}

class RiskObjectDetailPage extends ConsumerStatefulWidget {
  const RiskObjectDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<RiskObjectDetailPage> createState() =>
      _RiskObjectDetailPageState();
}

class _RiskObjectDetailPageState extends ConsumerState<RiskObjectDetailPage> {
  Map<String, dynamic> _info = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await ref
          .read(troubleServiceProvider)
          .riskObjectDetail(widget.id);
      if (!mounted) return;
      setState(() {
        _info = d;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _s(String k) => _info[k]?.toString() ?? '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('风险对象详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(
                  title: '基本信息',
                  rows: [
                    ReadonlyRow('所属部门', _s('sysOrgCode_dictText')),
                    ReadonlyRow('责任人', _s('dutyPerson_dictText')),
                    ReadonlyRow('危险源编码', _s('hazardCode')),
                    ReadonlyRow(
                        '风险分析对象名称', _s('riskAnalysisObjectName')),
                    ReadonlyRow('风险分析对象类型',
                        _s('riskAnalysisObjectType_dictText')),
                    ReadonlyRow('风险等级', _s('majorHazardLevel_dictText')),
                    ReadonlyRow('工艺类型', _s('processType_dictText')),
                    ReadonlyRow('分析单元数', _s('analyticalUnitNumber')),
                    ReadonlyRow('备注', _s('remark')),
                  ],
                ),
              ],
            ),
    );
  }
}

// ============================================================
// 风险分析单元
// ============================================================

class RiskUnitPage extends ConsumerWidget {
  const RiskUnitPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _GenericRiskList(
      title: '风险分析单元',
      loader: (pn, ps) =>
          ref.read(troubleServiceProvider).riskUnitList(pageNo: pn, pageSize: ps),
      itemBuilder: (ctx, item, onTap) => _card(
        onTap: onTap,
        rows: [
          ('风险分析对象名称',
              item['riskAnalysisObjectId_dictText']?.toString() ?? ''),
          ('风险分析单元名称', item['riskAnalysisUnitName']?.toString() ?? ''),
        ],
      ),
      onTap: (item) {
        final id = item['id']?.toString() ?? '';
        context.push('/trouble/risk_analysis_unit/detail?id=$id');
      },
    );
  }
}

class RiskUnitDetailPage extends ConsumerStatefulWidget {
  const RiskUnitDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<RiskUnitDetailPage> createState() =>
      _RiskUnitDetailPageState();
}

class _RiskUnitDetailPageState extends ConsumerState<RiskUnitDetailPage> {
  Map<String, dynamic> _info = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await ref
          .read(troubleServiceProvider)
          .riskUnitDetail(widget.id);
      if (!mounted) return;
      setState(() {
        _info = d;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _s(String k) => _info[k]?.toString() ?? '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('风险单元详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(
                  title: '基本信息',
                  rows: [
                    ReadonlyRow('风险分析对象名称',
                        _s('riskAnalysisObjectId_dictText')),
                    ReadonlyRow('所属部门', _s('sysOrgCode_dictText')),
                    ReadonlyRow('责任人', _s('dutyPerson_dictText')),
                    ReadonlyRow('风险分析单元名称', _s('riskAnalysisUnitName')),
                  ],
                ),
              ],
            ),
    );
  }
}

// ============================================================
// 风险分析事件
// ============================================================

class RiskEventPage extends ConsumerWidget {
  const RiskEventPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _GenericRiskList(
      title: '风险分析事件',
      loader: (pn, ps) =>
          ref.read(troubleServiceProvider).riskEventList(pageNo: pn, pageSize: ps),
      itemBuilder: (ctx, item, onTap) => _card(
        rows: [
          ('风险分析单元名称',
              item['riskAnalysisUnitId_dictText']?.toString() ?? ''),
          ('风险分析事件名称',
              item['riskEventName']?.toString() ??
                  item['riskAnalysisEventName']?.toString() ?? ''),
        ],
      ),
    );
  }
}

// ============================================================
// 风险管控措施
// ============================================================

class RiskMeasurePage extends ConsumerWidget {
  const RiskMeasurePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _GenericRiskList(
      title: '风险管控措施',
      loader: (pn, ps) =>
          ref.read(troubleServiceProvider).riskMeasureList(pageNo: pn, pageSize: ps),
      itemBuilder: (ctx, item, onTap) => _card(
        onTap: onTap,
        rows: [
          ('风险分析单元名称',
              item['riskAnalysisUnitId_dictText']?.toString() ?? ''),
          ('风险分析事件名称',
              item['riskAnalysisEventId_dictText']?.toString() ?? ''),
          ('管控措施描述', item['manageMeasureDesc']?.toString() ?? ''),
          ('隐患排查内容', item['hiddenDangerCheckContent']?.toString() ?? ''),
        ],
      ),
      onTap: (item) {
        final id = item['id']?.toString() ?? '';
        context.push('/trouble/risk_manage_measure/detail?id=$id');
      },
    );
  }
}

class RiskMeasureDetailPage extends ConsumerStatefulWidget {
  const RiskMeasureDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<RiskMeasureDetailPage> createState() =>
      _RiskMeasureDetailPageState();
}

class _RiskMeasureDetailPageState
    extends ConsumerState<RiskMeasureDetailPage> {
  Map<String, dynamic> _info = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await ref
          .read(troubleServiceProvider)
          .riskMeasureDetail(widget.id);
      if (!mounted) return;
      setState(() {
        _info = d;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _s(String k) => _info[k]?.toString() ?? '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('管控措施详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(
                  title: '基本信息',
                  rows: [
                    ReadonlyRow('风险分析单元名称',
                        _s('riskAnalysisUnitId_dictText')),
                    ReadonlyRow('风险分析事件名称',
                        _s('riskAnalysisEventId_dictText')),
                    ReadonlyRow('管控方式', _s('manageType_dictText')),
                    ReadonlyRow('管控措施分类1',
                        _s('manageMeasureType1_dictText')),
                    ReadonlyRow('管控措施分类2',
                        _s('manageMeasureType2_dictText')),
                    ReadonlyRow('管控措施分类3', _s('manageMeasureType3')),
                    ReadonlyRow('管控措施描述', _s('manageMeasureDesc')),
                    ReadonlyRow('隐患排查内容', _s('hiddenDangerCheckContent')),
                  ],
                ),
              ],
            ),
    );
  }
}
