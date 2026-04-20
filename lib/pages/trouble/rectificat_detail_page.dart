import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/trouble_service.dart';
import '../../widgets/detail_widgets.dart';
import '../../widgets/image_upload.dart';

class RectificatDetailPage extends ConsumerStatefulWidget {
  const RectificatDetailPage({
    super.key,
    required this.moduleType,
    required this.id,
  });
  final String moduleType;
  final String id;

  @override
  ConsumerState<RectificatDetailPage> createState() =>
      _RectificatDetailPageState();
}

class _RectificatDetailPageState
    extends ConsumerState<RectificatDetailPage> {
  Map<String, dynamic> _info = {};
  bool _loading = true;
  bool _canZg = false;
  bool _canYs = false;

  String get _pathPrefix =>
      widget.moduleType == 'bbzrz' ? '/troublebbzrz' : '/trouble';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final svc = ref.read(troubleServiceProvider);
    try {
      final detail = await svc.rectDetail(widget.id);
      final recStatus = detail['recStatus']?.toString() ?? '';
      bool canZg = false;
      bool canYs = false;
      if (recStatus == '3') {
        canZg = await svc.checkZgr(widget.id);
      } else if (recStatus == '4') {
        canYs = await svc.checkYsr(widget.id);
      }
      if (!mounted) return;
      setState(() {
        _info = detail;
        _canZg = canZg;
        _canYs = canYs;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('加载失败: $e')));
    }
  }

  String _s(String k) {
    final v = _info[k];
    return v?.toString() ?? '';
  }

  List<String> _photos(String key) {
    final raw = _info[key]?.toString() ?? '';
    return raw.split(',').where((e) => e.trim().isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('隐患整改'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 100),
                children: [
                  _StepBar(recStatus: _s('recStatus')),
                  DetailSection(
                    title: '整改通知单',
                    rows: [
                      ReadonlyRow('整改单编号', _s('zgdbh')),
                      ReadonlyRow('整改标题', _s('zgbt')),
                      ReadonlyRow('风险分析对象',
                          _s('riskAnalysisObjectId_dictText')),
                      ReadonlyRow('风险管控措施',
                          _s('riskManageMeasureId_dictText')),
                      ReadonlyRow('隐患级别', _s('yhjb_dictText')),
                      ReadonlyRow('登记时间', _s('djsj')),
                      ReadonlyRow('发现人', _s('fxr_dictText')),
                      ReadonlyRow('隐患来源', _s('jclyfl_dictText')),
                      ReadonlyRow('治理类型', _s('zllx_dictText')),
                      ReadonlyRow('隐患类型', _s('zyfl_dictText')),
                      ReadonlyRow('隐患描述', _s('yhms')),
                      ReadonlyRow('整改责任人', _s('zrr_dictText')),
                      ReadonlyRow('隐患治理期限', _s('yqzgwcrq')),
                      ReadonlyRow('备注', _s('bz')),
                      _PhotosRow(label: '上传相关照片', paths: _photos('scxgzp')),
                    ],
                  ),
                  DetailSection(
                    title: '隐患整改报告',
                    rows: [
                      ReadonlyRow('整改完成日期', _s('zgwcrq')),
                      ReadonlyRow('治理资金', _s('zlzj')),
                      ReadonlyRow('整改人', _s('zrr_dictText')),
                      ReadonlyRow('填报日期', _s('tbrq')),
                      ReadonlyRow('整改情况', _s('zgqk')),
                      ReadonlyRow('原因分析', _s('yyfx')),
                      _PhotosRow(label: '整改相关照片', paths: _photos('zgxgzp')),
                    ],
                  ),
                  DetailSection(
                    title: '问题验证',
                    rows: [
                      ReadonlyRow('验收人', _s('ysr_dictText')),
                      ReadonlyRow('确认日期', _s('qrrq')),
                      ReadonlyRow('确认结果', _s('qrjg_dictText')),
                    ],
                  ),
                ],
              ),
            ),
      bottomNavigationBar: _loading
          ? null
          : _buildActionBar(),
    );
  }

  Widget? _buildActionBar() {
    final List<Widget> btns = [];
    if (_canZg) {
      btns.add(Expanded(
        child: ElevatedButton(
          onPressed: () => context.push(
            '$_pathPrefix/rectificat/deal_zg?id=${widget.id}',
          ),
          child: const Text('整改处理'),
        ),
      ));
    }
    if (_canYs) {
      btns.add(Expanded(
        child: ElevatedButton(
          onPressed: () => context.push(
            '$_pathPrefix/rectificat/deal_ys?id=${widget.id}',
          ),
          child: const Text('验收处理'),
        ),
      ));
    }
    if (btns.isEmpty) return null;
    return SafeArea(
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            for (int i = 0; i < btns.length; i++) ...[
              if (i != 0) const SizedBox(width: 12),
              btns[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _StepBar extends StatelessWidget {
  const _StepBar({required this.recStatus});
  final String recStatus;

  @override
  Widget build(BuildContext context) {
    int idx = 0;
    if (recStatus == '3') {
      idx = 1;
    } else if (recStatus == '4') {
      idx = 2;
    } else if (recStatus == '5' || recStatus == '6') {
      idx = 3;
    }
    const steps = ['整改通知', '隐患整改', '问题验证'];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Row(
        children: [
          for (int i = 0; i < steps.length; i++)
            Expanded(
              child: Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i <= idx
                          ? const Color(0xFF2979FF)
                          : const Color(0xFFDDDDDD),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    steps[i],
                    style: TextStyle(
                      fontSize: 12,
                      color: i <= idx
                          ? const Color(0xFF2979FF)
                          : const Color(0xFF999999),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PhotosRow extends StatelessWidget {
  const _PhotosRow({required this.label, required this.paths});
  final String label;
  final List<String> paths;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, color: Color(0xFF333333)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ImageGalleryReadonly(paths: paths),
          ),
        ],
      ),
    );
  }
}
