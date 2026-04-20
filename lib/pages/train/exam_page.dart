import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/train_service.dart';

/// /train/exam — 答题页(刷题 / 考试共用)
///
/// 参数:
///   id            试卷 ID(testPaperId)
///   answerMethod  1=自由答题, 2=逐题验证, 3=逐题不验证
///   examId        考试 / 刷题 ID
///   type          1=刷题, 2=考试(考试才有倒计时)
///
/// 题型 txfl:1=是非, 2=单选, 3=多选
class TrainExamPage extends ConsumerStatefulWidget {
  const TrainExamPage({
    super.key,
    required this.testPaperId,
    required this.answerMethod,
    required this.examId,
    required this.examType,
  });

  final String testPaperId;
  final String answerMethod;
  final String examId;
  final String examType;

  @override
  ConsumerState<TrainExamPage> createState() => _TrainExamPageState();
}

class _TrainExamPageState extends ConsumerState<TrainExamPage> {
  static const _typeMap = {'1': '是非题', '2': '单选题', '3': '多选题'};

  final List<Map<String, dynamic>> _questions = [];
  final Map<int, String> _answers = {};
  int _idx = 0;
  String _resultId = '';
  int _remainingSec = 0;
  Timer? _timer;
  bool _loading = true;
  bool _confirming = false;
  bool _answerLocked = false;
  bool _submitted = false;

