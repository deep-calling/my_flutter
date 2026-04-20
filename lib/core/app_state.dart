import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config.dart';
import 'storage.dart';

final tokenProvider = StateProvider<String>((ref) => '');

final userInfoProvider = StateProvider<Map<String, dynamic>>((ref) => {});

final hostProvider = StateProvider<String>((ref) => '');

class AppStateController {
  AppStateController(this.ref);
  final Ref ref;

  Future<void> loadFromStorage() async {
    final token = await Storage.instance.getSecure(StorageKeys.token) ?? '';
    final ip = await Storage.instance.getString(StorageKeys.baseIp) ?? '';
    final port = await Storage.instance.getString(StorageKeys.basePort) ?? '';
    final legacyHost =
        await Storage.instance.getString(StorageKeys.host) ?? '';
    final host = ip.isNotEmpty
        ? 'http://$ip:${port.isEmpty ? '80' : port}'
        : legacyHost;
    final userInfoStr =
        await Storage.instance.getString(StorageKeys.userInfo);

    ref.read(tokenProvider.notifier).state = token;
    ref.read(hostProvider.notifier).state = host;
    AppConfig.host = host;

    if (userInfoStr != null && userInfoStr.isNotEmpty) {
      try {
        ref.read(userInfoProvider.notifier).state =
            (jsonDecode(userInfoStr) as Map).cast<String, dynamic>();
      } catch (_) {
        ref.read(userInfoProvider.notifier).state = {};
      }
    }
  }

  Future<void> setIpPort(String ip, String port) async {
    final trimmedIp = ip.replaceAll(RegExp(r'/+$'), '');
    final finalPort = port.isEmpty ? '80' : port;
    final host = 'http://$trimmedIp:$finalPort';
    ref.read(hostProvider.notifier).state = host;
    AppConfig.host = host;
    await Storage.instance.setString(StorageKeys.baseIp, trimmedIp);
    await Storage.instance.setString(StorageKeys.basePort, finalPort);
    await Storage.instance.setString(StorageKeys.host, host);
  }

  Future<(String, String)> readIpPort() async {
    final ip = await Storage.instance.getString(StorageKeys.baseIp) ?? '';
    final port = await Storage.instance.getString(StorageKeys.basePort) ?? '';
    return (ip, port);
  }

  Future<(String, String, bool)> readRememberedLogin() async {
    final flag =
        await Storage.instance.getString(StorageKeys.rememberFlag) ?? '1';
    final remember = flag == '1';
    if (!remember) return ('', '', false);
    final u =
        await Storage.instance.getString(StorageKeys.savedUsername) ?? '';
    final p =
        await Storage.instance.getString(StorageKeys.savedPassword) ?? '';
    return (u, p, true);
  }

  Future<void> saveRememberedLogin(
    String username,
    String password,
    bool remember,
  ) async {
    if (remember) {
      await Storage.instance.setString(StorageKeys.savedUsername, username);
      await Storage.instance.setString(StorageKeys.savedPassword, password);
      await Storage.instance.setString(StorageKeys.rememberFlag, '1');
    } else {
      await Storage.instance.remove(StorageKeys.savedUsername);
      await Storage.instance.remove(StorageKeys.savedPassword);
      await Storage.instance.setString(StorageKeys.rememberFlag, '0');
    }
  }

  Future<void> setToken(String token) async {
    ref.read(tokenProvider.notifier).state = token;
    if (token.isEmpty) {
      await Storage.instance.removeSecure(StorageKeys.token);
    } else {
      await Storage.instance.setSecure(StorageKeys.token, token);
    }
  }

  Future<void> setUserInfo(Map<String, dynamic> info) async {
    ref.read(userInfoProvider.notifier).state = info;
    await Storage.instance
        .setString(StorageKeys.userInfo, jsonEncode(info));
  }

  Future<void> setHost(String host) async {
    ref.read(hostProvider.notifier).state = host;
    AppConfig.host = host;
    await Storage.instance.setString(StorageKeys.host, host);
  }

  Future<void> clearAuth() async {
    ref.read(tokenProvider.notifier).state = '';
    ref.read(userInfoProvider.notifier).state = {};
    await Storage.instance.removeSecure(StorageKeys.token);
    await Storage.instance.remove(StorageKeys.userInfo);
  }
}

final appStateProvider =
    Provider<AppStateController>((ref) => AppStateController(ref));
