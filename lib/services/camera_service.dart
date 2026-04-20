import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';

/// 视频监控(阶段 12 占位)
/// 对齐 uniapp:
///   GET_CAMERA_PAGE = /jeecg-boot/app/camera/getCameraPage
class CameraService {
  CameraService(this._api);
  final ApiClient _api;

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? raw.cast<String, dynamic>() : const {};

  Future<Map<String, dynamic>> cameraList({
    String name = '',
    required int pageNo,
    int pageSize = 10,
  }) async {
    final res = await _api.get(
      '/jeecg-boot/app/camera/getCameraPage',
      query: {
        if (name.isNotEmpty) 'name': name,
        'pageNo': pageNo,
        'pageSize': pageSize,
      },
    );
    return _asMap(res);
  }
}

final cameraServiceProvider = Provider<CameraService>((ref) {
  return CameraService(ref.read(apiClientProvider));
});
