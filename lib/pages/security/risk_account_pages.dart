import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/security_service.dart';
import '../../widgets/detail_widgets.dart';

// ============================================================
// 风险点台账 /security/risk_point
// ============================================================

class RiskPointListPage extends ConsumerStatefulWidget {
  const RiskPointListPage({super.key});

  @override
  ConsumerState<RiskPointListPage> createState() => _RiskPointListPageState();
}

class _RiskPointListPageState extends ConsumerState<RiskPointListPage> {
  final List<Map<String, dynamic>> _records = [];
  int _pageNo = 1;
  bool _loading = false;
  bool _isBottom = false;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom || _loading) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
      _load();
    }
  }

  Future<void> _reload() async {
    setState(() {
      _records.clear();
      _pageNo = 1;
      _isBottom = false;
    });
    await _load();
  }

  Future<void> _load() async {
    if (_loading || _isBottom) return;
    setState(() => _loading = true);
    try {
      final resp = await ref
          .read(securityServiceProvider)
          .riskPointList(pageNo: _pageNo);
      final records = (resp['records'] as List? ?? [])
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      if (!mounted) return;
      setState(() {
        _records.addAll(records);
        if (records.length < 10) {
          _isBottom = true;
        } else {
          _pageNo++;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('加载失败: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('风险点台账')),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: _records.isEmpty && !_loading
            ? ListView(children: const [EmptyView()])
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _records.length + 1,
                itemBuilder: (_, i) {
                  if (i == _records.length) {
                    return LoadMoreFooter(
                      status: _loading
                          ? LoadMoreStatus.loading
                          : _isBottom
                              ? LoadMoreStatus.nomore
                              : LoadMoreStatus.loadmore,
                    );
                  }
                  final item = _records[i];
                  return InkWell(
                    onTap: () => context.push(
                        '/security/risk_point/detail?id=${item['id'] ?? ''}'),
                    child: _pointCard(item),
                  );
                },
              ),
      ),
    );
  }
}

Widget _pointCard(Map<String, dynamic> item) {
  Widget full(String l, dynamic v) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$l:',
                style:
                    const TextStyle(color: Color(0xFF333333), fontSize: 14)),
            const SizedBox(width: 6),
            Expanded(
              child: Text('${v ?? ''}',
                  style: const TextStyle(
                      color: Color(0xFF666666), fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      );

  Widget half(String l, dynamic v) => Expanded(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$l:',
                  style: const TextStyle(
                      color: Color(0xFF333333), fontSize: 14)),
              const SizedBox(width: 6),
              Expanded(
                child: Text('${v ?? ''}',
                    style: const TextStyle(
                        color: Color(0xFF666666), fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      );

  return Container(
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        full('风险点编号', item['fxdbh']),
        full('风险点名称', item['fxdmc']),
        full('所属分区', item['ssfq_dictText']),
        Row(children: [
          half('所属部门', item['szbm_dictText']),
          half('风险点分类', item['fxdfl_dictText']),
        ]),
        Row(children: [
          half('风险等级', item['fxdj_dictText']),
          half('责任人', item['zrr_dictText']),
        ]),
      ],
    ),
  );
}

class RiskPointDetailPage extends ConsumerStatefulWidget {
  const RiskPointDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<RiskPointDetailPage> createState() =>
      _RiskPointDetailPageState();
}

class _RiskPointDetailPageState extends ConsumerState<RiskPointDetailPage> {
  Map<String, dynamic> _info = {};
  Map<String, dynamic> _maxRisk = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final svc = ref.read(securityServiceProvider);
      final results = await Future.wait([
        svc.queryPointPageById(widget.id),
        svc.queryMaxRiskById(widget.id),
      ]);
      if (!mounted) return;
      setState(() {
        _info = results[0];
        _maxRisk = results[1];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('加载失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('风险点详情')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(
                  title: '基本信息',
                  rows: [
                    ReadonlyRow('风险点编号', '${_info['fxdbh'] ?? ''}'),
                    ReadonlyRow('风险点名称', '${_info['fxdmc'] ?? ''}'),
                    ReadonlyRow('所属分区', '${_info['ssfq_dictText'] ?? ''}'),
                    ReadonlyRow('所在部门', '${_info['szbm_dictText'] ?? ''}'),
                    ReadonlyRow('所属岗位', '${_info['ssgw_dictText'] ?? ''}'),
                    ReadonlyRow('风险点分类', '${_info['fxdfl_dictText'] ?? ''}'),
                    ReadonlyRow('关联信息', '${_info['glxx'] ?? ''}'),
                    ReadonlyRow('风险要素', '${_info['fxys_dictText'] ?? ''}'),
                    ReadonlyRow('审核人', '${_info['auditor_dictText'] ?? ''}'),
                    ReadonlyRow('责任人', '${_info['zrr_dictText'] ?? ''}'),
                    ReadonlyRow('相关附件', '${_info['xgfj'] ?? ''}'),
                  ],
                ),
                DetailSection(
                  title: '风险分析基本信息',
                  rows: [
                    ReadonlyRow('风险分级方法', '${_info['fxfjff_dictText'] ?? ''}'),
                    ReadonlyRow('安全警示标示', '${_info['aqjsbs_dictText'] ?? ''}'),
                    ReadonlyRow('风险分级人员', '${_info['fxfjry_dictText'] ?? ''}'),
                  ],
                ),
                DetailSection(
                  title: '风险等级最高级信息',
                  rows: [
                    ReadonlyRow('风险级别', '${_maxRisk['fxfj'] ?? ''}'),
                    ReadonlyRow('风险值', '${_maxRisk['fxz'] ?? ''}'),
                    ReadonlyRow('管控级别', '${_maxRisk['gkjb'] ?? ''}'),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

// ============================================================
// 风险分区台账 /security/risk_area
// ============================================================

class RiskAreaListPage extends ConsumerStatefulWidget {
  const RiskAreaListPage({super.key});

  @override
  ConsumerState<RiskAreaListPage> createState() => _RiskAreaListPageState();
}

class _RiskAreaListPageState extends ConsumerState<RiskAreaListPage> {
  final List<Map<String, dynamic>> _records = [];
  int _pageNo = 1;
  bool _loading = false;
  bool _isBottom = false;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom || _loading) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
      _load();
    }
  }

  Future<void> _reload() async {
    setState(() {
      _records.clear();
      _pageNo = 1;
      _isBottom = false;
    });
    await _load();
  }

  Future<void> _load() async {
    if (_loading || _isBottom) return;
    setState(() => _loading = true);
    try {
      final resp = await ref
          .read(securityServiceProvider)
          .riskZoningList(pageNo: _pageNo);
      final records = (resp['records'] as List? ?? [])
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      if (!mounted) return;
      setState(() {
        _records.addAll(records);
        if (records.length < 10) {
          _isBottom = true;
        } else {
          _pageNo++;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('加载失败: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _areaCard(Map<String, dynamic> item) {
    Widget full(String l, dynamic v) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$l:',
                  style: const TextStyle(
                      color: Color(0xFF333333), fontSize: 14)),
              const SizedBox(width: 6),
              Expanded(
                child: Text('${v ?? ''}',
                    style: const TextStyle(
                        color: Color(0xFF666666), fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        );

    Widget half(String l, dynamic v) => Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$l:',
                    style: const TextStyle(
                        color: Color(0xFF333333), fontSize: 14)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('${v ?? ''}',
                      style: const TextStyle(
                          color: Color(0xFF666666), fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        );

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          full('风险分区编号', item['fxfqbh']),
          full('风险分区名称', item['fxfqmc']),
          full('风险等级', item['fxdj_dictText']),
          Row(children: [
            half('固有风险等级', item['gyfxdj_dictText']),
            half('控制风险等级', item['kzfxdj_dictText']),
          ]),
          Row(children: [
            half('风险校对因素', item['fxjzys_dictText']),
            half('责任人', item['zrr_dictText']),
          ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('风险分区台账')),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: _records.isEmpty && !_loading
            ? ListView(children: const [EmptyView()])
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _records.length + 1,
                itemBuilder: (_, i) {
                  if (i == _records.length) {
                    return LoadMoreFooter(
                      status: _loading
                          ? LoadMoreStatus.loading
                          : _isBottom
                              ? LoadMoreStatus.nomore
                              : LoadMoreStatus.loadmore,
                    );
                  }
                  final item = _records[i];
                  return InkWell(
                    onTap: () => context.push(
                        '/security/risk_area/detail?id=${item['id'] ?? ''}'),
                    child: _areaCard(item),
                  );
                },
              ),
      ),
    );
  }
}

class RiskAreaDetailPage extends ConsumerStatefulWidget {
  const RiskAreaDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<RiskAreaDetailPage> createState() =>
      _RiskAreaDetailPageState();
}

class _RiskAreaDetailPageState extends ConsumerState<RiskAreaDetailPage> {
  Map<String, dynamic> _info = {};
  Map<String, dynamic> _control = {};
  List<Map<String, dynamic>> _correct = const [];
  List<Map<String, dynamic>> _records = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final svc = ref.read(securityServiceProvider);
      final results = await Future.wait([
        svc.queryZoningById(widget.id),
        svc.queryRiskLevelVoById(widget.id),
        svc.queryFactorsPageById(widget.id),
        svc.queryRecordsPageById(widget.id),
      ]);
      if (!mounted) return;
      setState(() {
        _info = results[0] as Map<String, dynamic>;
        _control = results[1] as Map<String, dynamic>;
        _correct = results[2] as List<Map<String, dynamic>>;
        _records = results[3] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('加载失败: $e')));
    }
  }

  String _rValue() {
    final l = _info['lvalue'];
    final s = _info['svalue'];
    final ln = (l is num) ? l : num.tryParse('$l');
    final sn = (s is num) ? s : num.tryParse('$s');
    if (ln == null || sn == null) return '';
    final v = ln * sn;
    if (v is int) return '$v';
    return v == v.toInt() ? '${v.toInt()}' : '$v';
  }

  Widget _panel(Widget child) => Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: child,
      );

  Widget _kv(String label, dynamic value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label:',
                style: const TextStyle(
                    fontSize: 14, color: Color(0xFF333333))),
            const SizedBox(width: 6),
            Expanded(
              child: Text('${value ?? ''}',
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF666666))),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('风险分区详情')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(
                  title: '基本信息',
                  rows: [
                    ReadonlyRow('风险分区编号', '${_info['fxfqbh'] ?? ''}'),
                    ReadonlyRow('风险分区名称', '${_info['fxfqmc'] ?? ''}'),
                    ReadonlyRow('所在部门', '${_info['szbm_dictText'] ?? ''}'),
                    ReadonlyRow('责任人', '${_info['zrr_dictText'] ?? ''}'),
                  ],
                ),
                const SectionTitle('固有风险等级'),
                _panel(Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '分析方法原则:\n\n'
                      '企业根据区域内事故发生的可能性 L 值和事故后果的严重性 S 值,'
                      '计算风险 R 值,确定区域固有风险等级\n\n'
                      '计算公式:\nR = L × S',
                      style: TextStyle(fontSize: 13, color: Color(0xFF666666)),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: _kv('L 值', _info['lvalue'])),
                      Expanded(child: _kv('S 值', _info['svalue'])),
                    ]),
                    Row(children: [
                      Expanded(child: _kv('R 值', _rValue())),
                      Expanded(
                          child: _kv('固有风险等级', _info['gyfxdj_dictText'])),
                    ]),
                  ],
                )),
                const SectionTitle('控制风险等级分析'),
                _panel(Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _kv('控制风险等级', _info['kzfxdj_dictText']),
                    _kv('所含风险点', '${_control['total'] ?? 0} 个'),
                    Row(children: [
                      Expanded(child: _kv('重大风险', _control['count1'] ?? 0)),
                      Expanded(child: _kv('较大风险', _control['count2'] ?? 0)),
                    ]),
                    Row(children: [
                      Expanded(child: _kv('一般风险', _control['count3'] ?? 0)),
                      Expanded(child: _kv('低风险', _control['count4'] ?? 0)),
                    ]),
                  ],
                )),
                const SectionTitle('风险校正因素'),
                _panel(_correct.isEmpty
                    ? const Text('无',
                        style: TextStyle(
                            fontSize: 14, color: Color(0xFF999999)))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (int i = 0; i < _correct.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                '${i + 1}. ${_correct[i]['correctiveId_dictText'] ?? ''}',
                                style: const TextStyle(
                                    fontSize: 14, color: Color(0xFF666666)),
                              ),
                            ),
                        ],
                      )),
                const SectionTitle('评价记录'),
                _panel(_records.isEmpty
                    ? const Text('暂无数据',
                        style: TextStyle(
                            fontSize: 14, color: Color(0xFF999999)))
                    : Column(
                        children: [
                          Container(
                            color: const Color(0xFFF5F5F5),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 8),
                            child: const Row(
                              children: [
                                Expanded(
                                    child: Text('评价时间',
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF333333)))),
                                Expanded(
                                    child: Text('评价人',
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF333333)))),
                                Expanded(
                                    child: Text('评价结果',
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF333333)))),
                              ],
                            ),
                          ),
                          for (final r in _records)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                      child: Text('${r['fprq'] ?? ''}',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: Color(0xFF666666)))),
                                  Expanded(
                                      child: Text(
                                          '${r['fpr_dictText'] ?? ''}',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: Color(0xFF666666)))),
                                  Expanded(
                                      child: Text(
                                          '${r['fxdj_dictText'] ?? ''}',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: Color(0xFF666666)))),
                                ],
                              ),
                            ),
                        ],
                      )),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}
