abstract final class FormValidators {
  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.length < 2 || name.length > 50) {
      return 'O nome deve ter entre 2 e 50 caracteres.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(email)) {
      return 'Informe um email válido.';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final password = value ?? '';
    if (password.length < 8) {
      return 'A senha deve ter pelo menos 8 caracteres.';
    }
    if (!RegExp(r'\d').hasMatch(password)) {
      return 'A senha deve conter pelo menos um número.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'A senha deve conter pelo menos uma letra maiúscula.';
    }
    return null;
  }

  /// Senha do arquivo do rebanho: só o tamanho é exigido (FR-004 da spec 009).
  static String? validateFilePassword(String? value) =>
      (value ?? '').length < 8
      ? 'A senha deve ter pelo menos 8 caracteres.'
      : null;

  /// Regras de senha, mostradas como ajuda antes de qualquer erro.
  static const passwordHelp =
      'Mínimo de 8 caracteres, com 1 número e 1 letra maiúscula.';

  static const recoveryWordHelp =
      'De 4 a 50 caracteres. Serve para redefinir a senha; guarde-a.';

  static String? validateRecoveryWord(String? value) {
    final word = value ?? '';
    if (word.trim().length < 4 || word.length > 50) {
      return 'A palavra de recuperação deve ter de 4 a 50 caracteres.';
    }
    return null;
  }

  static String? validatePasswordConfirmation(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Confirme sua senha.';
    }
    if (value != password) {
      return 'As senhas não coincidem.';
    }
    return null;
  }

  static String? validateAnimalName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty || name.length > 100) {
      return 'Informe o nome (até 100 caracteres).';
    }
    return null;
  }

  static String? validateEarTag(String? value) {
    final earTag = value?.trim() ?? '';
    if (earTag.length > 50) {
      return 'O código de orelha deve ter até 50 caracteres.';
    }
    return null;
  }

  static String? validateAnimalDescription(String? value) {
    final description = value?.trim() ?? '';
    if (description.length > 500) {
      return 'A descrição deve ter até 500 caracteres.';
    }
    return null;
  }
}
