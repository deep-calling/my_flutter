import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// 加载后端 H5 移动表单页(`getActModeView` 返回的 URL)。
/// 页面由后端渲染,提交后通常跳转或关闭窗口;此处监听导航变化,可选择在特定 URL 时 pop。
class WebViewFormPage extends StatefulWidget {
  const WebViewFormPage({
    super.key,
    required this.title,
    required this.url,
  });

  final String title;
  final String url;

  @override
  State<WebViewFormPage> createState() => _WebViewFormPageState();
}

class _WebViewFormPageState extends State<WebViewFormPage> {
  late final WebViewController _ctl;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFF6F6F8))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _loading = true),
          onPageFinished: (_) => setState(() => _loading = false),
          onWebResourceError: (err) {
            setState(() {
              _loading = false;
              _error = err.description;
            });
          },
        ),
      );
    if (widget.url.isNotEmpty) {
      _ctl.loadRequest(Uri.parse(widget.url));
    } else {
      _loading = false;
      _error = '后端未返回表单 URL';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), centerTitle: true),
      body: Stack(
        children: [
          if (_error == null) WebViewWidget(controller: _ctl),
          if (_loading)
            const Center(child: CircularProgressIndicator()),
          if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 48, color: Color(0xFFE57373)),
                    const SizedBox(height: 12),
                    Text(
                      '加载失败: $_error',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF666666)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
