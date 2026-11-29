import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/shared/presentation/molecules/password_field.dart';

void main() {
  Future<TextEditingController> pumpField(WidgetTester tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PasswordField(controller: controller, label: 'Contraseña')),
      ),
    );
    return controller;
  }

  testWidgets('every password field refuses emoji as it is typed', (tester) async {
    final controller = await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'clave😀segura');

    expect(controller.text, 'clavesegura');
  });

  testWidgets('a password stops at the 256 characters the API accepts', (tester) async {
    final controller = await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'a' * 300);

    expect(controller.text.length, 256);
  });
}
