import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/inspection_service.dart';
import '../../widgets/detail_widgets.dart';
import '../../widgets/image_upload.dart';

/// /inspection/detail — 巡检任务详情页
/// xjzt:1 待巡检 / 2 已巡检 / 3 巡检中
class InspectionDetailPage extends ConsumerStatefulWidget {
  const InspectionDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<InspectionDetailPage> createState() =>
      _InspectionDetailPageState();
}

class _InspectionDetailPageState extends ConsumerState<InspectionDetailPage> {
  Map<String, dynamic> _info = {};
  Map<String, dynamic> _counts = {};
  final List<Map<String, dynamic>> _points = [];
  int _pointPageNo = 1;
  final int _pageSize = 10;
  bool _loading = true;
  LoadMoreStatus _pointStatus = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();

  InspectionService get _svc => ref.read(inspectionServiceProvider);

  String get _xjzt => '${_info['xjzt'] ?? '1'}';

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    _loadAll();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_sc.position.pixels > _sc.position.maxScrollExtent - 80 &&
        _pointStatus == LoadMoreStatus.loadmore) {
      _pointPageNo++;
      _loadPoints();
    }
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final info = await _svc.recordDetail(widget.id);
      Map<String, dynamic> counts = {};
      try {
        counts = await _svc.recordCount(widget.id);
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _info = info;
        _counts = counts;
        _loading = false;
        _points.clear();
        _pointPageNo = 1;
      });
      if (_xjzt != '1') {
        await _loadPoints(reset: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('加载失败: $e')),
      );
    }
  }

  Future<void> _loadPoints({bool reset = false}) async {
    if (reset) {
      setState(() {
        _points.clear();
        _pointPageNo = 1;
        _pointStatus = LoadMoreStatus.loading;
      });
    }
    try {
      final list = await _svc.itemList(
        recordId: widget.id,
        pageNo: _pointPageNo,
        pageSize: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _points.addAll(list);
        _pointStatus = list.length < _pageSize
            ? LoadMoreStatus.nomore
            : LoadMoreStatus.loadmore;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _pointStatus = LoadMoreStatus.nomore);
    }
  }

  Future<void> _startRecord() async {
    try {
      await _svc.startRecord(widget.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('开始巡检')));
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('操作失败: $e')),
      );
    }
  }

  Future<void> _submitFinish() async {
    final jcjlCtrl = TextEditingController();
    final uploadKey = GlobalKey<ImageUploadState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('提交巡检任务'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '* 排查结论',
                style: TextStyle(color: Colors.red, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: jcjlCtrl,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(
                  hintText: '请输入排查结论',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              const Text('上传照片', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              ImageUpload(key: uploadKey, maxCount: 9),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('提交'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final jcjl = jcjlCtrl.text.trim();
    if (jcjl.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请输入检查结论')));
      return;
    }
    try {
      final xczp = uploadKey.currentState?.paths.join(',') ?? '';
      await _svc.checkFinish(id: widget.id, jcjl: jcjl, xczp: xczp);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('提交成功')));
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('提交失败: $e')));
    }
  }

  Future<void> _reportHazard() async {
    final yhbzCtrl = TextEditingController();
    final uploadKey = GlobalKey<ImageUploadState>();
    final now = DateTime.now();
    final fxsj =
        '${now.year}-${_pad(now.month)}-${_pad(now.day)} ${_pad(now.hour)}:${_pad(now.minute)}:${_pad(now.second)}';
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Center(
              child: Text(
                '隐患上报',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const SizedBox(width: 90, child: Text('发现时间')),
                Expanded(child: Text(fxsj,
                    style: const TextStyle(color: Color(0xFF666666)))),
              ],
            ),
            const SizedBox(height: 12),
            const Text('* 隐患备注',
                style: TextStyle(color: Colors.red, fontSize: 13)),
            const SizedBox(height: 6),
            TextField(
              controller: yhbzCtrl,
              maxLines: 3,
              maxLength: 300,
              decoration: const InputDecoration(
                hintText: '请输入隐患备注',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            const Text('现场照片', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            ImageUpload(key: uploadKey, maxCount: 9),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('提交'),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final yhbz = yhbzCtrl.text.trim();
    if (yhbz.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请填写隐患备注')));
      return;
    }
    try {
      final xczp = uploadKey.currentState?.paths.join(',') ?? '';
      await _svc.epiReport(
        recordId: widget.id,
        fxsj: fxsj,
        yhbz: yhbz,
        xczp: xczp,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('上报成功')));
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('上报失败: $e')));
    }
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  void _goContent(Map<String, dynamic> item) {
    final encoded = Uri.encodeComponent(jsonEncode(item));
    context.push('/inspection/content?item=$encoded');
  }

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[];
    if (_xjzt == '3') {
      actions.add(TextButton(
        onPressed: _submitFinish,
        style: TextButton.styleFrom(foregroundColor: Colors.white),
        child: const Text('提交'),
      ));
    }
    if ('${_info['sfyyc'] ?? ''}' == '1' &&
        '${_info['yhsbzt'] ?? ''}' != '2') {
      actions.add(TextButton(
        onPressed: _reportHazard,
        style: TextButton.styleFrom(foregroundColor: Colors.white),
        child: const Text('隐患上报'),
      ));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(
        title: const Text('任务详情'),
        actions: actions,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              controller: _sc,
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _StepsBar(xjzt: _xjzt),
                const SizedBox(height: 12),
                _buildInfoCard(),
                const SizedBox(height: 12),
                _buildStatsCard(),
                if (_xjzt != '1') _buildPointsSection(),
                if (_xjzt == '1') _buildStartButton(),
              ],
            ),
    );
  }

  Widget _buildInfoCard() {
    final rows = <Widget>[
      _kv('巡检生产区域', _info['xjscqy']),
      _kv('巡检对象类型', _info['jcdxlx_dictText']),
      _kv('计划检查时间', _info['jhjcsj']),
    ];
    if (_xjzt == '2') {
      rows.addAll([
        _kv('巡检开始时间', _info['xjkssj']),
        _kv('巡检结束时间', _info['xjjssj']),
        _kv('检查结论', _info['jcjl']),
      ]);
    }
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          ...rows,
          if (_xjzt == '2') _buildPhotos(),
        ],
      ),
    );
  }

  Widget _buildPhotos() {
    final xczp = '${_info['xczp'] ?? ''}';
    final list = xczp.isEmpty ? <String>[] : xczp.split(',').where((e) => e.isNotEmpty).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: 90,
            child: Text('现场照片',
                style: TextStyle(fontSize: 14, color: Color(0xFF333333))),
          ),
          Expanded(child: ImageGalleryReadonly(paths: list)),
        ],
      ),
    );
  }

  Widget _kv(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label,
                style: const TextStyle(fontSize: 14, color: Color(0xFF333333))),
          ),
          Expanded(
            child: Text(
              '${value ?? ''}'.isEmpty ? '--' : '${value ?? ''}',
              style:
                  const TextStyle(fontSize: 14, color: Color(0xFF666666)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    final items = [
      ('未巡检点位', _counts['toDoItemCount']),
      ('已巡检点位', _counts['finishItemCount']),
      ('未检查内容', _counts['toDoContentCount']),
      ('已检查内容', _counts['finishContentCount']),
    ];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
      child: Column(
        children: [
          const Text('巡检统计',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF020E0F))),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _statCard(items[0].$1, items[0].$2)),
            const SizedBox(width: 10),
            Expanded(child: _statCard(items[1].$1, items[1].$2)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _statCard(items[2].$1, items[2].$2)),
            const SizedBox(width: 10),
            Expanded(child: _statCard(items[3].$1, items[3].$2)),
          ]),
        ],
      ),
    );
  }

  Widget _statCard(String label, dynamic value) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 14, color: Color(0xFF333333))),
          const SizedBox(height: 4),
          Text(
            '${value ?? 0}',
            style: const TextStyle(
                fontSize: 22,
                color: Color(0xFF027EFF),
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildPointsSection() {
    if (_points.isEmpty && _pointStatus == LoadMoreStatus.nomore) {
      return const Padding(
        padding: EdgeInsets.only(top: 30),
        child: EmptyView(text: '暂无点位'),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
      child: Column(
        children: [
          for (final p in _points) _PointCard(
                item: p,
                onTap: () => _goContent(p),
              ),
          LoadMoreFooter(status: _pointStatus),
        ],
      ),
    );
  }

  Widget _buildStartButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 40, 40, 0),
      child: ElevatedButton(
        onPressed: _startRecord,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 44),
        ),
        child: const Text('开始巡检'),
      ),
    );
  }
}

