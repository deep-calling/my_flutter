import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config.dart';
import '../../services/trouble_service.dart';
import '../../widgets/webview_form_page.dart';

/// 整改处理 — 走 webview 方案,调用 getActModeView 取 H5 表单 URL。
/// 如果后端返回空 URL,则提示用户联系管理员(不回退到原生表单,遵循用户"用webview适配"的指令)。
class RectZgDealPage extends ConsumerStatefulWidget {
  const RectZgDealPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<RectZgDealPage> createState() => _RectZgDealPageState();
}

class _RectZgDealPageState extends ConsumerState<RectZgDealPage> {
  String? _url;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    try {
      final rel = await ref
          .read(troubleServiceProvider)
          .getActModeView(widget.id);
      if (!mounted) return;
      setState(() => _url = _normalize(rel));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  String _normalize(String raw) {
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final base = AppConfig.host;
    final path = raw.startsWith('/') ? raw : '/$raw';
    return '$base$path';
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('整改处理')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('加载表单失败: $_error'),
          ),
        ),
      );
    }
    if (_url == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('整改处理')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_url!.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('整改处理')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              '后端未返回整改表单 URL,请联系管理员。',
              style: TextStyle(color: Color(0xFF666666)),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return WebViewFormPage(title: '整改处理', url: _url!);
  }
}

class RectYsDealPage extends ConsumerStatefulWidget {
  const RectYsDealPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<RectYsDealPage> createState() => _RectYsDealPageState();
}

class _RectYsDealPageState extends ConsumerState<RectYsDealPage> {
  String? _url;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    try {
      final rel = await ref
          .read(troubleServiceProvider)
          .getActModeView(widget.id);
      if (!mounted) return;
      setState(() => _url = _normalize(rel));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  String _normalize(String raw) {
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final base = AppConfig.host;
    final path = raw.startsWith('/') ? raw : '/$raw';
    return '$base$path';
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('验收处理')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('加载表单失败: $_error'),
          ),
        ),
      );
    }
    if (_url == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('验收处理')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_url!.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('验收处理')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              '后端未返回验收表单 URL,请联系管理员。',
              style: TextStyle(color: Color(0xFF666666)),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return WebViewFormPage(title: '验收处理', url: _url!);
  }
}
