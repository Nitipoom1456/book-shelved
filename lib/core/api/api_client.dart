import 'dart:convert';

import 'package:book_shelved/core/api/api_problem.dart';
import 'package:dio/dio.dart';

typedef AccessTokenSource = Future<String> Function({String? rejected});

class ApiClient {
  new(Uri base, {HttpClientAdapter? adapter, AccessTokenSource? accessToken})
    : _dio = _dioFor(base, adapter) {
    if (accessToken == null) return;
    _dio.interceptors.add(
      SessionInterceptor(accessToken, retry: _dioFor(base, adapter)),
    );
  }

  static const _connectTimeout = Duration(seconds: 10);
  static const _receiveTimeout = Duration(seconds: 20);
  static const _deleteTimeout = Duration(seconds: 60);

  final Dio _dio;

  Future<T> get<T>(
    String path, {
    required T Function(Map<String, Object?> json) read,
  }) async {
    final response = await _send('GET', path);
    return await _read(response, read);
  }

  Future<T> post<T>(
    String path,
    Object body, {
    required T Function(Map<String, Object?> json) read,
  }) async {
    final response = await _send('POST', path, body: body);
    return await _read(response, read);
  }

  static Future<T> _read<T>(
    Response<String> response,
    T Function(Map<String, Object?> json) read,
  ) async {
    try {
      return read(jsonDecode(response.data!) as Map<String, Object?>);
    } on Object {
      throw ApiProblem(status: response.statusCode!);
    }
  }

  Future<void> postOnly(String path, Map<String, Object?> body) =>
      _send('POST', path, body: body);

  Future<void> delete(String path) =>
      _send('DELETE', path, timeout: _deleteTimeout);

  Future<Response<String>> _send(
    String method,
    String path, {
    Object? body,
    Duration? timeout,
  }) async {
    try {
      return await _dio.request<String>(
        path,
        data: body,
        options: Options(method: method, receiveTimeout: timeout),
      );
    } on DioException catch (error) {
      throw switch (error) {
        DioException(error: final ApiProblem problem) => problem,
        DioException(:final response?) => ApiProblem.fromResponse(
          response.statusCode!,
          '${response.data}',
        ),
        _ => const ApiProblem(status: ApiProblem.unreachable),
      };
    }
  }

  static Dio _dioFor(Uri base, HttpClientAdapter? adapter) {
    final dio = Dio(
      BaseOptions(
        baseUrl: '$base',
        connectTimeout: _connectTimeout,
        receiveTimeout: _receiveTimeout,
        contentType: Headers.jsonContentType,
        responseType: ResponseType.plain,
      ),
    );
    if (adapter != null) dio.httpClientAdapter = adapter;
    return dio;
  }
}

class SessionInterceptor extends Interceptor {
  const new(this._accessToken, {required this._retry});

  static const _usedToken = 'accessToken';

  final AccessTokenSource _accessToken;
  final Dio _retry;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      _sign(options, await _accessToken());
    } on Object catch (error) {
      return handler.reject(
        DioException(requestOptions: options, error: error),
      );
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) return handler.next(err);
    final options = err.requestOptions;
    try {
      _sign(
        options,
        await _accessToken(rejected: options.extra[_usedToken] as String?),
      );
      handler.resolve(await _retry.fetch<String>(options));
    } on DioException catch (again) {
      handler.reject(again);
    } on Object catch (error) {
      handler.reject(DioException(requestOptions: options, error: error));
    }
  }

  void _sign(RequestOptions options, String token) {
    options.extra[_usedToken] = token;
    options.headers['authorization'] = 'Bearer $token';
  }
}
