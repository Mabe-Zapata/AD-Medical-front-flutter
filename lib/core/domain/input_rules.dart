/// What the text fields may contain and what counts as valid. These are the same rules as the staff app
/// (`AD-Medical-front-angular/src/app/core/domain/text.ts`): change them in both apps together, so the same
/// words are accepted and refused everywhere.
library;

/// Identity document and phone lengths of the patient portal. The form, the policy and the rules read them
/// from here, so they cannot disagree.
const cedulaLength = 10;
const passportMaxLength = 13;
const phoneMaxLength = 10;

// Emoji blocks, regional indicators, skin-tone modifiers, joiners and variation selectors. Written as ranges
// because Dart's RegExp does not take every Unicode property name the staff app uses.
final _emoji = RegExp(
  r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2300}-\u{23FF}\u{2B00}-\u{2BFF}\u{1F1E6}-\u{1F1FF}\u{1F3FB}-\u{1F3FF}'
  r'\u200B-\u200D\u2060\uFEFF\uFE0E\uFE0F\u20E3\u{E0020}-\u{E007F}]',
  unicode: true,
);

const _letters = 'a-zA-ZáéíóúÁÉÍÓÚñÑüÜ';
final _nameCharacters = RegExp('[^$_letters ]');
final _personName = RegExp('^[$_letters]+( [$_letters]+)*\$');
final _emailCharacters = RegExp(r'[^A-Za-z0-9._%+\-@]');
final _emailAddress = RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$');
final _whitespace = RegExp(r'\s');
final _passportCharacters = RegExp(r'[^A-Za-z0-9]');
final _digitsOnly = RegExp(r'[^0-9]');
final _cie11Characters = RegExp(r'[^A-Za-z0-9.\-]');

/// Removes emoji, and the joiners that glue them, from free text.
String stripEmoji(String text) => text.replaceAll(_emoji, '');

/// Names of the account (first and last): letters only, single spaces between words.
String sanitizePersonName(String text) =>
    stripEmoji(text).replaceAll(_nameCharacters, '').replaceAll(RegExp(' {2,}'), ' ').replaceFirst(RegExp('^ +'), '');

/// One or more words of letters separated by single spaces, 1 to 100 characters.
bool isValidPersonName(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty || trimmed.length > 100) return false;
  return _personName.hasMatch(trimmed);
}

/// Keeps only the characters an address can use. Emoji, spaces and zero-width characters never survive.
String sanitizeEmail(String text) => text.replaceAll(_emailCharacters, '');

/// A valid address: 3 to 255 characters, no spaces or emoji, and a domain of two letters or more.
bool isValidEmail(String text) {
  final trimmed = text.trim();
  if (trimmed.length < 3 || trimmed.length > 255) return false;
  if (stripEmoji(text) != text || _whitespace.hasMatch(trimmed)) return false;
  return _emailAddress.hasMatch(trimmed);
}

/// The document number as its type takes it. A cédula is digits only, at most [cedulaLength]; a passport is
/// letters and digits without separators, at most [passportMaxLength]. Any other type keeps the text as typed.
String sanitizeDocumentNumber(String? documentType, String text) => switch (documentType) {
  'CEDULA' => _upTo(stripEmoji(text).replaceAll(_digitsOnly, ''), cedulaLength),
  'PASAPORTE' => _upTo(stripEmoji(text).replaceAll(_passportCharacters, ''), passportMaxLength),
  _ => text,
};

/// Digits only, at most [phoneMaxLength]: the phone is written as the 10 digits of the national number.
String sanitizePhone(String text) => _upTo(stripEmoji(text).replaceAll(_digitsOnly, ''), phoneMaxLength);

/// Digits only: counts, doses and numbers typed in a text field.
String sanitizeDigits(String text) => text.replaceAll(_digitsOnly, '');

/// CIE-11 codes: letters, digits, dots and dashes (for example `BA00` or `BA00.0`).
String sanitizeCie11(String text) => stripEmoji(text).replaceAll(_cie11Characters, '');

String _upTo(String text, int max) => text.length > max ? text.substring(0, max) : text;
