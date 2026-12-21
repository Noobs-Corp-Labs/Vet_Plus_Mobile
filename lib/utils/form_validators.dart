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

  /// Os requisitos da senha. A regra e a lista mostrada na tela leem estes
  /// mesmos itens, então nunca divergem.
  static final List<PasswordRequirement> passwordRequirements = [
    PasswordRequirement(
      id: 'length',
      label: 'Pelo menos 8 caracteres',
      error: 'A senha deve ter pelo menos 8 caracteres.',
      isMet: (password) => password.length >= 8,
    ),
    PasswordRequirement(
      id: 'digit',
      label: 'Pelo menos 1 número',
      error: 'A senha deve conter pelo menos um número.',
      isMet: RegExp(r'\d').hasMatch,
    ),
    PasswordRequirement(
      id: 'upper',
      label: 'Pelo menos 1 letra maiúscula',
      error: 'A senha deve conter pelo menos uma letra maiúscula.',
      isMet: RegExp(r'[A-Z]').hasMatch,
    ),
  ];

  static String? validatePassword(String? value) {
    final password = value ?? '';
    for (final requirement in passwordRequirements) {
      if (!requirement.isMet(password)) return requirement.error;
    }
    return null;
  }

  /// Senha do arquivo do rebanho: só o tamanho é exigido (FR-004 da spec 009).
  static String? validateFilePassword(String? value) => (value ?? '').length < 8
      ? 'A senha deve ter pelo menos 8 caracteres.'
      : null;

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

/// Um requisito da senha: o texto da linha, o erro do validador e o teste.
class PasswordRequirement {
  const PasswordRequirement({
    required this.id,
    required this.label,
    required this.error,
    required this.isMet,
  });

  /// Sufixo da Key da linha: `password-requirement-<id>`.
  final String id;
  final String label;
  final String error;
  final bool Function(String password) isMet;
}
