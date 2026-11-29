import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/auth/presentation/widgets/registration_inputs.dart';
import 'package:medicalbooking_portal/shared/presentation/atoms/text_formatters.dart';

/// What the field shows after the person types [text], with the cursor at its end.
String _typed(TextInputFormatter formatter, String text) => formatter
    .formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length)),
    )
    .text;

void main() {
  test('a name drops digits and symbols, and never starts with or doubles a space', () {
    const names = PersonNameFormatter();

    expect(_typed(names, 'Ana1-#'), 'Ana');
    expect(_typed(names, '  Ana'), 'Ana');
    expect(_typed(names, 'Ana  María'), 'Ana María');
    expect(_typed(names, 'Ana \u{1F600}'), 'Ana ');
  });

  test('a password drops emoji wherever they appear', () {
    expect(_typed(const NoEmojiFormatter(), 'clave\u{1F600}segura'), 'clavesegura');
  });

  test('a cédula takes digits only, and a passport letters and digits', () {
    expect(_typed(documentFormatters('CEDULA').first, '17a10'), '1710');
    expect(_typed(documentFormatters('PASAPORTE').first, 'ab-12'), 'ab12');
    expect(documentMaxLength('CEDULA'), 10);
    expect(documentMaxLength('PASAPORTE'), 20);
    expect(documentMaxLength(null), isNull);
  });
}
