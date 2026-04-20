import 'package:flutter/material.dart';

/// /camera/detail — 视频播放占位页(阶段 12)
class CameraDetailPage extends StatelessWidget {
  const CameraDetailPage({super.key, this.id = ''});
  final String id;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(title: const Text('视频详情'), centerTitle: true),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.videocam_off, size: 64, color: Color(0xFFBBBBBB)),
              SizedBox(height: 16),
              Text(
                '视频功能建设中,敬请期待',
                style: TextStyle(fontSize: 15, color: Color(0xFF666666)),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