  String? _feedback;
  Color _feedbackColor = const Color(0xFF43A047);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await ref.read(trainServiceProvider).examItems(
            testPaperId: widget.testPaperId,
            examId: widget.examId,
          );
      _remainingSec = int.tryParse('${d['answerSec'] ?? 0}') ?? 0;
      _resultId = d['resultId']?.toString() ?? '';
      final items = (d['tbEduItemLists'] as List?) ?? const [];
      _questions.addAll(items
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>()));
      if (widget.examType == '2' && _remainingSec > 0) {
        _startTimer();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('加载失败: $e')));
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _remainingSec--;
        if (_remainingSec <= 0) {
          _timer?.cancel();
          _autoSubmit();
        }
      });
    });
  }

  String _fmtTimer() {
    if (_remainingSec <= 0) return '';
    final m = _remainingSec ~/ 60;
    final s = _remainingSec % 60;
    String two(int n) => n < 10 ? '0$n' : '$n';
    return '剩余 ${two(m)}:${two(s)}';
  }

  Future<void> _autoSubmit() async {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('考试时间到,自动交卷')));
    await Future.delayed(const Duration(seconds: 1));
    await _doSubmit();
  }

  Future<void> _onConfirm() async {
    if (_answerLocked || _confirming) return;
    final ans = _answers[_idx] ?? '';
    if (ans.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请选择答案')));
      return;
    }
    setState(() => _confirming = true);
    try {
      final q = _questions[_idx];
      final resp = await ref.read(trainServiceProvider).confirmAnswer(
            questionId: q['itemId']?.toString() ?? '',
            examId: widget.examId,
            score: q['btfz']?.toString() ?? '',
            choose: ans,
            resultId:
                widget.examType == '1' && _resultId.isNotEmpty ? _resultId : null,
          );
      if (widget.answerMethod == '2') {
        final correct = '${resp['isCorrect'] ?? ''}' == '1';
        final ca = resp['correctAnswer']?.toString() ?? '';
        setState(() {
          _feedback = correct ? '回答正确!' : '回答错误,正确答案:$ca';
          _feedbackColor = correct
              ? const Color(0xFF43A047)
              : const Color(0xFFE53935);
        });
      }
      setState(() {
        _answerLocked = true;
        _confirming = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _confirming = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('提交失败: $e')));
    }
  }

  void _prev() {
    if (_idx > 0) {
      setState(() {
        _idx--;
        _answerLocked = false;
        _feedback = null;
      });
    }
  }

  void _next() {
    if (_idx < _questions.length - 1) {
      setState(() {
        _idx++;
        _answerLocked = false;
        _feedback = null;
      });
    }
  }

  Future<void> _onSubmit() async {
    final unanswered = List.generate(_questions.length, (i) => i)
        .where((i) => (_answers[i] ?? '').isEmpty)
        .length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('确认交卷'),
        content: Text(
          '共 ${_questions.length} 题,已答 ${_questions.length - unanswered} 题'
          '${unanswered > 0 ? ',还有 $unanswered 题未作答' : ''}。确认交卷?',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('取消')),
          TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('确认交卷')),
        ],
      ),
    );
    if (ok == true) await _doSubmit();
  }

  Future<void> _doSubmit() async {
    if (_submitted) return;
    _submitted = true;
    _timer?.cancel();
    try {
      await ref.read(trainServiceProvider).submitExam(
            examId: widget.examId,
            resultId:
                widget.examType == '1' && _resultId.isNotEmpty ? _resultId : null,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('交卷成功')));
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      final q = Uri(queryParameters: {
        'examId': widget.examId,
        'type': widget.examType,
        if (_resultId.isNotEmpty) 'resultId': _resultId,
      }).query;
      context.pushReplacement('/train/results?$q');
    } catch (e) {
      if (!mounted) return;
      _submitted = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('交卷失败: $e')));
    }
  }

  Future<void> _handlePop() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('提示'),
        content: const Text('确认退出?退出后答题进度将丢失。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('取消')),
          TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('确认退出')),
        ],
      ),
    );
    if (ok == true && mounted) {
      _timer?.cancel();
      context.pop();
    }
  }

  Widget _buildOptions(Map<String, dynamic> q) {
    final txfl = q['txfl']?.toString() ?? '';
    final opts = (q['optionsList'] as List?) ?? const [];
    if (txfl == '1' || txfl == '2') {
      final current = _answers[_idx] ?? '';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final o in opts.whereType<Map>())
            RadioListTile<String>(
              value: '${o['xx'] ?? ''}',
              groupValue: current.isEmpty ? null : current,
              onChanged: _answerLocked
                  ? null
                  : (v) {
                      if (v != null) setState(() => _answers[_idx] = v);
                    },
              title: Text('${o['xx']}. ${o['xxnr'] ?? ''}'),
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),
        ],
      );
    }
    if (txfl == '3') {
      final current = _answers[_idx] ?? '';
      final selected = current.isEmpty
          ? <String>{}
          : current.split(',').toSet();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final o in opts.whereType<Map>())
            CheckboxListTile(
              value: selected.contains('${o['xx']}'),
              onChanged: _answerLocked
                  ? null
                  : (v) {
                      final key = '${o['xx']}';
                      setState(() {
                        if (v == true) {
                          selected.add(key);
                        } else {
                          selected.remove(key);
                        }
                        final list = selected.toList()..sort();
                        _answers[_idx] = list.join(',');
                      });
                    },
              title: Text('${o['xx']}. ${o['xxnr'] ?? ''}'),
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final isFree = widget.answerMethod == '1';
    final hasQ = _questions.isNotEmpty;
    final q = hasQ ? _questions[_idx] : const <String, dynamic>{};
    final txfl = q['txfl']?.toString() ?? '';
    final typeName = _typeMap[txfl] ?? '';
    final isLast = _idx >= _questions.length - 1;

    final showConfirm = hasQ && !_answerLocked;
    final showNext = hasQ &&
        (isFree
            ? _idx < _questions.length - 1
            : (_answerLocked && !isLast));
    final showPrev = hasQ && isFree && _idx > 0;
    final showSubmit = hasQ &&
        (isFree ? true : (_answerLocked && isLast));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handlePop();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F6F8),
        appBar: AppBar(
          title: Text(widget.examType == '1' ? '在线刷题' : '在线考试'),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _handlePop,
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : !hasQ
                ? const Center(child: Text('暂无题目'))
                : Column(
                    children: [
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '第 ${_idx + 1} 题 / 共 ${_questions.length} 题',
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500),
                            ),
                            if (widget.examType == '2' && _remainingSec > 0)
                              Text(
                                _fmtTimer(),
                                style: const TextStyle(
                                    fontSize: 14, color: Color(0xFFE53935)),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(12),
                          children: [
                            Container(
                              color: Colors.white,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text('[$typeName]',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: Color(0xFF2979FF))),
                                      const SizedBox(width: 12),
                                      Text('分值:${q['btfz'] ?? ''}',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: Color(0xFF999999))),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text('${q['stnr'] ?? ''}',
                                      style: const TextStyle(fontSize: 14)),
                                  const SizedBox(height: 12),
                                  _buildOptions(q),
                                  if (_feedback != null) ...[
                                    const SizedBox(height: 8),
                                    Text(_feedback!,
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: _feedbackColor)),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SafeArea(
                        child: Container(
                          color: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              if (showPrev)
                                TextButton(
                                    onPressed: _prev,
                                    child: const Text('上一题')),
                              const Spacer(),
                              Text('${_idx + 1} / ${_questions.length}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF999999))),
                              const Spacer(),
                              if (showConfirm)
                                ElevatedButton(
                                  onPressed:
                                      _confirming ? null : _onConfirm,
                                  child:
                                      Text(_confirming ? '提交中…' : '确认'),
                                ),
                              if (showNext) ...[
                                const SizedBox(width: 8),
                                ElevatedButton(
                                    onPressed: _next,
                                    child: const Text('下一题')),
                              ],
                              if (showSubmit) ...[
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: _onSubmit,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        const Color(0xFFE53935),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('交卷'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
