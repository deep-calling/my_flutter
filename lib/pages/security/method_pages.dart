import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/security_service.dart';
import '../../widgets/detail_widgets.dart';

/// /security/method — 中间页:按 method 类型展示 hazop/jha/lopa/scl 条目。
/// from=1(管控)可下钻详情;from=2(辨识)仅展示。
class SecurityMethodPage extends ConsumerStatefulWidget {
  const SecurityMethodPage({
    super.key,
    required this.id,
    required this.method,
    required this.from,
  });
  final String id;
  final String method;
  final String from;

  @override
  ConsumerState<SecurityMethodPage> createState() => _SecurityMethodPageState();
}

class _SecurityMethodPageState extends ConsumerState<SecurityMethodPage> {
  List<Map<String, dynamic>> _data = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await ref
          .read(securityServiceProvider)
          .queryMethodData(method: widget.method, id: widget.id);
      if (!mounted) return;
      setState(() {
        _data = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('加载失败: $e')));
    }
  }

  void _goDetail(String itemId) {
    if (widget.from == '2') return;
    context.push(
        '/security/method/detail?id=$itemId&method=${widget.method}');
  }

  Widget _card(List<(String, String)> fields, Map<String, dynamic> item) {
    return InkWell(
      onTap: () => _goDetail('${item['id'] ?? ''}'),
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final f in fields)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${f.$1}:',
                        style: const TextStyle(
                            color: Color(0xFF666666), fontSize: 14)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${item[f.$2] ?? ''}',
                        style: const TextStyle(
                            color: Color(0xFF000000), fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<(String, String)> fields;
    switch (widget.method.toLowerCase()) {
      case 'lopa':
        fields = const [('场景', 'cj'), ('后果', 'hg')];
        break;
      case 'hazop':
        fields = const [
          ('引导词', 'ydc'),
          ('偏差', 'pc'),
          ('后果', 'hg'),
        ];
        break;
      case 'jha':
        fields = const [
          ('风险源或潜在事件', 'eventId_dictText'),
          ('可能发生的事故类型及后果', 'knfsdsglxjhg_dictText'),
        ];
        break;
      case 'scl':
      default:
        fields = const [
          ('标准', 'bzId_dictText'),
          ('不符合标准情况及后果', 'bfhbzqkjhg_dictText'),
        ];
    }

    return Scaffold(
      appBar: AppBar(title: const Text('风险分析结果')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _data.isEmpty
              ? ListView(children: const [EmptyView()])
              : ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: [for (final item in _data) _card(fields, item)],
                ),
    );
  }
}

/// /security/method/detail — 单条 method 记录详情(风险评价 + 现有控制措施 + 建议新增措施)
class SecurityMethodDetailPage extends ConsumerStatefulWidget {
  const SecurityMethodDetailPage({
    super.key,
    required this.id,
    required this.method,
  });
  final String id;
  final String method;

  @override
  ConsumerState<SecurityMethodDetailPage> createState() =>
      _SecurityMethodDetailPageState();
}

class _SecurityMethodDetailPageState
    extends ConsumerState<SecurityMethodDetailPage> {
  Map<String, dynamic> _info = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await ref
          .read(securityServiceProvider)
          .queryMethodPageById(method: widget.method, id: widget.id);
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

  Widget _kv(String label, dynamic value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label:',
                style: const TextStyle(fontSize: 14, color: Color(0xFF333333))),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${value ?? ''}',
                style:
                    const TextStyle(fontSize: 14, color: Color(0xFF666666)),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final fxfj = _info['fxfj'] ?? _info['fxz'];
    return Scaffold(
      appBar: AppBar(title: const Text('风险分析结果详情')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                const SectionTitle('风险评价'),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                  child: Column(
                    children: [
                      Row(children: [
                        Expanded(child: _kv('可能性', _info['knx'])),
                        Expanded(child: _kv('严重性', _info['yzx'])),
                      ]),
                      Row(children: [
                        Expanded(child: _kv('风险值', _info['fxz'])),
                        Expanded(child: _kv('评价级别', _info['pjjb'])),
                      ]),
                      Row(children: [
                        Expanded(child: _kv('风险级别', _info['fxz'])),
                        Expanded(child: _kv('风险分级', fxfj)),
                      ]),
                      _kv('管控级别', _info['gkjb']),
                    ],
                  ),
                ),
                const SectionTitle('现有控制措施'),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                  child: Column(
                    children: [
                      _kv('工程技术措施', _info['gcjscs']),
                      _kv('管理措施', _info['glcs']),
                      _kv('培训教育措施', _info['pxjycs']),
                      _kv('个体防护措施', _info['gtfhcs']),
                      _kv('应急处置措施', _info['yjczcs']),
                    ],
                  ),
                ),
                const SectionTitle('建议新增(改进)措施'),
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Text(
                    '${_info['jyxzcs'] ?? '无'}',
                    style: const TextStyle(
                        fontSize: 14, color: Color(0xFF666666)),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}
