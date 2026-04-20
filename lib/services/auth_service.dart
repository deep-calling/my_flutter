import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_client_provider.dart';

class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> login(String username, String password) async {
    final raw = await _api.post(
      '/jeecg-boot/sys/mLogin',
      data: {'username': username, 'password': password},
    );
    if (raw is Map) {
      return raw.cast<String, dynamic>();
    }
    return const {};
  }

  Future<void> updatePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
    String? username,
  }) async {
    final data = <String, dynamic>{
      'oldpassword': oldPassword,
      'password': newPassword,
      'confirmpassword': confirmPassword,
    };
    if (username != null && username.isNotEmpty) {
      data['username'] = username;
    }
    await _api.put('/jeecg-boot/sys/updatePassword', data: data);
  }
}

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.read(apiClientProvider));
});
