import 'package:medicalbooking_portal/features/auth/domain/policies/registration_policy.dart';

String registrationMessage(RegistrationProblem problem) => switch (problem) {
  RegistrationProblem.firstName => 'Escribe tus nombres.',
  RegistrationProblem.firstNameLetters => 'Usa solo letras, sin espacios al inicio ni al final.',
  RegistrationProblem.lastName => 'Escribe tus apellidos.',
  RegistrationProblem.lastNameLetters => 'Usa solo letras, sin espacios al inicio ni al final.',
  RegistrationProblem.email => 'Escribe un correo válido, como nombre@dominio.com.',
  RegistrationProblem.document => 'Revisa el número: la cédula debe ser válida (10 dígitos) o el pasaporte tener de 6 a 20 caracteres.',
  RegistrationProblem.phone => 'El teléfono debe tener 10 dígitos.',
  RegistrationProblem.sex => 'Elige una opción.',
  RegistrationProblem.birthDate => 'Elige una fecha de nacimiento válida.',
  RegistrationProblem.passwordLength => 'Mínimo $minPasswordLength caracteres.',
  RegistrationProblem.passwordSpaces => 'La contraseña no puede empezar ni terminar con espacios.',
  RegistrationProblem.passwordEmoji => 'La contraseña no admite emojis.',
};
