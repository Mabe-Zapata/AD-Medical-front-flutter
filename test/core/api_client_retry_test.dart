import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medicalbooking_portal/core/domain/app_error.dart';
import 'package:medicalbooking_portal/core/http/api_client.dart';

http.Response _json(Object body, int status) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

void main() {
  ApiClient clientFor(MockClient mock, {String? token = 'jwt', void Function()? onUnauthorized}) => ApiClient(
    client: mock,
    baseUrl: 'http://api.test/api/v1',
    token: () => token,
    onUnauthorized: onUnauthorized,
  );

  group('retries idempotent reads (GET) only', () {
    test('a GET answered 503 is retried and then succeeds', () async {
      var calls = 0;
      final api = clientFor(
        MockClient((_) async {
          calls++;
          return calls == 1 ? _json({'detail': 'busy'}, 503) : _json({'ok': true}, 200);
        }),
      );

      expect(await api.get('/me'), {'ok': true});
      expect(calls, 2);
    });

    test('a GET answered 502 or 504 is retried too', () async {
      for (final status in [502, 504]) {
        var calls = 0;
        final api = clientFor(
          MockClient((_) async {
            calls++;
            return calls == 1 ? _json({'detail': 'gateway'}, status) : _json({'ok': true}, 200);
          }),
        );

        expect(await api.get('/me'), {'ok': true}, reason: 'status $status');
        expect(calls, 2, reason: 'status $status');
      }
    });

    test('a GET gives up after three retries and keeps the mapped error', () async {
      var calls = 0;
      final api = clientFor(
        MockClient((_) async {
          calls++;
          return _json({'detail': 'down'}, 503);
        }),
      );

      await expectLater(
        api.get('/me'),
        throwsA(isA<AppError>().having((e) => e.kind, 'kind', ErrorKind.unavailable)),
      );
      expect(calls, 4, reason: 'one attempt plus three retries');
    });

    test('a GET that fails with a network error is retried', () async {
      var calls = 0;
      final api = clientFor(
        MockClient((_) async {
          calls++;
          if (calls == 1) throw http.ClientException('offline');
          return _json({'ok': true}, 200);
        }),
      );

      expect(await api.get('/me'), {'ok': true});
      expect(calls, 2);
    });

    test('a GET answered with a client error is not retried', () async {
      var calls = 0;
      final api = clientFor(
        MockClient((_) async {
          calls++;
          return _json({'detail': 'missing'}, 404);
        }),
      );

      await expectLater(api.get('/x'), throwsA(isA<AppError>().having((e) => e.kind, 'kind', ErrorKind.notFound)));
      expect(calls, 1);
    });

    test('a GET answered 503 with READ_ONLY_MODE is retried, then reported as read-only', () async {
      var calls = 0;
      final api = clientFor(
        MockClient((_) async {
          calls++;
          return _json({'detail': 'read only', 'code': 'READ_ONLY_MODE'}, 503);
        }),
      );

      await expectLater(api.get('/x'), throwsA(isA<AppError>().having((e) => e.kind, 'kind', ErrorKind.readOnly)));
      expect(calls, 4);
    });

    test('a POST is never retried, even when the server answers 503', () async {
      var calls = 0;
      final api = clientFor(
        MockClient((_) async {
          calls++;
          return _json({'detail': 'busy'}, 503);
        }),
      );

      await expectLater(
        api.post('/appointments', body: {'a': 1}),
        throwsA(isA<AppError>().having((e) => e.kind, 'kind', ErrorKind.unavailable)),
      );
      expect(calls, 1);
    });

    test('PUT and DELETE are never retried', () async {
      var calls = 0;
      final api = clientFor(
        MockClient((_) async {
          calls++;
          return _json({'detail': 'busy'}, 503);
        }),
      );

      await expectLater(api.put('/me', body: {}), throwsA(isA<AppError>()));
      await expectLater(api.delete('/me'), throwsA(isA<AppError>()));
      expect(calls, 2);
    });

    test('a 401 on a GET still ends the session once, without a retry', () async {
      var calls = 0;
      var unauthorized = 0;
      final api = clientFor(
        MockClient((_) async {
          calls++;
          return _json({'detail': 'expired'}, 401);
        }),
        onUnauthorized: () => unauthorized++,
      );

      await expectLater(api.get('/me'), throwsA(isA<AppError>().having((e) => e.kind, 'kind', ErrorKind.unauthenticated)));
      expect(calls, 1);
      expect(unauthorized, 1);
    });

    test('the default backoff is 500 ms, 1 s and 2 s', () {
      expect(ApiClient.defaultRetryDelays, const [Duration(milliseconds: 500), Duration(seconds: 1), Duration(seconds: 2)]);
    });
  });

  group('status probe', () {
    test('getAtOrigin calls the path outside /api/v1', () async {
      late Uri seen;
      final api = clientFor(
        MockClient((request) async {
          seen = request.url;
          return _json({'status': 'ok', 'checks': {}}, 200);
        }),
      );

      await api.getAtOrigin('/health/dependencies');
      expect(seen.toString(), 'http://api.test/health/dependencies');
    });
  });
}
