import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/booking/domain/usecases/sede_choice.dart';
import 'package:medicalbooking_portal/features/booking/presentation/widgets/sede_picker.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';

const _north = Branch(id: 'north', name: 'Sede Norte', address: 'Norte');
const _south = Branch(id: 'south', name: 'Sede Sur', address: 'Sur');

Widget _host(SedePicker picker) => MaterialApp(home: Scaffold(body: picker));

void main() {
  testWidgets('tapping a sede reports that sede', (tester) async {
    Branch? chosen;
    await tester.pumpWidget(
      _host(
        SedePicker(
          sedes: const [_north, _south],
          selected: _north,
          offered: const [],
          noFreeTimesHere: false,
          onSelect: (sede) => chosen = sede,
        ),
      ),
    );

    await tester.tap(find.text('Sede Sur'));

    expect(chosen, _south);
  });

  testWidgets(
    'without free times in the chosen sede, it names the sedes that have them and switches to one',
    (tester) async {
      Branch? chosen;
      await tester.pumpWidget(
        _host(
          SedePicker(
            sedes: const [_north, _south],
            selected: _north,
            offered: const [SedeWithSlots(_south, 3)],
            noFreeTimesHere: true,
            onSelect: (sede) => chosen = sede,
          ),
        ),
      );

      expect(
        find.text(
          'Este médico no tiene horarios libres en Sede Norte ese día.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Sede Sur (3 libres)'));

      expect(chosen, _south);
    },
  );
}
