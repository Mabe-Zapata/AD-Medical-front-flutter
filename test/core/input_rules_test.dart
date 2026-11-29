import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/core/domain/input_rules.dart';

void main() {
  group('input rules shared with the staff app', () {
    test('an emoji never survives a text field', () {
      expect(stripEmoji('Ana 😀'), 'Ana ');
    });

    test('a name keeps letters and accents, single spaces, and no digits or symbols', () {
      expect(sanitizePersonName('Ana1 María  Pé-rez'), 'Ana María Pérez');
      expect(sanitizePersonName('  Ana'), 'Ana');
    });

    test('an email keeps only the characters an address can use', () {
      expect(sanitizeEmail(' ana @demo.test😀 '), 'ana@demo.test');
    });

    test('a name is one or more words of letters, and at most 100 characters', () {
      expect(isValidPersonName('Ana María'), isTrue);
      expect(isValidPersonName('Ana1'), isFalse);
      expect(isValidPersonName('   '), isFalse);
      expect(isValidPersonName('a' * 101), isFalse);
    });

    test('an email needs a domain of two letters or more and no spaces', () {
      expect(isValidEmail('ana@demo.test'), isTrue);
      expect(isValidEmail('ana@demo.c'), isFalse);
      expect(isValidEmail('ana @demo.test'), isFalse);
      expect(isValidEmail('ab'), isFalse);
    });

    test('a cédula takes digits only, a passport letters and digits only', () {
      expect(sanitizeDocumentNumber('CEDULA', '17-12 3a4'), '171234');
      expect(sanitizeDocumentNumber('PASAPORTE', 'ab-12 3'), 'ab123');
      expect(sanitizeDocumentNumber(null, 'x1'), 'x1');
    });

    test('a phone takes digits only, at most 10', () {
      expect(sanitizePhone('+593 99-123 4567x'), '5939912345');
      expect(sanitizePhone('0991234567'), '0991234567');
    });

    test('a cédula stops at 10 digits, and a passport at 13 characters', () {
      expect(sanitizeDocumentNumber('CEDULA', '17123456789'), '1712345678');
      expect(sanitizeDocumentNumber('PASAPORTE', 'ABCDEFGHIJKLMNOP'), 'ABCDEFGHIJKLM');
    });

    test('a count or a dose takes digits only', () {
      expect(sanitizeDigits('1a2,5'), '125');
    });

    test('a CIE-11 code keeps letters, digits, dots and dashes', () {
      expect(sanitizeCie11('BA00.0 ?'), 'BA00.0');
    });
  });
}
