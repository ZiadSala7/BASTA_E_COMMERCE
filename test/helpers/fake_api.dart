import 'dart:convert';
import 'dart:typed_data';

import 'package:busta/core/api/dio_helper.dart';
import 'package:dio/dio.dart';

/// What the fake server answers for one request.
class FakeReply {
  const FakeReply._(this.status, this.body, this.contentType, this.error);

  factory FakeReply.json(int status, Object? body) =>
      FakeReply._(status, jsonEncode(body), 'application/json', null);

  factory FakeReply.text(
    int status,
    String body, {
    String type = 'text/html',
  }) => FakeReply._(status, body, type, null);

  factory FakeReply.failure(DioExceptionType type) =>
      FakeReply._(0, '', '', type);

  final int status;
  final String body;
  final String contentType;
  final DioExceptionType? error;
}

typedef FakeHandler = FakeReply Function(RequestOptions request);

/// Replaces the network under the app's real Dio instance, so every data
/// source, repository and page runs its production code against scripted
/// server behaviour (errors, timeouts, malformed bodies, live-shaped data).
class FakeApi implements HttpClientAdapter {
  FakeApi._();

  static FakeApi install() {
    final api = FakeApi._();
    DioHelper.dio.httpClientAdapter = api;
    return api;
  }

  final List<RequestOptions> requests = [];
  FakeHandler handler = (_) => FakeReply.json(200, {'status': 'success'});

  /// Routes by "METHOD path" prefix, e.g. `'GET api/products'`.
  void routes(Map<String, FakeReply> table, {FakeReply? fallback}) {
    handler = (request) {
      final key = '${request.method} ${request.path}';
      for (final entry in table.entries) {
        if (key == entry.key || key.startsWith('${entry.key}?')) {
          return entry.value;
        }
      }
      for (final entry in table.entries) {
        if (key.startsWith(entry.key)) return entry.value;
      }
      return fallback ?? FakeReply.json(404, {'message': 'Not found'});
    };
  }

  RequestOptions lastRequestTo(String pathSuffix) =>
      requests.lastWhere((request) => request.path.endsWith(pathSuffix));

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = handler(options);
    if (reply.error != null) {
      throw DioException(
        requestOptions: options,
        type: reply.error!,
        error: 'simulated ${reply.error!.name}',
      );
    }
    return ResponseBody.fromString(
      reply.body,
      reply.status,
      headers: {
        Headers.contentTypeHeader: [reply.contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
