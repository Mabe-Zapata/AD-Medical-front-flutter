import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/core/domain/input_rules.dart';
import 'package:medicalbooking_portal/shared/presentation/atoms/rule_formatter.dart';

TextEditingValue _typed(String text, int caret) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: caret),
);

void main() {
  test('a typed or pasted digit in a name is removed as it is typed, and the caret stays put', () {
    final formatter = RuleFormatter(sanitizePersonName);

    final result = formatter.formatEditUpdate(
      const TextEditingValue(text: 'Ana', selection: TextSelection.collapsed(offset: 3)),
      _typed('Ana1', 4),
    );

    expect(result.text, 'Ana');
    expect(result.selection, const TextSelection.collapsed(offset: 3));
  });

  test('a value the rule already accepts passes through untouched', () {
    final formatter = RuleFormatter(sanitizeEmail);
    final value = _typed('ana@demo.test', 13);

    expect(identical(formatter.formatEditUpdate(value, value), value), isTrue);
  });
}
