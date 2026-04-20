import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show VoidCallback;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scy_mobile/core/api_client.dart';
import 'package:scy_mobile/core/config.dart';
import 'package:scy_mobile/core/exceptions.dart';

typedef Responder = Map<String, dynamic> Function(RequestOptions options);

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.responder);

  final Responder responder;
  RequestOptions? lastOptions;
  Uint8List? lastBody;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    if (requestStream != null) {
      final chunks = <int>[];
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
      lastBody = Uint8List.fromList(chunks);
    }
    final body = responder(options);
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(body)));
    return ResponseBody.fromBytes(
      bytes,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiClient _buildClient({
  required Responder responder,
  String token = '',
  VoidCallback? onAuthClear,
  VoidCallback? onTokenExpired,
}) {
  final dio = Dio();
  final adapter = _FakeAdapter(responder);
  dio.httpClientAdapter = adapter;
  final client = ApiClient(
    getToken: () => token,
    onAuthClear: onAuthClear,
    onTokenExpired: onTokenExpired,
    dio: dio,
  );
  return client;
}

void main() {
  setUp(() {
    AppConfig.host = 'http://fake.local';
  });

  test('成功响应返回 result 解包后的内容', () async {
    final client = _buildClient(
      responder: (_) => {
        'code': 200,
        'message': 'ok',
        'result': {'id': 42, 'name': 'demo'},
        'success': true,
      },
    );
    final data = await client.get('/any/path');
    expect(data, isA<Map>());
    expect((data as Map)['id'], 42);
    expect(data['name'], 'demo');
  });

  test('Token 失效触发 onAuthClear + onTokenExpired 并抛 TokenExpiredException', () async {
    var cleared = 0;
    var expired = 0;
    final client = _buildClient(
      responder: (_) => {
        'code': 500,
        'message': 'Token失效，请重新登录',
        'result': null,
      },
      token: 'stale',
      onAuthClear: () => cleared++,
      onTokenExpired: () => expired++,
    );

    await expectLater(
      client.get('/any'),
      throwsA(isA<TokenExpiredException>()),
    );
    expect(cleared, 1);
    expect(expired, 1);
  });

  test('上传成功返回 body["message"] 作为相对路径', () async {
    final client = _buildClient(
      responder: (opts) => {
        'code': 200,
        'success': true,
        'message': 'temp/2026/04/17/abc.png',
        'result': null,
      },
    );
    final path = await client.uploadBytes(
      AppConfig.uploadPath,
      const [1, 2, 3, 4],
      filename: 'abc.png',
    );
    expect(path, 'temp/2026/04/17/abc.png');
  });
}