class _StepsBar extends StatelessWidget {
  const _StepsBar({required this.xjzt});
  final String xjzt;

  @override
  Widget build(BuildContext context) {
    // 1=待巡检(step0), 3=巡检中(step1), 2=已巡检(step2)
    final active = switch (xjzt) {
      '2' => 2,
      '3' => 1,
      _ => 0,
    };
    const steps = ['任务生成', '任务中', '任务完成'];
    const activeColor = Color(0xFF2979FF);
    const inactive = Color(0xFFBDBDBD);
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (int i = 0; i < steps.length; i++) ...[
            Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= active ? activeColor : inactive,
                  ),
                  child: Text('${i + 1}',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 12)),
                ),
                const SizedBox(height: 6),
                Text(steps[i],
                    style: TextStyle(
                        fontSize: 11,
                        color: i <= active ? activeColor : inactive)),
              ],
            ),
            if (i < steps.length - 1)
              Container(
                width: 40,
                height: 2,
                margin: const EdgeInsets.only(bottom: 18),
                color: i < active ? activeColor : const Color(0xFFDCDCDC),
              ),
          ],
        ],
      ),
    );
  }
}

class _PointCard extends StatelessWidget {
  const _PointCard({required this.item, required this.onTap});
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final xjzt = '${item['xjzt'] ?? ''}';
    final done = xjzt == '2';
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${item['dwmc'] ?? ''}',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF020E0F)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                Text(done ? '已检查' : '待检查',
                    style: TextStyle(
                        fontSize: 13,
                        color: done
                            ? const Color(0xFF389E0D)
                            : const Color(0xFF027EFF))),
                const Icon(Icons.chevron_right,
                    color: Color(0xFFBDBDBD), size: 18),
              ],
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _row('点位编号', item['dwbh'])),
              Expanded(child: _row('所在部门', item['ssbm_dictText'])),
            ]),
            const SizedBox(height: 4),
            _row('所属设备类型', item['sbsslx_dictText']),
            const SizedBox(height: 4),
            _row('所属设备设施', item['sssbss']),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, dynamic value) {
    final v = '${value ?? ''}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label:',
            style: const TextStyle(fontSize: 13, color: Color(0xFF333333))),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            v.isEmpty ? '--' : v,
            style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
