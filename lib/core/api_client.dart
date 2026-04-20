import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

import 'config.dart';
import 'exceptions.dart';

typedef TokenGetter = String Function();

class ApiClient {
  ApiClient({
    required this.getToken,
    this.onAuthClear,
    this.onTokenExpired,
    Dio? dio,
  }) : dio = dio ?? _buildDefaultDio() {
    _setupInterceptors();
  }

  final TokenGetter getToken;
  final VoidCallback? onAuthClear;
  VoidCallback? onTokenExpired;
  final Dio dio;

  static const _uploadExtraKey = '__scy_is_upload';

  static Dio _buildDefaultDio() {
    final d = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
      ),
    );
    final adapter = d.httpClientAdapter;
    if (adapter is IOHttpClientAdapter) {
      adapter.createHttpClient = () {
        final c = HttpClient();
        c.badCertificateCallback = (cert, host, port) => true;
        return c;
      };
    }
    return d;
  }

  void _setupInterceptors() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (opts, h) {
          opts.baseUrl = AppConfig.host;
          final t = getToken();
          if (t.isNotEmpty) {
            opts.headers['X-Access-Token'] = t;
          }
          h.next(opts);
        },
        onResponse: (resp, h) {
          final raw = resp.data;
          if (raw is! Map) {
            return h.next(resp);
          }
          final body = raw.cast<String, dynamic>();
          final code = body['code'];
          final msg = '${body['message'] ?? ''}';

          if (code == 500 && msg.contains('Token失效')) {
            onAuthClear?.call();
            onTokenExpired?.call();
            return h.reject(
              DioException(
                requestOptions: resp.requestOptions,
                response: resp,
                error: TokenExpiredException(msg),
                type: DioExceptionType.badResponse,
              ),
            );
          }

          if (resp.requestOptions.extra[_uploadExtraKey] == true) {
            resp.data = body;
            return h.next(resp);
          }

          if (code == 200 || code == 0) {
            resp.data = body['result'] ?? body['data'];
            return h.next(resp);
          }

          return h.reject(
            DioException(
              requestOptions: resp.requestOptions,
              response: resp,
              error: ApiException(msg.isEmpty ? '请求失败' : msg, code: code is int ? code : null),
              type: DioExceptionType.badResponse,
            ),
          );
        },
      ),
    );
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) {
    return _run(() => dio.get<dynamic>(path, queryParameters: query));
  }

  Future<dynamic> post(String path, {dynamic data, Map<String, dynamic>? query}) {
    return _run(() => dio.post<dynamic>(path, data: data, queryParameters: query));
  }

  Future<dynamic> put(String path, {dynamic data, Map<String, dynamic>? query}) {
    return _run(() => dio.put<dynamic>(path, data: data, queryParameters: query));
  }

  Future<dynamic> delete(String path, {dynamic data, Map<String, dynamic>? query}) {
    return _run(() => dio.delete<dynamic>(path, data: data, queryParameters: query));
  }

  Future<String> upload(
    String path,
    File file, {
    String field = 'file',
    // 对齐 uniapp: 所有上传默认附带 biz=temp,后端按此字段决定存储子目录。
    Map<String, String> extraFields = const {'biz': 'temp'},
  }) async {
    final filename = file.path.split(Platform.pathSeparator).last;
    final form = FormData.fromMap({
      ...extraFields,
      field: await MultipartFile.fromFile(file.path, filename: filename),
    });
    return _uploadForm(path, form);
  }

  Future<String> uploadBytes(
    String path,
    List<int> bytes, {
    String field = 'file',
    String filename = 'upload.png',
    Map<String, String> extraFields = const {'biz': 'temp'},
  }) async {
    final form = FormData.fromMap({
      ...extraFields,
      field: MultipartFile.fromBytes(bytes, filename: filename),
    });
    return _uploadForm(path, form);
  }

  Future<String> _uploadForm(String path, FormData form) async {
    final resp = await _run(
      () => dio.post<dynamic>(
        path,
        data: form,
        options: Options(
          contentType: 'multipart/form-data',
          extra: const {_uploadExtraKey: true},
        ),
      ),
    );
    final body = (resp as Map).cast<String, dynamic>();
    final code = body['code'];
    final success = body['success'];
    if (success == true || code == 200 || code == 0) {
      final message = body['message'];
      if (message is String && message.isNotEmpty) return message;
      final result = body['result'];
      if (result is String && result.isNotEmpty) return result;
      throw ApiException('上传成功但未返回文件路径');
    }
    throw ApiException('${body['message'] ?? '上传失败'}', code: code is int ? code : null);
  }

  Future<dynamic> _run(Future<Response<dynamic>> Function() call) async {
    try {
      final resp = await call();
      return resp.data;
    } on DioException catch (e) {
      final err = e.error;
      if (err is TokenExpiredException) throw err;
      if (err is ApiException) throw err;
      throw ApiException(e.message ?? '网络异常');
    }
  }
}
