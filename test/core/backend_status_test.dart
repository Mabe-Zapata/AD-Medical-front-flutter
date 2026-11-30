import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/core/http/backend_status.dart';

Map<String, Object> _body(String status, {String sql = 'up', String supabase = 'up', String mongo = 'up'}) => {
  'status': status,
  'checks': {'sql': sql, 'supabase': supabase, 'mongo': mongo},
};

void main() {
  test('polls every 15 s while not ok and every 60 s once ok', () async {
    var body = _body('degraded', sql: 'down');
    final status = BackendStatusService(fetch: () async => body);
    addTearDown(status.dispose);

    expect(status.pollInterval, const Duration(seconds: 15), reason: 'before the first answer');

    await status.poll();
    expect(status.pollInterval, const Duration(seconds: 15));

    body = _body('ok');
    await status.poll();
    expect(status.pollInterval, const Duration(seconds: 60));
  });

  test('exposes the three checks and whether writes and reads are available', () async {
    final status = BackendStatusService(
      fetch: () async => _body('degraded', sql: 'down', supabase: 'up', mongo: 'not_configured'),
    );
    addTearDown(status.dispose);

    await status.poll();

    expect(status.checks, {'sql': 'down', 'supabase': 'up', 'mongo': 'not_configured'});
    expect(status.writesAvailable, isFalse, reason: 'Azure SQL down means read-only mode');
    expect(status.readsAvailable, isTrue, reason: 'read-only mode still serves reads');
  });

  test('writes need SQL up', () async {
    final status = BackendStatusService(fetch: () async => _body('ok'));
    addTearDown(status.dispose);

    await status.poll();

    expect(status.writesAvailable, isTrue);
    expect(status.readsAvailable, isTrue);
  });

  test('a probe that cannot reach the backend counts as degraded with no reads', () async {
    final status = BackendStatusService(fetch: () async => throw StateError('offline'));
    addTearDown(status.dispose);

    await status.poll();

    expect(status.isOk, isFalse);
    expect(status.notice, BackendNotice.unavailable);
    expect(status.readsAvailable, isFalse);
    expect(status.pollInterval, const Duration(seconds: 15));
  });

  test('a degraded to ok transition marks recovery and notifies listeners', () async {
    var body = _body('degraded', sql: 'down');
    final status = BackendStatusService(fetch: () async => body);
    addTearDown(status.dispose);
    var notified = 0;
    status.addListener(() => notified++);

    await status.poll();
    expect(status.notice, BackendNotice.unavailable);

    body = _body('ok');
    await status.poll();

    expect(status.notice, BackendNotice.recovered);
    expect(notified, greaterThanOrEqualTo(2));

    await status.poll();
    expect(status.notice, BackendNotice.none, reason: 'the recovery notice is shown only for one ok check');
  });

  testWidgets('start polls on schedule and switches to the slower interval once ok', (tester) async {
    final answers = ['degraded', 'degraded', 'ok'];
    var calls = 0;
    final status = BackendStatusService(
      fetch: () async {
        calls++;
        return _body(answers[(calls - 1).clamp(0, answers.length - 1)]);
      },
    );

    status.start();
    await tester.pump();
    expect(calls, 1, reason: 'the first poll runs right away');

    await tester.pump(const Duration(seconds: 15));
    expect(calls, 2, reason: 'degraded polls every 15 s');

    await tester.pump(const Duration(seconds: 15));
    expect(calls, 3);
    expect(status.isOk, isTrue);

    await tester.pump(const Duration(seconds: 59));
    expect(calls, 3, reason: 'ok polls every 60 s, so nothing runs 59 s later');

    await tester.pump(const Duration(seconds: 1));
    expect(calls, 4);

    status.dispose();
  });
}
