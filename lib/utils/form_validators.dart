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

  static String? validatePasswordConfirmation(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Confirme sua senha.';
    }
    if (value != password) {
      return 'As senhas não coincidem.';
    }
    return null;
  }
}
