import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef ApiCall = ({String line, Object? body, String? bearer});
typedef ApiAnswer = ({int status, Object? body});

class FakeApi implements HttpClientAdapter {
  final calls = <ApiCall>[];
  final answers = <String, FutureOr<ApiAnswer> Function(ApiCall call)>{};

  List<String> get lines => [for (final call in calls) call.line];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final sent = requestStream == null
        ? ''
        : await utf8.decodeStream(requestStream);
    final call = (
      line: '${options.method} ${options.uri.path}',
      body: sent.isEmpty ? null : jsonDecode(sent),
      bearer: options.headers['authorization'] as String?,
    );
    calls.add(call);
    final answer = await answers[call.line]!(call);
    return ResponseBody.fromString(
      answer.body == null ? '' : jsonEncode(answer.body),
      answer.status,
      headers: {
        Headers.contentTypeHeader: ['application/problem+json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Never offline() => throw const SocketException('offline');
