import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medicalbooking_portal/core/domain/app_error.dart';
import 'package:medicalbooking_portal/core/http/api_client.dart';
import 'package:medicalbooking_portal/core/http/read_only_notice.dart';

http.Response _json(Object body, int status) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

// No automatic GET retries here: they would hide the first 503 and the notice is what these tests check.
ApiClient _clientWith(ReadOnlyNotice notice, Future<http.Response> Function(http.Request) answer) =>
    ApiClient(
      client: MockClient(answer),
      baseUrl: 'http://api.test/api/v1',
      readOnly: notice,
      retryDelays: const [],
    );

void main() {
  test('a READ_ONLY_MODE 503 turns the read-only notice on', () async {
    final notice = ReadOnlyNotice();
    final api = _clientWith(notice, (_) async => _json({'code': 'READ_ONLY_MODE'}, 503));

    await expectLater(api.get('/lab/orders'), throwsA(isA<AppError>()));

    expect(notice.active, isTrue);
  });

  test('the next answer from the API turns the notice off again', () async {
    final notice = ReadOnlyNotice();
    var calls = 0;
    final api = _clientWith(notice, (_) async {
      calls += 1;
      return calls == 1 ? _json({'code': 'READ_ONLY_MODE'}, 503) : _json({}, 200);
    });

    await expectLater(api.get('/lab/orders'), throwsA(isA<AppError>()));
    expect(notice.active, isTrue);

    await api.get('/lab/orders');
    expect(notice.active, isFalse);
  });

  test('a 503 without the read-only code does not turn the notice on', () async {
    final notice = ReadOnlyNotice();
    final api = _clientWith(notice, (_) async => _json({'code': 'DEPENDENCY_UNAVAILABLE'}, 503));

    await expectLater(api.get('/lab/orders'), throwsA(isA<AppError>()));

    expect(notice.active, isFalse);
  });
}
