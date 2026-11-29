import 'package:medicalbooking_portal/core/domain/contact_rules.dart';
import 'package:medicalbooking_portal/core/domain/personal_data.dart';
import 'package:medicalbooking_portal/features/auth/domain/entities/new_patient_account.dart';

/// The backend refuses passwords shorter than this (`MIN_PASSWORD_LENGTH` of its identity module).
const minPasswordLength = 12;

/// Longest first or last name the portal accepts (same limit as the staff app).
const maxNameLength = 100;

/// Longest password the portal accepts; the field shows the count as the person types.
const maxPasswordLength = 128;

enum RegistrationProblem {
  firstName,
  firstNameLetters,
  lastName,
  lastNameLetters,
  email,
  document,
  phone,
  sex,
  birthDate,
  passwordLength,
  passwordSpaces,
  passwordEmoji,
}

final _cedula = RegExp(r'^\d{10}$');
final _passport = RegExp(r'^[A-Z0-9]{6,20}$');

/// Letters (Spanish accents and ñ included), with single spaces between words. No digits, symbols or emoji.
final _personName = RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ]+( [a-zA-ZáéíóúÁÉÍÓÚñÑüÜ]+)*$');


/// Everything wrong with [account]. Names and password are checked as typed (a trailing space is an error, not
/// something to trim away); the rest is checked normalized, the way it is sent. Empty means it can be sent. [now]
/// is today, so a test can fix it.
List<RegistrationProblem> registrationProblems(NewPatientAccount account, {DateTime? now}) {
  final sent = account.normalized();
  return [
    if (account.firstName.isEmpty) RegistrationProblem.firstName,
    if (account.firstName.isNotEmpty && !isValidPersonName(account.firstName)) RegistrationProblem.firstNameLetters,
    if (account.lastName.isEmpty) RegistrationProblem.lastName,
    if (account.lastName.isNotEmpty && !isValidPersonName(account.lastName)) RegistrationProblem.lastNameLetters,
    if (!isValidEmail(sent.email)) RegistrationProblem.email,
    if (!_documentIsValid(sent)) RegistrationProblem.document,
    if (sent.phone != null && !isValidPhone(sent.phone!)) RegistrationProblem.phone,
    if (sent.sex == null) RegistrationProblem.sex,
    if (sent.birthDate == null || !isValidBirthDate(sent.birthDate!, now ?? DateTime.now()))
      RegistrationProblem.birthDate,
    if (account.password.length < minPasswordLength) RegistrationProblem.passwordLength,
    if (account.password != account.password.trim()) RegistrationProblem.passwordSpaces,
    if (emojiPattern.hasMatch(account.password)) RegistrationProblem.passwordEmoji,
  ];
}

/// One or more words of letters, separated by single spaces, at most [maxNameLength] characters.
bool isValidPersonName(String name) => name.length <= maxNameLength && _personName.hasMatch(name);

bool _documentIsValid(NewPatientAccount account) => switch (account.documentType) {
  'CEDULA' => _cedula.hasMatch(account.documentNumber) && isValidCedula(account.documentNumber),
  'PASAPORTE' => _passport.hasMatch(account.documentNumber),
  _ => false,
};

/// Ecuadorian cédula: 10 digits, a province from 01 to 24, a third digit below 6, and a check digit (module 10).
bool isValidCedula(String digits) {
  if (!_cedula.hasMatch(digits)) return false;
  final province = int.parse(digits.substring(0, 2));
  if (province < 1 || province > 24) return false;
  if (int.parse(digits[2]) >= 6) return false;
  var sum = 0;
  for (var i = 0; i < 9; i++) {
    var value = int.parse(digits[i]) * (i.isEven ? 2 : 1);
    if (value > 9) value -= 9;
    sum += value;
  }
  final check = (10 - sum % 10) % 10;
  return check == int.parse(digits[9]);
}

/// 0 (empty) to 4 (strong). Advisory only: the one hard rule is [minPasswordLength].
int passwordStrength(String password) {
  if (password.isEmpty) return 0;
  var score = 0;
  if (password.length >= minPasswordLength) score++;
  if (RegExp('[a-z]').hasMatch(password) && RegExp('[A-Z]').hasMatch(password)) score++;
  if (RegExp('[0-9]').hasMatch(password)) score++;
  if (RegExp(r'[^A-Za-z0-9]').hasMatch(password) || password.length >= 16) score++;
  return score;
}
