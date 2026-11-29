/// Longest address the portal accepts (the practical limit of an email address, RFC 5321).
const maxEmailLength = 254;

/// Ecuadorian mobile numbers: ten digits, starting with 09.
const phoneDigits = 10;

final _emailFormat = RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$');

/// A normal address, such as `nombre@dominio.com`: letters, digits and `._%+-` before the `@`, a domain with a
/// top-level part of two or more letters, and no spaces, double dots or dots at the edges of the name.
bool isValidEmail(String email) =>
    email.length <= maxEmailLength &&
    _emailFormat.hasMatch(email) &&
    !email.contains('..') &&
    !email.startsWith('.') &&
    !email.split('@').first.endsWith('.');

/// True when [digits] is a ten-digit number starting with 09, with nothing else in it.
bool isValidPhone(String digits) => RegExp(r'^09\d{8}$').hasMatch(digits);

/// Emoji and everything that builds one: every symbol (So), lone surrogates, skin-tone modifiers, regional
/// indicators, zero-width joiners, variation selectors, keycap marks and emoji tags. Letters with accents are not
/// affected, since they are letters, not symbols. Shared with the input formatters so typing and pasting agree.
final emojiPattern = RegExp(
  r'[\p{So}\p{Cs}\u{1F3FB}-\u{1F3FF}\u{200B}-\u{200D}\u{2060}\u{20E3}\u{FE0E}\u{FE0F}\u{E0020}-\u{E007F}]',
  unicode: true,
);
