import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/trouble_service.dart';
import '../../widgets/detail_widgets.dart';

class TaskEntryListPage extends ConsumerStatefulWidget {
  const TaskEntryListPage({
    super.key,
    required this.moduleType,
    required this.recordId,
  });
  final String moduleType;
  final String recordId;

  @override
  ConsumerState<TaskEntryListPage> createState() =>
      _TaskEntryListPageState();
}

class _TaskEntryListPageState extends ConsumerState<TaskEntryListPage> {
  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _selectedItem;
  final List<Map<String, dynamic>> _entries = [];
  int _pageNo = 1;
  final int _pageSize = 10;
  LoadMoreStatus _status = LoadMoreStatus.loading;
  final ScrollController _sc = ScrollController();

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    _loadItems();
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
      _loadEntries();
    }
  }

  Future<void> _loadItems() async {
    try {
      final items = await ref
          .read(troubleServiceProvider)
          .itemList(widget.recordId);
      if (!mounted) return;
      setState(() {
        _items = items;
        _selectedItem = items.isNotEmpty ? items.first : null;
      });
      if (_selectedItem != null) _loadEntries(reset: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = LoadMoreStatus.nomore);
      _toast('加载失败: $e');
    }
  }

  Future<void> _loadEntries({bool reset = false}) async {
    if (_selectedItem == null) return;
    if (reset) {
      setState(() {
        _entries.clear();
        _pageNo = 1;
        _status = LoadMoreStatus.loading;
      });
    }
    try {
      final res = await ref.read(troubleServiceProvider).entryList(
            recordId: widget.recordId,
            itemId: _selectedItem!['id']?.toString() ?? '',
            pageNo: _pageNo,
            pageSize: _pageSize,
            moduleType: widget.moduleType,
          );
      final list = (res['records'] as List?) ?? const [];
      final mapped = list
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      if (!mounted) return;
      setState(() {
        _entries.addAll(mapped);
        _status = mapped.length < _pageSize
            ? LoadMoreStatus.nomore
            : LoadMoreStatus.loadmore;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = LoadMoreStatus.nomore);
      _toast('加载失败: $e');
    }
  }

  void _pickItem() {
    if (_items.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final item in _items)
              ListTile(
                title: Text(item['jcxm']?.toString() ?? ''),
                onTap: () {
                  setState(() => _selectedItem = item);
                  Navigator.pop(ctx);
                  _loadEntries(reset: true);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEntryDialog(Map<String, dynamic> entry) async {
    final jczt = entry['jczt']?.toString() ?? '';
    if (jczt == '2') return; // 已检查不可操作
    final choice = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry['jcnr']?.toString() ?? '',
              style: const TextStyle(fontSize: 14),
            ),
            const Divider(),
            Text(
              entry['jcyj']?.toString() ?? '',
              style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 1),
            child: const Text(
              '异常',
              style: TextStyle(color: Color(0xFFE53935)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 0),
            child: const Text(
              '正常',
              style: TextStyle(color: Color(0xFF43A047)),
            ),
          ),
        ],
      ),
    );
    if (choice == null) return;
    try {
      await ref.read(troubleServiceProvider).submitContent(
            sfyc: choice,
            contentId: entry['id']?.toString() ?? '',
          );
      if (!mounted) return;
      _toast('操作成功');
      _loadEntries(reset: true);
    } catch (e) {
      if (!mounted) return;
      _toast('操作失败: $e');
    }
  }

  void _toast(String m) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('任务列表'), centerTitle: true),
      body: Column(
        children: [
          InkWell(
            onTap: _pickItem,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(14),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _selectedItem?['jcxm']?.toString() ?? '请选择检查项',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const Icon(Icons.arrow_drop_down, color: Color(0xFF999999)),
                ],
              ),
            ),
          ),
          Expanded(
            child: _entries.isEmpty && _status == LoadMoreStatus.nomore
                ? const EmptyView()
                : RefreshIndicator(
                    onRefresh: () async {
                      _loadEntries(reset: true);
                    },
                    child: ListView.builder(
                      controller: _sc,
                      padding: const EdgeInsets.only(top: 10, bottom: 10),
                      itemCount: _entries.length + 1,
                      itemBuilder: (ctx, i) {
                        if (i == _entries.length) {
                          return LoadMoreFooter(status: _status);
                        }
                        return _EntryCard(
                          entry: _entries[i],
                          onTap: () => _showEntryDialog(_entries[i]),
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

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry, required this.onTap});
  final Map<String, dynamic> entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final jczt = entry['jczt']?.toString();
    final checked = jczt != null && jczt != '1' && jczt.isNotEmpty;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                entry['jcnr']?.toString() ?? '',
                style: const TextStyle(fontSize: 14),
              ),
            ),
            if (checked)
              const Icon(Icons.check_circle,
                  color: Color(0xFF43A047), size: 24),
          ],
        ),
      ),
    );
  }
}
