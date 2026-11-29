import 'package:flutter/material.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/core/domain/personal_data.dart';
import 'package:medicalbooking_portal/shared/presentation/molecules/date_lists_field.dart';

/// Presentational: sex registered at birth, as two chips. Reports the choice; the parent owns it.
class SexChoice extends StatelessWidget {
  const SexChoice({super.key, required this.value, required this.onChanged, this.errorText});

  final BiologicalSex? value;
  final ValueChanged<BiologicalSex> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Sexo', style: TextStyle(fontWeight: FontWeight.w700, color: Tokens.slate900)),
      const SizedBox(height: 2),
      const Text(
        'Los rangos de referencia de tus análisis dependen de él.',
        style: TextStyle(fontSize: 12, color: Tokens.muted, height: 1.4),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 10,
        children: [
          for (final sex in BiologicalSex.values)
            ChoiceChip(
              label: Text(sex.label),
              selected: value == sex,
              showCheckmark: false,
              selectedColor: Tokens.orangeSoft,
              onSelected: (_) => onChanged(sex),
            ),
        ],
      ),
      if (errorText != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(errorText!, style: const TextStyle(color: Tokens.danger, fontSize: 12)),
        ),
    ],
  );
}

/// Presentational: a birth date chosen from day, month and year lists. Going back 30 years is one filtered tap on the
/// year, not thirty months of arrows. The parent receives a date only once all three are chosen.
class BirthDateField extends StatelessWidget {
  const BirthDateField({super.key, required this.value, required this.onChanged, this.errorText, this.today});

  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String? errorText;

  /// Today; a test can fix it.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final now = today ?? DateTime.now();
    return DateListsField(
      fieldKey: const ValueKey('birth-date'),
      value: value,
      firstDate: DateTime(now.year - maxAgeYears, now.month, now.day),
      lastDate: DateTime(now.year, now.month, now.day),
      errorText: errorText,
      onChanged: (date) {
        if (date != null) onChanged(date);
      },
    );
  }
}
