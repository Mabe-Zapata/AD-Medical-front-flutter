import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/shared/presentation/atoms/text_formatters.dart';

String _cleaned(String text) => const NoEmojiFormatter()
    .formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length)),
    )
    .text;

void main() {
  test('every kind of emoji is removed, leaving no blank space behind', () {
    expect(_cleaned('a\u{1F600}b'), 'ab');
    expect(_cleaned('a\u{1F44D}\u{1F3FD}b'), 'ab');
    expect(_cleaned('a\u{1F1EA}\u{1F1F8}b'), 'ab');
    expect(_cleaned('a\u{1F468}\u{200D}\u{1F469}b'), 'ab');
    expect(_cleaned('a1\u{FE0F}\u{20E3}b'), 'a1b');
    expect(_cleaned('a\u{2764}\u{FE0F}b'), 'ab');
    expect(_cleaned('a\u{2B50}b'), 'ab');
  });

  test('accents, ñ and ordinary punctuation are kept', () {
    expect(_cleaned('Árbol ñandú, ¿sí? 50%'), 'Árbol ñandú, ¿sí? 50%');
  });
}
