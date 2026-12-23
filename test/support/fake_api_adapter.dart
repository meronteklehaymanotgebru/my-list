import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// One answer for [FakeApiAdapter] to give.
class FakeReply {
  FakeReply(this.status, [this.body, this.headers = const {}]);

  final int status;
  final Object? body;
  final Map<String, String> headers;
}

/// Stands in for the network under a real `Dio`, so the real request and error
/// code runs. It records every request and answers from [replies], in order.
class FakeApiAdapter implements HttpClientAdapter {
  FakeApiAdapter(this.replies);

  final List<FakeReply> replies;
  final requests = <RequestOptions>[];

  /// If set, every request fails like a dropped connection.
  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'no connection',
      );
    }
    final reply = replies.removeAt(0);
    final body = reply.body == null ? '' : jsonEncode(reply.body);
    return ResponseBody.fromString(
      body,
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        for (final e in reply.headers.entries) e.key: [e.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
