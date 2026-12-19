import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/utils/form_validators.dart';

void main() {
  test('palavra de recuperação aceita de 4 a 50 caracteres', () {
    expect(FormValidators.validateRecoveryWord('abc'), isNotNull);
    expect(FormValidators.validateRecoveryWord('    '), isNotNull);
    expect(FormValidators.validateRecoveryWord('vaca'), isNull);
    expect(FormValidators.validateRecoveryWord('a' * 50), isNull);
    expect(FormValidators.validateRecoveryWord('a' * 51), isNotNull);
  });

  group('FormValidators.validateName', () {
    test('trims whitespace and accepts names from 2 through 50 characters', () {
      expect(FormValidators.validateName('  Ana Silva  '), isNull);
      expect(FormValidators.validateName(List.filled(50, 'A').join()), isNull);
      expect(FormValidators.validateName(' A '), isNotNull);
      expect(
        FormValidators.validateName(List.filled(51, 'A').join()),
        isNotNull,
      );
      expect(FormValidators.validateName('   '), isNotNull);
    });
  });

  group('FormValidators.validateEmail', () {
    test('accepts a valid email and rejects malformed values', () {
      expect(FormValidators.validateEmail('ana@example.com'), isNull);
      expect(FormValidators.validateEmail('ana.example.com'), isNotNull);
      expect(FormValidators.validateEmail(''), isNotNull);
    });
  });

  group('FormValidators.validatePassword', () {
    test('requires eight characters, a digit, and an uppercase letter', () {
      expect(FormValidators.validatePassword('GoodPass1'), isNull);
      expect(FormValidators.validatePassword('Short1'), isNotNull);
      expect(FormValidators.validatePassword('lowercase1'), isNotNull);
      expect(FormValidators.validatePassword('Uppercase'), isNotNull);
    });

    test('does not require a symbol', () {
      expect(FormValidators.validatePassword('GoodPass1'), isNull);
    });
  });

  group('FormValidators.validatePasswordConfirmation', () {
    test('requires a non-empty matching confirmation', () {
      expect(
        FormValidators.validatePasswordConfirmation('GoodPass1', 'GoodPass1'),
        isNull,
      );
      expect(
        FormValidators.validatePasswordConfirmation('OtherPass1', 'GoodPass1'),
        isNotNull,
      );
      expect(
        FormValidators.validatePasswordConfirmation('', 'GoodPass1'),
        isNotNull,
      );
    });
  });
}
