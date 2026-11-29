import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Hides the length counter of a short field: the limit is enforced while typing, and the counter would only
/// add noise next to it. Long free text (reasons, notes) keeps its own counter.
Widget? hiddenCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  int? maxLength,
}) => null;

/// Applies a text rule to every edit, pasted text included, as the staff app does while typing. The caret
/// stays where the person left it, even when characters before it were removed.
class RuleFormatter extends TextInputFormatter {
  RuleFormatter(this.rule);

  final String Function(String text) rule;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = rule(newValue.text);
    if (text == newValue.text) return newValue;
    final caret = newValue.selection.baseOffset.clamp(0, newValue.text.length);
    final offset = rule(newValue.text.substring(0, caret)).length.clamp(0, text.length);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: offset));
  }
}
