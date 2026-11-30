import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/clinical_history/domain/entities/patient_history.dart';
import 'package:medicalbooking_portal/features/clinical_history/presentation/widgets/declaration_form.dart';

Future<List<CatalogOption>> _catalog(String name, {String? query}) async {
  if (name != 'cie11') return const [];
  return const [CatalogOption(code: 'BA00', name: 'Asma')];
}

Future<List<Declaration>> _pumpForm(WidgetTester tester, List<Declaration> sent) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: DeclarationForm(
            kind: HistoryKind.antecedent,
            catalog: _catalog,
            today: DateTime(2026, 11, 30),
            onSubmit: (declaration) async => sent.add(declaration),
          ),
        ),
      ),
    ),
  );
  return sent;
}

void main() {
  testWidgets('a code picked from the catalog is the one declared', (tester) async {
    final sent = await _pumpForm(tester, []);

    await tester.enterText(find.byType(TextField).at(0), 'Asma en la infancia');
    await tester.enterText(find.byType(TextField).at(2), 'as');
    await tester.pumpAndSettle();
    await tester.tap(find.text('BA00 · Asma'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Declarar'));
    await tester.tap(find.text('Declarar'));
    await tester.pumpAndSettle();

    expect(sent, hasLength(1));
    expect((sent.single as AntecedentDeclaration).cie11, 'BA00');
  });

  testWidgets('a code typed without picking it is refused and never sent', (tester) async {
    final sent = await _pumpForm(tester, []);

    await tester.enterText(find.byType(TextField).at(0), 'Asma en la infancia');
    await tester.enterText(find.byType(TextField).at(2), 'BA00');
    await tester.pumpAndSettle();
    // The person leaves the code field (its suggestions close) before sending.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Declarar'));
    await tester.tap(find.text('Declarar'));
    await tester.pumpAndSettle();

    expect(sent, isEmpty);
    expect(find.textContaining('Elige el código de la lista'), findsOneWidget);
  });
}
