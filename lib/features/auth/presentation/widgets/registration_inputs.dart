import 'package:flutter/services.dart';

/// Letters and single spaces only: digits, symbols and emoji are dropped as they are typed, and a leading or doubled
/// space never appears. A space at the end is kept, since the next word needs it; submitting flags it.
class PersonNameFormatter extends TextInputFormatter {
  const PersonNameFormatter();

  static final _forbidden = RegExp('[^a-zA-ZáéíóúÁÉÍÓÚñÑüÜ ]');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.replaceAll(_forbidden, '').replaceAll(RegExp(' {2,}'), ' ').replaceFirst(RegExp('^ +'), '');
    return _withText(newValue, text);
  }
}

/// The identity document follows the document type: a cédula takes digits only (10), a passport letters and digits
/// (up to 20). Until a type is chosen the field takes anything, and the form asks for the type first.
List<TextInputFormatter> documentFormatters(String? documentType) => switch (documentType) {
  'CEDULA' => [FilteringTextInputFormatter.digitsOnly],
  'PASAPORTE' => [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]'))],
  _ => const [],
};

/// Length limit that goes with [documentFormatters]; null means no limit until a type is chosen.
int? documentMaxLength(String? documentType) => switch (documentType) {
  'CEDULA' => 10,
  'PASAPORTE' => 20,
  _ => null,
};

TextEditingValue _withText(TextEditingValue value, String text) {
  final offset = value.selection.end.clamp(0, text.length);
  return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: offset));
}
