import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/config.dart';

/// 资料预览页 — webview_flutter 打开后端 kkFileView
/// uniapp learnDetailNew.vue 的契约:{host}{base}?url=base64({host}{path})
class FileViewerPage extends StatefulWidget {
  const FileViewerPage({
    super.key,
    required this.path,
    this.title = '资料预览',
    this.base = '/preview/onlinePreview',
  });

  final String path;
  final String title;
  final String base;

  @override
  State<FileViewerPage> createState() => _FileViewerPageState();
}

class _FileViewerPageState extends State<FileViewerPage> {
  late final WebViewController _ctl;
  bool _loading = true;

  String _buildFullPath(String file) {
    if (file.startsWith('http://') || file.startsWith('https://')) return file;
    if (file.contains('/temp') || file.startsWith('/')) {
      final sep = file.startsWith('/') ? '' : '/';
      return '${AppConfig.host}$sep$file';
    }
    return '${AppConfig.host}${AppConfig.staticPath}$file';
  }

  String _buildPreviewUrl() {
    final full = _buildFullPath(widget.path);
    final encoded = base64Encode(utf8.encode(full));
    return '${AppConfig.host}${widget.base}?url=${Uri.encodeComponent(encoded)}';
  }

  @override
  void initState() {
    super.initState();
    _ctl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _loading = true),
          onPageFinished: (_) => setState(() => _loading = false),
        ),
      )
      ..loadRequest(Uri.parse(_buildPreviewUrl()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _ctl),
          if (_loading)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
