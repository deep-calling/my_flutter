import 'package:flutter/material.dart';

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  /// 与 pubspec.yaml `version` 保持一致;有真实升级后台后再接入 checkVersion
  static const String appVersion = '1.0.0';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('关于我们')),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 15),
            child: Container(
              color: Colors.white,
              child: ListTile(
                title: const Text('检查新版本'),
                trailing: const Text('当前版本：$appVersion',
                    style: TextStyle(color: Color(0xFF999999))),
                onTap: () {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(const SnackBar(content: Text('无更新')));
                },
              ),
            ),
          ),
          const Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  '软件许可及服务协议',
                  style: TextStyle(color: Color(0xFF027EFF), fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
