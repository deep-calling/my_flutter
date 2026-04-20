import 'package:flutter/material.dart';

/// 灰底小标题栏(如"基本信息")
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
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

/// 详情页的"标签 + 只读值"一行,白底
class ReadonlyRow extends StatelessWidget {
  const ReadonlyRow(this.label, this.value, {super.key, this.maxLines = 3});
  final String label;
  final String value;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
        color: Colors.white,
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
            child: Text(
              value.isEmpty ? '--' : value,
              style: const TextStyle(fontSize: 14, color: Color(0xFF666666)),
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// 小色块徽章(隐患级别 / 状态等)
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    final c = color ?? _autoColor(text);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: c.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, color: c),
      ),
    );
  }

  static Color _autoColor(String s) {
    const red = {'重大隐患', '不合格', '待检查', '已超期', '超期未检查', '异常'};
    const green = {'合格', '已检查', '已处理', '一般隐患'};
    const orange = {'待处理', '检查中', '待整改', '整改中'};
    if (red.contains(s)) return const Color(0xFFE53935);
    if (green.contains(s)) return const Color(0xFF43A047);
    if (orange.contains(s)) return const Color(0xFFFB8C00);
    return const Color(0xFF2979FF);
  }
}

/// 圆底的分节卡(SectionTitle + 一组 ReadonlyRow)
class DetailSection extends StatelessWidget {
  const DetailSection({super.key, required this.title, required this.rows});
  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(title),
        Container(
          color: Colors.white,
          child: Column(children: rows),
        ),
      ],
    );
  }
}

/// 空列表占位
class EmptyView extends StatelessWidget {
  const EmptyView({super.key, this.text = '暂无数据'});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 140),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_outlined, size: 60, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(text, style: const TextStyle(color: Color(0xFF999999))),
        ],
      ),
    );
  }
}

/// 字典下拉筛选框(value='' 代表"全部")
class DictDropdown extends StatelessWidget {
  const DictDropdown({
    super.key,
    required this.hint,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  final String hint;
  final List<Map<String, dynamic>> items;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F4),
        borderRadius: BorderRadius.circular(6),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          hint: Text(hint, style: const TextStyle(fontSize: 13)),
          value: value.isEmpty ? null : value,
          items: [
            const DropdownMenuItem(value: '', child: Text('全部')),
            for (final it in items)
              DropdownMenuItem(
                value: '${it['value'] ?? ''}',
                child: Text(
                  '${it['text'] ?? it['title'] ?? ''}',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
          ],
          onChanged: (v) => onChanged(v ?? ''),
        ),
      ),
    );
  }
}

/// 上拉加载更多的底部显示
enum LoadMoreStatus { loading, loadmore, nomore }

class LoadMoreFooter extends StatelessWidget {
  const LoadMoreFooter({super.key, required this.status});
  final LoadMoreStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      alignment: Alignment.center,
      child: Text(
        switch (status) {
          LoadMoreStatus.loading => '加载中…',
          LoadMoreStatus.loadmore => '上拉加载更多',
          LoadMoreStatus.nomore => '没有更多了',
        },
        style: const TextStyle(fontSize: 12, color: Color(0xFF999999)),
      ),
    );
  }
}
