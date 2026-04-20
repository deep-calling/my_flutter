import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Storage {
  Storage._();
  static final Storage instance = Storage._();

  static const _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<String?> getString(String key) async {
    final p = await _getPrefs();
    return p.getString(key);
  }

  Future<void> setString(String key, String value) async {
    final p = await _getPrefs();
    await p.setString(key, value);
  }

  Future<void> remove(String key) async {
    final p = await _getPrefs();
    await p.remove(key);
  }

  Future<String?> getSecure(String key) => _secure.read(key: key);

  Future<void> setSecure(String key, String value) =>
      _secure.write(key: key, value: value);

  Future<void> removeSecure(String key) => _secure.delete(key: key);
}

class StorageKeys {
  static const String token = 'token';
  static const String userInfo = 'user_info';
  static const String host = 'host';
  static const String baseIp = 'base_ip';
  static const String basePort = 'base_port';
  static const String savedUsername = 'username';
  static const String savedPassword = 'password';
  static const String rememberFlag = 'remember_flag';
}
