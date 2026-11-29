import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/shared/presentation/atoms/text_formatters.dart';

TextEditingValue _typed(String previous, String text) => const MaxIntegerFormatter(100).formatEditUpdate(
  TextEditingValue(text: previous, selection: TextSelection.collapsed(offset: previous.length)),
  TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length)),
);

void main() {
  test('a number up to the maximum is kept, and the keystroke that goes over it is refused', () {
    expect(_typed('9', '99').text, '99');
    expect(_typed('99', '100').text, '100');
    expect(_typed('100', '1000').text, '100');
    expect(_typed('10', '10a').text, '10');
  });
}
