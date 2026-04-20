import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/train_service.dart';
import '../../widgets/detail_widgets.dart';

/// /train/results — 考试结果页
class TrainResultsPage extends ConsumerStatefulWidget {
  const TrainResultsPage({
    super.key,
    required this.examId,
    required this.examType,
    required this.resultId,
  });

  final String examId;
  final String examType;
  final String resultId;

  @override
  ConsumerState<TrainResultsPage> createState() => _TrainResultsPageState();
}

class _TrainResultsPageState extends ConsumerState<TrainResultsPage> {
  bool _loading = true;
  int _score = 0;
  int _passingScore = 0;
  String _jggbfs = '2';
  String _message = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await ref.read(trainServiceProvider).examDetails(
            examId: widget.examId,
            resultId: widget.examType == '1' ? widget.resultId : null,
          );
      _score = int.tryParse('${d['score'] ?? 0}') ?? 0;
      _passingScore = int.tryParse('${d['passingScore'] ?? 0}') ?? 0;
      final exam = d['exam'];
      if (exam is Map) {
        _jggbfs = exam['jggbfs']?.toString() ?? '2';
      }
    } catch (e) {
      _message = '加载失败: $e';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isPass = _score >= _passingScore;
    final showScore = _jggbfs != '1';
    String label;
    IconData icon;
    Color color;
    if (!showScore) {
      label = '恭喜您,完成考试!';
      icon = Icons.check_circle;
      color = const Color(0xFF43A047);
    } else if (isPass) {
      label = '顺利通过';
      icon = Icons.check_circle;
      color = const Color(0xFF43A047);
    } else {
      label = '还需继续努力';
      icon = Icons.cancel;
      color = const Color(0xFFE53935);
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
          title: const Text('考试结果'),
          centerTitle: true,
          automaticallyImplyLeading: false),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                Icon(icon, size: 64, color: color),
                const SizedBox(height: 16),
                if (showScore)
                  Text('$_score',
                      style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: color)),
                const SizedBox(height: 8),
                Text(label, style: TextStyle(fontSize: 16, color: color)),
                if (_message.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(_message,
                        style: const TextStyle(color: Color(0xFF999999))),
                  ),
                const SizedBox(height: 40),
                SizedBox(
                  width: 200,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      // 考试完成后返回列表(跳过 exam 页)
                      context.go(
                          widget.examType == '1' ? '/train/brush' : '/train/test');
                    },
                    child: const Text('返回'),
                  ),
                ),
              ],
            ),
    );
  }
}

/// /train/details — 考试详情(含成绩 + 查看试卷按钮)
class TrainDetailsPage extends ConsumerStatefulWidget {
  const TrainDetailsPage({
    super.key,
    required this.examId,
    required this.examType,
    required this.resultId,
  });

  final String examId;
  final String examType;
  final String resultId;

  @override
  ConsumerState<TrainDetailsPage> createState() => _TrainDetailsPageState();
}

class _TrainDetailsPageState extends ConsumerState<TrainDetailsPage> {
  bool _loading = true;
  int _score = 0;
  int _passingScore = 0;
  Map<String, dynamic> _exam = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await ref.read(trainServiceProvider).examDetails(
            examId: widget.examId,
            resultId: widget.examType == '1' ? widget.resultId : null,
          );
      _score = int.tryParse('${d['score'] ?? 0}') ?? 0;
      _passingScore = int.tryParse('${d['passingScore'] ?? 0}') ?? 0;
      final exam = d['exam'];
      if (exam is Map) _exam = exam.cast<String, dynamic>();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('加载失败: $e')));
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final jggbfs = _exam['jggbfs']?.toString() ?? '2';
    final showScore = jggbfs != '1';
    final isPass = _score >= _passingScore;
    final color = isPass
        ? const Color(0xFF43A047)
        : const Color(0xFFE53935);
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('考试详情'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Container(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(20),
                  alignment: Alignment.center,
                  child: showScore
                      ? Column(
                          children: [
                            Text('$_score',
                                style: TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                    color: color)),
                            const SizedBox(height: 4),
                            Text(isPass ? '顺利通过' : '还需继续努力',
                                style: TextStyle(
                                    fontSize: 16, color: color)),
                            const SizedBox(height: 4),
                            Text('及格分:$_passingScore',
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF999999))),
                          ],
                        )
                      : Column(
                          children: const [
                            Icon(Icons.check_circle,
                                size: 48, color: Color(0xFF43A047)),
                            SizedBox(height: 8),
                            Text('已完成考试',
                                style: TextStyle(
                                    fontSize: 16, color: Color(0xFF43A047))),
                          ],
                        ),
                ),
                DetailSection(title: '考试信息', rows: [
                  ReadonlyRow('考试名称', '${_exam['ksmc'] ?? ''}'),
                  ReadonlyRow('制定部门', '${_exam['zdbm'] ?? ''}'),
                  ReadonlyRow('制定人', '${_exam['zdr'] ?? ''}'),
                  ReadonlyRow('开始时间', '${_exam['beginTime'] ?? ''}'),
                  ReadonlyRow('结束时间', '${_exam['endTime'] ?? ''}'),
                ]),
                const SizedBox(height: 20),
              ],
            ),
      bottomNavigationBar: jggbfs == '3'
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      // 公布答案和结果:跳试卷解析
                      final query = <String, String>{};
                      if (widget.examType == '1') {
                        query['resultId'] = widget.resultId;
                      } else {
                        query['examId'] = widget.examId;
                        query['resultId'] = widget.resultId;
                      }
                      final q = Uri(queryParameters: query).query;
                      context.push('/train/info?$q');
                    },
                    child: const Text('查看试卷'),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

