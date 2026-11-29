import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/clinical_history/domain/entities/patient_history.dart';
import 'package:medicalbooking_portal/features/clinical_history/presentation/widgets/declaration_form.dart';

Future<void> _pump(WidgetTester tester, HistoryKind kind) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: DeclarationForm(
            kind: kind,
            catalog: (_, {query}) async => const [],
            onSubmit: (_) async {},
            today: DateTime(2026, 11, 14),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _shown(WidgetTester tester, String label) =>
    tester.widget<TextField>(find.widgetWithText(TextField, label)).controller!.text;

void main() {
  testWidgets('the dose quantity takes digits and one decimal point, and a comma becomes a point', (tester) async {
    await _pump(tester, HistoryKind.medication);
    const label = 'Cantidad (opcional, ej. 0.5)';

    await tester.enterText(find.widgetWithText(TextField, label), '5a');
    expect(_shown(tester, label), '5');

    await tester.enterText(find.widgetWithText(TextField, label), '2,5');
    expect(_shown(tester, label), '2.5');
  });

  testWidgets('the dose quantity refuses a third decimal', (tester) async {
    await _pump(tester, HistoryKind.medication);
    const label = 'Cantidad (opcional, ej. 0.5)';

    await tester.enterText(find.widgetWithText(TextField, label), '1.23');
    await tester.enterText(find.widgetWithText(TextField, label), '1.234');

    expect(_shown(tester, label), '1.23');
  });

  testWidgets('the frequency takes text such as cada 8 horas', (tester) async {
    await _pump(tester, HistoryKind.medication);
    await tester.enterText(find.widgetWithText(TextField, 'Frecuencia (opcional, por ejemplo cada 8 horas)'), 'cada 8 horas');
    expect(_shown(tester, 'Frecuencia (opcional, por ejemplo cada 8 horas)'), 'cada 8 horas');
  });

  testWidgets('the dose number takes digits only', (tester) async {

    await _pump(tester, HistoryKind.vaccine);
    await tester.enterText(find.widgetWithText(TextField, 'Número de dosis (1 a 10)'), '2b');
    expect(_shown(tester, 'Número de dosis (1 a 10)'), '2');
  });

  testWidgets('each text field shows its counter', (tester) async {
    await _pump(tester, HistoryKind.medication);
    expect(find.text('0/150'), findsOneWidget);
    expect(find.text('0/80'), findsOneWidget);
    expect(find.text('0/8'), findsOneWidget);
  });

  testWidgets('an emoji typed in a text field never appears', (tester) async {
    await _pump(tester, HistoryKind.medication);

    await tester.enterText(find.widgetWithText(TextField, 'Medicamento'), 'Ibu\u{1F600}profeno');

    expect(_shown(tester, 'Medicamento'), 'Ibuprofeno');
  });

  testWidgets('leading spaces are dropped as typed, and trailing spaces block the submit', (tester) async {
    await _pump(tester, HistoryKind.medication);

    await tester.enterText(find.widgetWithText(TextField, 'Medicamento'), '   Ibuprofeno ');
    expect(_shown(tester, 'Medicamento'), 'Ibuprofeno ');

    await tester.tap(find.text('Declarar'));
    await tester.pumpAndSettle();

    expect(find.text('No empieces ni termines con espacios.'), findsOneWidget);
  });
}
