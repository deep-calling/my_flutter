import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/security_service.dart';
import '../../widgets/detail_widgets.dart';

enum _CardKind { emergency, know, commitment }

class _CardSpec {
  const _CardSpec({
    required this.title,
    required this.detailPath,
    required this.listRows,
    required this.detailRows,
  });
  final String title;
  final String detailPath;
  final List<(String, String)> listRows;
  final List<(String, String)> detailRows;
}

const _specs = <_CardKind, _CardSpec>{
  _CardKind.emergency: _CardSpec(
    title: '风险应急卡',
    detailPath: '/security/emergency/detail',
    listRows: [
      ('yjczkbh', '处置卡编号'),
      ('czkmc', '处置卡名称'),
      ('glfxd_dictText', '关联风险点'),
      ('gw_dictText', '关联岗位'),
      ('fxfq_dictText', '关联风险分区'),
    ],
    detailRows: [
      ('yjczkbh', '应急处置卡编号'),
      ('czkmc', '处置卡名称'),
      ('glfxd_dictText', '关联风险点'),
      ('gw_dictText', '关联岗位'),
      ('glxx', '关联信息'),
      ('fxdj_dictText', '风险等级'),
      ('zyzrr_dictText', '主要负责人'),
      ('ynbyjdh', '应内部应急电话'),
      ('wbyjdh', '外部应急电话'),
      ('xgfj', '相关附件'),
      ('sgtz', '事故特征'),
      ('whms', '危害描述'),
      ('gysm', '工艺说明'),
      ('bzsm', '步骤说明'),
    ],
  ),
  _CardKind.know: _CardSpec(
    title: '风险应知卡',
    detailPath: '/security/know/detail',
    listRows: [
      ('yzkbh', '应知卡编号'),
      ('glfxd_dictText', '关联风险点'),
      ('gw_dictText', '关联岗位'),
      ('fxfq_dictText', '关联风险分区'),
    ],
    detailRows: [
      ('yzkbh', '应知卡编号'),
      ('glfxd_dictText', '关联风险点'),
      ('gw_dictText', '关联岗位'),
      ('glxx', '关联信息'),
      ('fxfq_dictText', '关联风险分区'),
      ('fxdj_dictText', '风险等级'),
      ('aqjsbs_dictText', '安全警示'),
      ('xgfj', '相关附件'),
      ('zywlyhys', '主要危险有害因素'),
      ('ydzsgfx', '易导致事故风险'),
      ('fxgkcs', '风险管控措施'),
      ('yjczdc', '应急处置对策'),
    ],
  ),
  _CardKind.commitment: _CardSpec(
    title: '风险承诺卡',
    detailPath: '/security/commitment/detail',
    listRows: [
      ('cnkbh', '承诺卡编号'),
      ('glgw_dictText', '关联岗位'),
      ('cnr_dictText', '承诺人'),
      ('zgld_dictText', '主管领导'),
    ],
    detailRows: [
      ('cnkbh', '承诺卡编号'),
      ('shbm_dictText', '所属部门'),
      ('glgw_dictText', '关联岗位'),
      ('cnr_dictText', '承诺人'),
      ('zgld_dictText', '主管领导'),
      ('cnsx', '承诺事项'),
      ('xgfj', '相关附件'),
    ],
  ),
};

typedef _ListLoader = Future<Map<String, dynamic>> Function(
    SecurityService svc, int pageNo);
typedef _DetailLoader = Future<Map<String, dynamic>> Function(
    SecurityService svc, String id);

class _CardListPage extends ConsumerStatefulWidget {
  const _CardListPage({required this.kind, required this.load});
  final _CardKind kind;
  final _ListLoader load;

  @override
  ConsumerState<_CardListPage> createState() => _CardListPageState();
}

class _CardListPageState extends ConsumerState<_CardListPage> {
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
      final resp =
          await widget.load(ref.read(securityServiceProvider), _pageNo);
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
    final spec = _specs[widget.kind]!;
    return Scaffold(
      appBar: AppBar(title: Text(spec.title)),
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
                    onTap: () => context
                        .push('${spec.detailPath}?id=${item['id'] ?? ''}'),
                    child: Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final r in spec.listRows)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text('${r.$2}:',
                                      style: const TextStyle(
                                          color: Color(0xFF000000),
                                          fontSize: 14)),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${item[r.$1] ?? ''}',
                                      style: const TextStyle(
                                          color: Color(0xFF666666),
                                          fontSize: 14),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _CardDetailPage extends ConsumerStatefulWidget {
  const _CardDetailPage({
    required this.kind,
    required this.id,
    required this.load,
  });
  final _CardKind kind;
  final String id;
  final _DetailLoader load;

  @override
  ConsumerState<_CardDetailPage> createState() => _CardDetailPageState();
}

class _CardDetailPageState extends ConsumerState<_CardDetailPage> {
  Map<String, dynamic> _info = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data =
          await widget.load(ref.read(securityServiceProvider), widget.id);
      if (!mounted) return;
      setState(() {
        _info = data;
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
    final spec = _specs[widget.kind]!;
    return Scaffold(
      appBar: AppBar(title: Text(spec.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                DetailSection(
                  title: '基本信息',
                  rows: [
                    for (final r in spec.detailRows)
                      ReadonlyRow(r.$2, '${_info[r.$1] ?? ''}'),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

// ---- 对外导出的页面(与路由一一对应) ----

class EmergencyCardListPage extends StatelessWidget {
  const EmergencyCardListPage({super.key});
  @override
  Widget build(BuildContext context) => _CardListPage(
        kind: _CardKind.emergency,
        load: (svc, pageNo) => svc.emergencyCardList(pageNo: pageNo),
      );
}

class EmergencyCardDetailPage extends StatelessWidget {
  const EmergencyCardDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => _CardDetailPage(
        kind: _CardKind.emergency,
        id: id,
        load: (svc, i) => svc.queryEmergencyCardById(i),
      );
}

class KnowCardListPage extends StatelessWidget {
  const KnowCardListPage({super.key});
  @override
  Widget build(BuildContext context) => _CardListPage(
        kind: _CardKind.know,
        load: (svc, pageNo) => svc.knowCardList(pageNo: pageNo),
      );
}

class KnowCardDetailPage extends StatelessWidget {
  const KnowCardDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => _CardDetailPage(
        kind: _CardKind.know,
        id: id,
        load: (svc, i) => svc.queryKnowCardById(i),
      );
}

class CommitmentCardListPage extends StatelessWidget {
  const CommitmentCardListPage({super.key});
  @override
  Widget build(BuildContext context) => _CardListPage(
        kind: _CardKind.commitment,
        load: (svc, pageNo) => svc.commitmentCardList(pageNo: pageNo),
      );
}

class CommitmentCardDetailPage extends StatelessWidget {
  const CommitmentCardDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => _CardDetailPage(
        kind: _CardKind.commitment,
        id: id,
        load: (svc, i) => svc.queryCommitmentCardById(i),
      );
}