/// /train/info — 试卷解析(答案 + 解析)
class TrainInfoPage extends ConsumerStatefulWidget {
  const TrainInfoPage({super.key, this.examId = '', this.resultId = ''});
  final String examId;
  final String resultId;

  @override
  ConsumerState<TrainInfoPage> createState() => _TrainInfoPageState();
}

class _TrainInfoPageState extends ConsumerState<TrainInfoPage> {
  static const _typeMap = {'1': '是非题', '2': '单选题', '3': '多选题'};

  int _pageNo = 1;
  final int _pageSize = 10;
  final List<Map<String, dynamic>> _records = [];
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
      final s = ref.read(trainServiceProvider);
      final res = (widget.resultId.isNotEmpty && widget.examId.isEmpty)
          ? await s.brushItemDetails(
              resultId: widget.resultId,
              pageNo: _pageNo,
              pageSize: _pageSize)
          : await s.examItemDetails(
              examId: widget.examId,
              resultId: widget.resultId,
              pageNo: _pageNo,
              pageSize: _pageSize);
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
      appBar: AppBar(title: const Text('试卷解析'), centerTitle: true),
      body: _records.isEmpty && _status == LoadMoreStatus.nomore
          ? const EmptyView()
          : ListView.builder(
              controller: _sc,
              padding: const EdgeInsets.all(8),
              itemCount: _records.length + 1,
              itemBuilder: (ctx, i) {
                if (i == _records.length) {
                  return LoadMoreFooter(status: _status);
                }
                return _QuestionCard(
                  item: _records[i],
                  num: i + 1,
                  typeMap: _typeMap,
                );
              },
            ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.item,
    required this.num,
    required this.typeMap,
  });

  final Map<String, dynamic> item;
  final int num;
  final Map<String, String> typeMap;

  @override
  Widget build(BuildContext context) {
    final qType = item['type']?.toString() ?? '';
    final typeText = typeMap[qType] ?? '';
    final isCorrect = '${item['result'] ?? ''}' == '1';
    final options = (item['options'] as List?) ?? const [];
    final correct = item['correct']?.toString() ?? '';
    final answer = item['answer']?.toString() ?? '';
    final analysis = item['analysis']?.toString() ?? '';
    final correctSet = correct.split(',').toSet();
    final answerSet = answer.split(',').toSet();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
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
                child: Text('$num. [$typeText]',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w500)),
              ),
              Icon(
                isCorrect ? Icons.check_circle : Icons.cancel,
                size: 20,
                color: isCorrect
                    ? const Color(0xFF43A047)
                    : const Color(0xFFE53935),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${item['content'] ?? ''}',
              style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 6),
          for (final o in options.whereType<Map>())
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                '${o['xx']}. ${o['xxnr'] ?? ''}',
                style: TextStyle(
                  fontSize: 14,
                  color: answerSet.contains('${o['xx']}') &&
                          !correctSet.contains('${o['xx']}')
                      ? const Color(0xFFE53935)
                      : correctSet.contains('${o['xx']}')
                          ? const Color(0xFF43A047)
                          : const Color(0xFF333333),
                ),
              ),
            ),
          const SizedBox(height: 4),
          Text('正确答案:$correct',
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF43A047))),
          Text(
            '你的答案:$answer',
            style: TextStyle(
              fontSize: 13,
              color: isCorrect
                  ? const Color(0xFF43A047)
                  : const Color(0xFFE53935),
            ),
          ),
          if (!isCorrect && analysis.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('解析:$analysis',
                style: const TextStyle(
                    fontSize: 13, color: Color(0xFFFB8C00))),
          ],
        ],
      ),
    );
  }
}
