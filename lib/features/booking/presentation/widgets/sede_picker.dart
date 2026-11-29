import 'package:flutter/material.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/features/booking/domain/usecases/sede_choice.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';

/// Presentational: the sedes as a filter over the free times. When the chosen sede has no free times of the
/// doctor, it names the other sedes where there are some, so the patient can switch in one tap.
class SedePicker extends StatelessWidget {
  const SedePicker({
    super.key,
    required this.sedes,
    required this.selected,
    required this.offered,
    required this.noFreeTimesHere,
    required this.onSelect,
  });

  final List<Branch> sedes;
  final Branch? selected;

  /// The other sedes with free times, offered when [noFreeTimesHere] is true.
  final List<SedeWithSlots> offered;
  final bool noFreeTimesHere;
  final ValueChanged<Branch> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sede in sedes)
              ChoiceChip(
                label: Text(sede.name),
                selected: selected?.id == sede.id,
                showCheckmark: false,
                selectedColor: Tokens.orangeSoft,
                onSelected: (_) => onSelect(sede),
              ),
          ],
        ),
        if (noFreeTimesHere) ...[
          const SizedBox(height: 10),
          Text(
            selected == null
                ? 'Este médico no tiene horarios libres ese día.'
                : 'Este médico no tiene horarios libres en ${selected!.name} ese día.',
            style: const TextStyle(color: Tokens.muted),
          ),
          if (offered.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final offer in offered)
                  ActionChip(
                    label: Text('${offer.sede.name} (${offer.free} libres)'),
                    onPressed: () => onSelect(offer.sede),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}
