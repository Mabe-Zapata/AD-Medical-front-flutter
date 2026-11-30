import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:medicalbooking_portal/core/domain/app_error.dart';
import 'package:medicalbooking_portal/core/http/read_only_notice.dart';

/// The code the backend sends with a 503 while its primary database is unreachable.
const _readOnlyCode = 'READ_ONLY_MODE';

/// Thin wrapper over `http.Client` for the backend REST API: base URL, bearer token,
/// JSON in and out, and RFC 9457 problem+json mapped to [AppError].
class ApiClient {
  ApiClient({
    required this._client,
    required this.baseUrl,
    this.token,
    this.onUnauthorized,
    this.timeout = const Duration(seconds: 20),
    this.readOnly,
    this.retryDelays = defaultRetryDelays,
  });

  /// Waits before each automatic retry of a GET: at most three retries, doubling the wait.
  static const List<Duration> defaultRetryDelays = [
    Duration(milliseconds: 500),
    Duration(seconds: 1),
    Duration(seconds: 2),
  ];

  final http.Client _client;

  /// Turned on by a READ_ONLY_MODE 503 and off by the next successful answer.
  final ReadOnlyNotice? readOnly;

  /// Absolute (`https://host/api/v1`) or origin-relative (`/api/v1`).
  final String baseUrl;

  /// The current bearer token, read on every call so a new session is picked up.
  final String? Function()? token;

  /// Called when the API rejects the token of a signed-in session (401).
  final void Function()? onUnauthorized;
  final Duration timeout;

  /// One wait per automatic retry. Only GET requests are retried; the list length is the retry limit.
  final List<Duration> retryDelays;

  Future<Object?> get(String path, {Map<String, String>? query, String? bearer}) =>
      _send('GET', path, query: query, bearer: bearer);

  /// GET on the origin, outside `/api/v1` (for example `/health/dependencies`).
  Future<Object?> getAtOrigin(String path) async {
    final response = await _request('GET', path, atOrigin: true);
    return response.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
  }

  /// [authenticated] is false only for the login call, where a 401 means wrong credentials.
  Future<Object?> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
    bool authenticated = true,
  }) => _send('POST', path, body: body, headers: headers, authenticated: authenticated);

  Future<Object?> put(String path, {Object? body}) => _send('PUT', path, body: body);

  Future<Object?> delete(String path) => _send('DELETE', path);

  Uri _uri(String path, Map<String, String>? query, {bool atOrigin = false}) {
    final Uri uri;
    if (atOrigin) {
      // Same scheme and host as the API, without its `/api/v1` prefix.
      uri = Uri.parse(baseUrl).replace(path: path);
    } else {
      final base = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
      uri = Uri.parse('$base$path');
    }
    // Origin-relative URLs resolve against the page, as `fetch` does in the browser.
    final absolute = uri.hasScheme ? uri : Uri.base.resolveUri(uri);
    return query == null ? absolute : absolute.replace(queryParameters: query);
  }

  /// A binary body, such as a PDF. Errors are mapped like the JSON calls.
  Future<List<int>> getBytes(String path, {String? bearer}) async {
    final response = await _request(
      'GET',
      path,
      accept: 'application/pdf',
      bearer: bearer,
    );
    return response.bodyBytes;
  }

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Map<String, String>? headers,
    bool authenticated = true,
    String? bearer,
  }) async {
    final response = await _request(
      method,
      path,
      query: query,
      body: body,
      headers: headers,
      authenticated: authenticated,
      bearer: bearer,
    );
    return response.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
  }

  /// Sends the request. A GET that fails on a connection error or with 502, 503 or 504 is retried
  /// after each wait in [retryDelays]; every other request is sent once.
  Future<http.Response> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Map<String, String>? headers,
    bool authenticated = true,
    String? bearer,
    String accept = 'application/json',
    bool atOrigin = false,
  }) async {
    for (var retry = 0; ; retry++) {
      try {
        return await _attempt(
          method,
          path,
          query: query,
          body: body,
          headers: headers,
          authenticated: authenticated,
          bearer: bearer,
          accept: accept,
          atOrigin: atOrigin,
        );
      } on AppError catch (error) {
        if (method != 'GET' || !_isRetryable(error) || retry >= retryDelays.length) rethrow;
        await Future<void>.delayed(retryDelays[retry]);
      }
    }
  }

  static bool _isRetryable(AppError error) =>
      error.kind == ErrorKind.network || error.status == 502 || error.status == 503 || error.status == 504;

  Future<http.Response> _attempt(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Map<String, String>? headers,
    required bool authenticated,
    String? bearer,
    required String accept,
    required bool atOrigin,
  }) async {
    final request = http.Request(method, _uri(path, query, atOrigin: atOrigin));
    request.headers['Accept'] = accept;
    // The origin probe is public: it never carries the session token.
    final current = atOrigin ? null : (bearer ?? token?.call());
    if (current != null) request.headers['Authorization'] = 'Bearer $current';
    if (headers != null) request.headers.addAll(headers);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(timeout));
    } on TimeoutException {
      throw const AppError(ErrorKind.network, 'Request timed out');
    } on http.ClientException catch (e) {
      throw AppError(ErrorKind.network, e.message);
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      readOnly?.leave();
      return response;
    }
    final error = _problem(response, authenticated: authenticated);
    if (error.kind == ErrorKind.readOnly) readOnly?.enter();
    if (response.statusCode == 401 && authenticated && current != null) onUnauthorized?.call();
    throw error;
  }

  AppError _problem(http.Response response, {required bool authenticated}) {
    String detail = 'HTTP ${response.statusCode}';
    String? correlationId;
    String? code;
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map) {
        if (body['detail'] is String) detail = body['detail'] as String;
        if (body['correlation_id'] is String) correlationId = body['correlation_id'] as String;
        if (body['code'] is String) code = body['code'] as String;
      }
    } on FormatException {
      // Not JSON (for example an Nginx error page): the status code is enough.
    }
    final kind = switch (response.statusCode) {
      401 => authenticated ? ErrorKind.unauthenticated : ErrorKind.invalidCredentials,
      403 => ErrorKind.forbidden,
      404 => ErrorKind.notFound,
      409 => ErrorKind.conflict,
      422 => ErrorKind.validation,
      429 => ErrorKind.rateLimited,
      503 when code == _readOnlyCode => ErrorKind.readOnly,
      // Nginx or the load balancer answer these when no replica is up, or the database is down.
      502 || 503 || 504 => ErrorKind.unavailable,
      _ => ErrorKind.unknown,
    };
    return AppError(kind, detail, correlationId: correlationId, status: response.statusCode, code: code);
  }

  void close() => _client.close();
}
