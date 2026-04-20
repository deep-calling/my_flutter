import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../services/inspection_service.dart';
import '../../widgets/detail_widgets.dart';

/// /inspection/content — 点位检查内容页
/// 接收 item 参数(JSON 编码的点位对象,含 id / qdsj / xjzt 等)。
/// 未签到:显示扫码签到大图标 + 手动签到兜底。
/// 已签到:显示"已签到，请提交！"或"巡检点已完成！"。
/// 列表逐条勾选正常/异常,全部完成后 AppBar "提交"发起点位结论提交。
class InspectionContentPage extends ConsumerStatefulWidget {
  const InspectionContentPage({super.key, required this.itemEncoded});
  final String itemEncoded;

  @override
  ConsumerState<InspectionContentPage> createState() =>
      _InspectionContentPageState();
}

class _InspectionContentPageState extends ConsumerState<InspectionContentPage> {
  late Map<String, dynamic> _info;
  late String _recordItemId;
  final List<Map<String, dynamic>> _list = [];
  int _pageNo = 1;
  final int _pageSize = 10;
  LoadMoreStatus _status = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();

  InspectionService get _svc => ref.read(inspectionServiceProvider);

  @override
  void initState() {
    super.initState();
    _info = _decode(widget.itemEncoded);
    _recordItemId = '${_info['id'] ?? ''}';
    _sc.addListener(_onScroll);
    _loadContents(reset: true);
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Map<String, dynamic> _decode(String s) {
    // go_router 已对 queryParameters 解码一次,再做 decodeComponent 遇到中文/大数 id
    // 会让 jsonDecode 失败,导致 recordItemId 为空、contentList 返回空。
    // 先按已解码处理,失败再兜底一次 decodeComponent。
    dynamic raw;
    try {
      raw = jsonDecode(s);
    } catch (_) {
      try {
        raw = jsonDecode(Uri.decodeComponent(s));
      } catch (_) {}
    }
    if (raw is Map) return raw.cast<String, dynamic>();
    return {};
  }

  void _onScroll() {
    if (_sc.position.pixels > _sc.position.maxScrollExtent - 80 &&
        _status == LoadMoreStatus.loadmore) {
      _pageNo++;
      _loadContents();
    }
  }

  Future<void> _loadContents({bool reset = false}) async {
    if (reset) {
      setState(() {
        _list.clear();
        _pageNo = 1;
        _status = LoadMoreStatus.loading;
      });
    }
    try {
      final list = await _svc.contentList(
        recordItemId: _recordItemId,
        pageNo: _pageNo,
        pageSize: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _list.addAll(list);
        _status = list.length < _pageSize
            ? LoadMoreStatus.nomore
            : LoadMoreStatus.loadmore;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _status = LoadMoreStatus.nomore);
    }
  }

  String _nowStr() {
    final n = DateTime.now();
    String p(int v) => v.toString().padLeft(2, '0');
    return '${n.year}-${p(n.month)}-${p(n.day)} ${p(n.hour)}:${p(n.minute)}:${p(n.second)}';
  }

  Future<void> _signIn() async {
    try {
      await _svc.signIn(_recordItemId);
      if (!mounted) return;
      setState(() => _info['qdsj'] = _nowStr());
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('签到成功')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('签到失败: $e')));
    }
  }

  Future<void> _scanAndSign() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _ContentScannerPage()),
    );
    if (code == null || code.isEmpty || !mounted) return;
    try {
      await _svc.checkQRCode(
        recordItemId: _recordItemId,
        qrMessage: code,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('扫码成功!')));
      await _signIn();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('扫码校验失败: $e')));
    }
  }

  Future<void> _showCheckDialog(Map<String, dynamic> item) async {
    if (item['sfyc'] != null) return;
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('检查详情'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE0E0E0)),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('${item['jcnr'] ?? ''}'),
            ),
            if ('${item['jcbz'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('${item['jcbz']}',
                    style: const TextStyle(color: Color(0xFF666666))),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 1),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('异常'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 0),
            style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF389E0D)),
            child: const Text('正常'),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    try {
      await _svc.submitContent(
        sfyc: result,
        contentId: '${item['id'] ?? ''}',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('操作成功')));
      _loadContents(reset: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('操作失败: $e')));
    }
  }

  Future<void> _submitPoint() async {
    final unchecked = _list.where((e) => e['sfyc'] == null).toList();
    if (unchecked.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('有未检查内容，请继续检查内容!')));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('提交点位检查结果'),
        content: const Text('是否确认提交点位检查结果，提交后无法修改'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确认'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await _svc.submitItem(_recordItemId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('提交成功')));
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) context.pop();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('提交失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final xjzt = '${_info['xjzt'] ?? ''}';
    final signed = '${_info['qdsj'] ?? ''}'.isNotEmpty;
    final canSubmit = xjzt != '2';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(
        title: const Text('任务详情'),
        actions: [
          if (canSubmit)
            TextButton(
              onPressed: _submitPoint,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('提交'),
            ),
        ],
      ),
      body: ListView(
        controller: _sc,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _buildSignArea(signed, xjzt),
          const SizedBox(height: 6),
          if (_list.isEmpty && _status == LoadMoreStatus.nomore)
            const EmptyView(text: '暂无检查内容')
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Column(
                children: [
                  for (final it in _list) _contentCard(it),
                  LoadMoreFooter(status: _status),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSignArea(bool signed, String xjzt) {
    if (signed) {
      final msg = xjzt == '2' ? '巡检点已完成！' : '已签到，请提交！';
      return Padding(
        padding: const EdgeInsets.fromLTRB(30, 30, 30, 10),
        child: ElevatedButton(
          onPressed: null,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 44),
            disabledBackgroundColor: Theme.of(context).colorScheme.primary,
            disabledForegroundColor: Colors.white,
          ),
          child: Text(msg),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 30, 30, 10),
      child: Column(
        children: [
          GestureDetector(
            onTap: _scanAndSign,
            child: const Icon(
              Icons.qr_code_scanner,
              size: 90,
              color: Color(0xFF027EFF),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _scanAndSign,
            icon: const Icon(Icons.qr_code_scanner, size: 18),
            label: const Text('扫码签到'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 42),
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _signIn,
            icon: const Icon(Icons.check_circle_outline, size: 18),
            label: const Text('手动签到'),
            style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF666666)),
          ),
        ],
      ),
    );
  }

  Widget _contentCard(Map<String, dynamic> item) {
    final jczt = '${item['jczt'] ?? ''}';
    final sfyc = item['sfyc'];
    final sfycText = '${item['sfyc_dictText'] ?? ''}';
    return GestureDetector(
      onTap: () => _showCheckDialog(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${item['jcnr'] ?? ''}',
                style:
                    const TextStyle(fontSize: 15, color: Color(0xFF333333))),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${item['jczt_dictText'] ?? ''}',
                  style: TextStyle(
                    fontSize: 13,
                    color: jczt == '1'
                        ? const Color(0xFF027EFF)
                        : const Color(0xFF389E0D),
                  ),
                ),
                if (sfyc != null)
                  Text(
                    sfycText,
                    style: TextStyle(
                      fontSize: 13,
                      color: sfyc == 0 || sfyc == '0'
                          ? const Color(0xFF389E0D)
                          : const Color(0xFFfa3534),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ContentScannerPage extends StatefulWidget {
  const _ContentScannerPage();
  @override
  State<_ContentScannerPage> createState() => _ContentScannerPageState();
}

class _ContentScannerPageState extends State<_ContentScannerPage> {
  final MobileScannerController _ctl = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _returned = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('扫码签到'),
        actions: [
          IconButton(
            onPressed: () => _ctl.toggleTorch(),
            icon: const Icon(Icons.flash_on),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _ctl,
            onDetect: (capture) {
              if (_returned) return;
              final code = capture.barcodes.isEmpty
                  ? null
                  : capture.barcodes.first.rawValue;
              if (code == null || code.isEmpty) return;
              _returned = true;
              Navigator.of(context).pop(code);
            },
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: 48),
              child: Text(
                '请将二维码置于取景框内',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
