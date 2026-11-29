import 'package:flutter/services.dart';
import 'package:medicalbooking_portal/core/domain/contact_rules.dart';

/// Keeps only the characters an email address can use. Spaces, accents and emoji never appear as they are typed or
/// pasted; the format itself is checked on submit with [isValidEmail].
final emailFormatters = <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._%+\-@]'))];

/// Digits only, for phone numbers. The length is limited by the field's `maxLength`.
final phoneFormatters = <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly];

/// A quantity with up to five whole digits and two decimals. A comma becomes a point; a keystroke that breaks the shape
/// is refused, so the field only ever holds something that could be a quantity.
class DecimalQuantityFormatter extends TextInputFormatter {
  const DecimalQuantityFormatter();

  static final _shape = RegExp(r'^\d{0,5}(\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.replaceAll(',', '.').replaceAll(RegExp(r'[^0-9.]'), '');
    if (!_shape.hasMatch(text)) return oldValue;
    final offset = newValue.selection.end.clamp(0, text.length);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: offset));
  }
}

/// Digits only, and no number above [max]: the keystroke that would go over it is refused, so the field never holds
/// a value the form would reject.
class MaxIntegerFormatter extends TextInputFormatter {
  const MaxIntegerFormatter(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return TextEditingValue(text: digits, selection: TextSelection.collapsed(offset: 0));
    final value = int.tryParse(digits);
    if (value == null || value > max) return oldValue;
    return TextEditingValue(text: digits, selection: TextSelection.collapsed(offset: digits.length));
  }
}

/// Drops the spaces at the start of a text, typed or pasted. A trailing space is kept while typing and flagged on submit.
class NoLeadingSpacesFormatter extends TextInputFormatter {
  const NoLeadingSpacesFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.replaceFirst(RegExp(r'^\s+'), '');
    final offset = newValue.selection.end.clamp(0, text.length);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: offset));
  }
}

/// Removes emoji wherever they appear, pasted text included.
class NoEmojiFormatter extends TextInputFormatter {
  const NoEmojiFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.replaceAll(emojiPattern, '');
    final offset = newValue.selection.end.clamp(0, text.length);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: offset));
  }
}
