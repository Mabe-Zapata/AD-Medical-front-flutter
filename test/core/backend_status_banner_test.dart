import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/core/http/backend_status.dart';
import 'package:medicalbooking_portal/shared/presentation/molecules/backend_status_banner.dart';

const _unavailable = 'El servicio no está disponible. Reintentamos automáticamente.';
const _recovered = 'Servicio restablecido.';

Map<String, Object> _body(String status) => {
  'status': status,
  'checks': {'sql': status == 'ok' ? 'up' : 'down', 'supabase': 'up', 'mongo': 'up'},
};

void main() {
  testWidgets('shows the unavailable notice while degraded and clears it once the service is back', (tester) async {
    var body = _body('degraded');
    final status = BackendStatusService(fetch: () async => body);
    addTearDown(status.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: BackendStatusBanner(status: status, child: const SizedBox.shrink()),
      ),
    );
    expect(find.text(_unavailable), findsNothing, reason: 'no notice before the first answer');

    await status.poll();
    await tester.pump();
    expect(find.text(_unavailable), findsOneWidget);

    body = _body('ok');
    await status.poll();
    await tester.pump();
    expect(find.text(_unavailable), findsNothing, reason: 'recovery clears the unavailable notice');
    expect(find.text(_recovered), findsOneWidget, reason: 'the user is told the service is back');

    await status.poll();
    await tester.pump();
    expect(find.text(_recovered), findsNothing);
  });
}
