import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/security_service.dart';
import '../../widgets/detail_widgets.dart';

/// 管控清单 / 辨识清单:卡片结构一致,详情一致,仅跳 method 时带不同 `from`。
enum _ListKind { controls, identify }

class _RiskListPage extends ConsumerStatefulWidget {
  const _RiskListPage({required this.kind});
  final _ListKind kind;

  @override
  ConsumerState<_RiskListPage> createState() => _RiskListPageState();
}

class _RiskListPageState extends ConsumerState<_RiskListPage> {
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
      final svc = ref.read(securityServiceProvider);
      final resp = widget.kind == _ListKind.controls
          ? await svc.controlList(pageNo: _pageNo)
          : await svc.identifyList(pageNo: _pageNo);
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
    final title = widget.kind == _ListKind.controls ? '管控清单' : '辨识清单';
    final detailPath = widget.kind == _ListKind.controls
        ? '/security/controls/detail'
        : '/security/identify/detail';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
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
                    onTap: () =>
                        context.push('$detailPath?id=${item['id'] ?? ''}'),
                    child: _riskPointCard(item),
                  );
                },
              ),
      ),
    );
  }
}

Widget _riskPointCard(Map<String, dynamic> item) {
  Widget full(String l, dynamic v) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$l:',
                style: const TextStyle(color: Color(0xFF333333), fontSize: 14)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${v ?? ''}',
                style: const TextStyle(color: Color(0xFF666666), fontSize: 14),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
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
                  style:
                      const TextStyle(color: Color(0xFF333333), fontSize: 14)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${v ?? ''}',
                  style: const TextStyle(
                      color: Color(0xFF666666), fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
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

/// 管控/辨识清单详情 — 展示"风险分析结果"条目,点击进入 method 页面。
/// uniapp 用 from=1(管控) / from=2(辨识) — 辨识清单不可下钻。
class _RiskListDetailPage extends ConsumerStatefulWidget {
  const _RiskListDetailPage({required this.id, required this.from});
  final String id;
  final String from;

  @override
  ConsumerState<_RiskListDetailPage> createState() =>
      _RiskListDetailPageState();
}

class _RiskListDetailPageState extends ConsumerState<_RiskListDetailPage> {
  String _title = '';
  String _method = '';
  String _dataIndex = '';
  List<Map<String, dynamic>> _list = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final resp = await ref
          .read(securityServiceProvider)
          .queryIdentifyById(widget.id);
      if (!mounted) return;
      setState(() {
        _title = '${resp['title'] ?? ''}';
        _method = '${resp['method'] ?? ''}';
        _dataIndex = '${resp['dataIndex'] ?? ''}';
        _list = (resp['list'] as List? ?? [])
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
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
      appBar: AppBar(title: const Text('风险辨识清单详情')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                const SectionTitle('风险分析结果'),
                Container(
                  color: Colors.white,
                  child: Column(
                    children: _list.isEmpty
                        ? const [EmptyView(text: '暂无数据')]
                        : [
                            for (final item in _list)
                              InkWell(
                                onTap: widget.from == '2'
                                    ? null
                                    : () {
                                        final id = item['id'] ?? '';
                                        context.push(
                                            '/security/method?id=$id&method=$_method&from=${widget.from}');
                                      },
                                child: Container(
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                          color: Color(0xFFF0F0F0)),
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _title.isEmpty ? '详情' : _title,
                                          style: const TextStyle(
                                              fontSize: 14,
                                              color: Color(0xFF333333)),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          '${item[_dataIndex] ?? '--'}',
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                              fontSize: 14,
                                              color: Color(0xFF666666)),
                                        ),
                                      ),
                                      if (widget.from != '2')
                                        const Icon(Icons.chevron_right,
                                            color: Color(0xFFCCCCCC)),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

// 对外导出 ---

class ControlsListPage extends StatelessWidget {
  const ControlsListPage({super.key});
  @override
  Widget build(BuildContext context) => const _RiskListPage(kind: _ListKind.controls);
}

class ControlsDetailPage extends StatelessWidget {
  const ControlsDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) =>
      _RiskListDetailPage(id: id, from: '1');
}

class IdentifyListPage extends StatelessWidget {
  const IdentifyListPage({super.key});
  @override
  Widget build(BuildContext context) => const _RiskListPage(kind: _ListKind.identify);
}

class IdentifyDetailPage extends StatelessWidget {
  const IdentifyDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) =>
      _RiskListDetailPage(id: id, from: '2');
}
