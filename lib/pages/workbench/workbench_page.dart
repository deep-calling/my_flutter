import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/home_service.dart';

class WorkbenchPage extends ConsumerStatefulWidget {
  const WorkbenchPage({super.key});

  @override
  ConsumerState<WorkbenchPage> createState() => _WorkbenchPageState();
}

class _WorkbenchPageState extends ConsumerState<WorkbenchPage> {
  Map<String, dynamic> _count = const {};
  Map<String, dynamic> _processAlarm = const {};
  Map<String, dynamic> _gasAlarm = const {};
  Map<String, dynamic> _workTicket = const {};

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadCommission(), _loadAlarm(), _loadWorkTicket()]);
  }

  Future<void> _loadCommission() async {
    try {
      final m = await ref.read(homeServiceProvider).commission();
      if (!mounted) return;
      setState(() => _count = m);
    } catch (_) {}
  }

  Future<void> _loadAlarm() async {
    try {
      final m = await ref.read(homeServiceProvider).alarmCount();
      if (!mounted) return;
      setState(() {
        _processAlarm = (m['processAlarm'] as Map?)?.cast<String, dynamic>() ??
            const {};
        _gasAlarm =
            (m['gasAlarm'] as Map?)?.cast<String, dynamic>() ?? const {};
      });
    } catch (_) {}
  }

  Future<void> _loadWorkTicket() async {
    try {
      final m = await ref.read(homeServiceProvider).workTicket();
      if (!mounted) return;
      setState(() => _workTicket = m);
    } catch (_) {}
  }

  String _s(Map<String, dynamic> src, String k) {
    final v = src[k];
    if (v == null) return '0';
    return v.toString();
  }

  void _goSensorAlarm() {
    context.push('/alarm/indicators');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('工作台'), centerTitle: true),
      body: RefreshIndicator(
        onRefresh: _loadAll,
        child: ListView(
          children: [
            const _SectionTitle('待办事项'),
            _StatGrid(entries: [
              (_s(_count, 'dangerCount'), '隐患整改'),
              (_s(_count, 'announcementCount'), '风险研判'),
              (_s(_count, 'epiInspectionCount'), '电子巡检'),
              (_s(_count, 'dangerCheckCount'), '隐患排查'),
              (_s(_count, 'examCount'), '在线考试'),
            ]),
            const _SectionTitle('工艺参数报警'),
            InkWell(
              onTap: _goSensorAlarm,
              child: _StatGrid(entries: [
                (_s(_processAlarm, 'alarmCount'), '今日报警'),
                (_s(_processAlarm, 'handled'), '已处理'),
                (_s(_processAlarm, 'untreated'), '待处理'),
              ]),
            ),
            const _SectionTitle('有毒可燃气体'),
            _StatGrid(entries: [
              (_s(_gasAlarm, 'alarmCount'), '今日报警'),
              (_s(_gasAlarm, 'handled'), '已处理'),
              (_s(_gasAlarm, 'untreated'), '待处理'),
            ]),
            const _SectionTitle('作业清单看板'),
            _WorkTicketBoard(data: _workTicket),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 18),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: Color(0xFF333333),
        ),
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.entries});
  final List<(String, String)> entries;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Row(
        children: [
          for (final e in entries)
            Expanded(
              child: Column(
                children: [
                  Text(
                    e.$1,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    e.$2,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF999999),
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

class _WorkTicketBoard extends StatelessWidget {
  const _WorkTicketBoard({required this.data});
  final Map<String, dynamic> data;

  static const _palette = <Color>[
    Color(0xFF1890FF),
    Color(0xFF2FC25B),
    Color(0xFFFACC14),
    Color(0xFF223273),
    Color(0xFF8543E0),
    Color(0xFF13C2C2),
    Color(0xFF3436C7),
    Color(0xFFF04864),
  ];

  static String _trimField(String f) {
    if (f.length <= 2) return f;
    return f.substring(0, f.length - 2);
  }

  @override
  Widget build(BuildContext context) {
    final fields = (data['fields'] as List?)?.cast<dynamic>() ?? const [];
    final sourceData =
        (data['sourceData'] as List?)?.cast<dynamic>() ?? const [];
    if (fields.isEmpty || sourceData.isEmpty) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 24),
        alignment: Alignment.center,
        child: const Text(
          '暂无作业票统计数据',
          style: TextStyle(color: Color(0xFF999999)),
        ),
      );
    }

    // 类目(横轴)= fields, 系列 = sourceData[*].name
    final labels = [for (final f in fields) _trimField(f.toString())];
    final seriesList = <_Series>[];
    for (var i = 0; i < sourceData.length; i++) {
      final s = sourceData[i];
      if (s is! Map) continue;
      final values = <double>[
        for (final f in fields)
          ((s[f] as num?)?.toDouble()) ?? 0,
      ];
      seriesList.add(_Series(
        name: '${s['name'] ?? ''}',
        color: _palette[i % _palette.length],
        values: values,
      ));
    }

    double maxY = 0;
    for (final s in seriesList) {
      for (final v in s.values) {
        if (v > maxY) maxY = v;
      }
    }
    if (maxY == 0) maxY = 1;
    maxY = (maxY * 1.2).ceilToDouble();

    final groupCount = labels.length;
    final seriesCount = seriesList.length;
    const barWidth = 8.0;
    const barSpace = 2.0;
    final groupWidth = seriesCount * barWidth + (seriesCount - 1) * barSpace;
    // 每组留 24px 间距,横向滚动以适配类目较多场景
    final chartWidth = groupCount * (groupWidth + 24) + 40;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 图例
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final s in seriesList)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: s.color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(s.name,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF666666),
                        )),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: chartWidth.clamp(
                  MediaQuery.of(context).size.width - 24,
                  double.infinity,
                ),
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: maxY,
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, gIdx, rod, rIdx) {
                          final s = seriesList[rIdx];
                          return BarTooltipItem(
                            '${s.name}\n${rod.toY.toInt()}',
                            const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (v, _) => Text(
                            v.toInt().toString(),
                            style: const TextStyle(
                                fontSize: 10, color: Color(0xFF999999)),
                          ),
                        ),
                      ),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (v, meta) {
                            final i = v.toInt();
                            if (i < 0 || i >= labels.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                labels[i],
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF666666),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => const FlLine(
                        color: Color(0xFFEEEEEE),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: [
                      for (var i = 0; i < groupCount; i++)
                        BarChartGroupData(
                          x: i,
                          barsSpace: barSpace,
                          barRods: [
                            for (var j = 0; j < seriesCount; j++)
                              BarChartRodData(
                                toY: seriesList[j].values[i],
                                color: seriesList[j].color,
                                width: barWidth,
                                borderRadius:
                                    BorderRadius.circular(2),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Series {
  const _Series({
    required this.name,
    required this.color,
    required this.values,
  });
  final String name;
  final Color color;
  final List<double> values;
}
