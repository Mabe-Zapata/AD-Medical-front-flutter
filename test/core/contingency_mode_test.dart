import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/core/http/backend_status.dart';
import 'package:medicalbooking_portal/core/http/contingency_mode.dart';

void main() {
  /// A status service whose next poll answers with the SQL check [sqlUp].
  Future<BackendStatusService> statusWith({required bool sqlUp}) async {
    final status = BackendStatusService(
      fetch: () async => {
        'status': sqlUp ? 'ok' : 'degraded',
        'checks': {'sql': sqlUp ? 'up' : 'down', 'supabase': 'up', 'mongo': 'up'},
      },
    );
    await status.poll();
    return status;
  }

  test('is on when the status reports the SQL check as down', () async {
    final mode = ContingencyMode(status: await statusWith(sqlUp: false));
    expect(mode.active, isTrue);
  });

  test('is off when the status is ok and no primary read failed', () async {
    final mode = ContingencyMode(status: await statusWith(sqlUp: true));
    expect(mode.active, isFalse);
  });

  test('is off before the first status answer, so the primary is used at startup', () {
    final mode = ContingencyMode(status: BackendStatusService(fetch: () async => null));
    expect(mode.active, isFalse);
  });

  test('turns on when a primary read answers READ_ONLY_MODE while the status is ok', () async {
    final mode = ContingencyMode(status: await statusWith(sqlUp: true));
    mode.markReadOnly();
    expect(mode.active, isTrue);
  });

  test('turns off only when the status is ok and a primary read succeeds', () async {
    final mode = ContingencyMode(status: await statusWith(sqlUp: true))..markReadOnly();
    expect(mode.active, isTrue);
    mode.markPrimaryOk();
    expect(mode.active, isFalse);
  });

  test('stays on after a primary read succeeds while the status still reports SQL down', () async {
    final mode = ContingencyMode(status: await statusWith(sqlUp: false))..markReadOnly();
    mode.markPrimaryOk();
    expect(mode.active, isTrue);
  });

  test('notifies its listeners only when the mode actually switches', () async {
    final mode = ContingencyMode(status: await statusWith(sqlUp: true));
    var notifications = 0;
    mode.addListener(() => notifications++);
    mode.markReadOnly();
    mode.markReadOnly();
    expect(notifications, 1);
    mode.markPrimaryOk();
    expect(notifications, 2);
  });
}
