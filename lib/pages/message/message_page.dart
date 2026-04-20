import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/home_service.dart';

class MessagePage extends ConsumerStatefulWidget {
  const MessagePage({super.key});

  @override
  ConsumerState<MessagePage> createState() => _MessagePageState();
}

class _MessagePageState extends ConsumerState<MessagePage> {
  int _readFlag = 0; // 0 未读 / 1 已读
  int _pageNo = 1;
  final int _pageSize = 10;
  final List<Map<String, dynamic>> _records = [];
  _Status _status = _Status.loading;
  final ScrollController _sc = ScrollController();

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_sc.position.pixels > _sc.position.maxScrollExtent - 80 &&
        _status == _Status.loadmore) {
      _pageNo++;
      _load(append: true);
    }
  }

  Future<void> _load({bool append = false}) async {
    if (!append) {
      setState(() {
        _records.clear();
        _pageNo = 1;
        _status = _Status.loading;
      });
    }
    try {
      final body = await ref.read(homeServiceProvider).announcementPage(
            pageNo: _pageNo,
            pageSize: _pageSize,
            readFlag: _readFlag,
          );
      final list = (body['records'] as List?) ?? const [];
      final mapped = list
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      if (!mounted) return;
      setState(() {
        _records.addAll(mapped);
        _status =
            mapped.length < _pageSize ? _Status.nomore : _Status.loadmore;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _status = _Status.nomore);
    }
  }

  void _switchTab(int flag) {
    if (flag == _readFlag) return;
    setState(() => _readFlag = flag);
    _load();
  }

  Future<void> _openDetail(Map<String, dynamic> item) async {
    if ((item['readFlag']?.toString() ?? '0') == '0') {
      final anntId = item['anntId']?.toString();
      if (anntId != null && anntId.isNotEmpty) {
        try {
          await ref.read(homeServiceProvider).markAnnouncementRead(anntId);
        } catch (_) {}
      }
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('通知消息'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(_stripHtml(item['msgContent']?.toString() ?? '')),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
    if (_readFlag == 0) _load();
  }

  String _stripHtml(String s) {
    return s
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&');
  }

  String _category(dynamic v) {
    final s = v?.toString() ?? '';
    if (s == '1') return '通知公告';
    if (s == '2') return '系统消息';
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('信息公告')),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            child: Row(
              children: [
                for (final t in const [(0, '未读'), (1, '已读')])
                  Expanded(
                    child: InkWell(
                      onTap: () => _switchTab(t.$1),
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _readFlag == t.$1
                                  ? primary
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          t.$2,
                          style: TextStyle(
                            fontSize: 14,
                            color: _readFlag == t.$1
                                ? primary
                                : const Color(0xFF333333),
                            fontWeight: _readFlag == t.$1
                                ? FontWeight.w500
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _records.isEmpty && _status == _Status.nomore
                ? const _EmptyView()
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      controller: _sc,
                      padding: const EdgeInsets.only(top: 10),
                      itemCount: _records.length + 1,
                      itemBuilder: (ctx, i) {
                        if (i == _records.length) {
                          return _LoadMoreFooter(status: _status);
                        }
                        return _MessageCard(
                          item: _records[i],
                          categoryLabel: _category(_records[i]['msgCategory']),
                          onTap: () => _openDetail(_records[i]),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

enum _Status { loading, loadmore, nomore }

class _EmptyView extends StatelessWidget {
  const _EmptyView();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 60, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          const Text('暂无数据', style: TextStyle(color: Color(0xFF999999))),
        ],
      ),
    );
  }
}

class _LoadMoreFooter extends StatelessWidget {
  const _LoadMoreFooter({required this.status});
  final _Status status;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      alignment: Alignment.center,
      child: Text(
        switch (status) {
          _Status.loading => '加载中…',
          _Status.loadmore => '上拉加载更多',
          _Status.nomore => '没有更多了',
        },
        style: const TextStyle(fontSize: 12, color: Color(0xFF999999)),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.item,
    required this.categoryLabel,
    required this.onTap,
  });
  final Map<String, dynamic> item;
  final String categoryLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = item['titile']?.toString() ?? item['title']?.toString() ?? '';
    final sender = item['sender']?.toString() ?? '';
    final sendTime = item['sendTime']?.toString() ?? '';
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row('标题:', title),
            _row('消息类型:', categoryLabel),
            _row('发布人:', sender),
            _row('发布时间:', sendTime),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF333333),
              )),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, color: Color(0xFF666666)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
