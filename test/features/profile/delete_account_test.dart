import 'dart:io';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsc_mobile/core/config/app_config.dart';
import 'package:rsc_mobile/core/network/dio_client.dart';
import 'package:rsc_mobile/core/network/session_interceptor.dart';
import 'package:rsc_mobile/features/profile/data/datasources/profile_remote_data_source.dart';

class _Adapter implements HttpClientAdapter {
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString('{}', 200);
  }

  @override
  void close({bool force = false}) {}
}

class _Session extends Interceptor implements SessionInterceptor {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('deletes the signed-in customer, not a user by id', () async {
    final cookies = Directory.systemTemp.createTempSync('cookies');
    addTearDown(() => cookies.deleteSync(recursive: true));
    final adapter = _Adapter();
    final client = DioClient(
      AppConfig.production,
      PersistCookieJar(storage: FileStorage(cookies.path)),
      _Session(),
    );
    client.dio.httpClientAdapter = adapter;

    await ProfileRemoteDataSourceImpl(client).deleteAccount();

    expect(adapter.request?.method, 'DELETE');
    expect(
      adapter.request?.uri.toString(),
      'https://dineout.ng/api/v1/users/me',
    );
  });
}
