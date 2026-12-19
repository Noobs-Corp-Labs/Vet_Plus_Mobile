import 'package:material_ui/material_ui.dart';

import '../theme/vet_plus_theme.dart';

/// Campo de texto padrão: rótulo acima, hint `#6B6B6B`, ajuda/erro abaixo.
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §3.
/// A tela fornece a Key (`vet-text-field-<id>`).
class VetTextField extends StatelessWidget {
  const VetTextField({
    required this.label,
    this.controller,
    this.hintText,
    this.helperText,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.validator,
    this.enabled = true,
    this.suffixIcon,
    super.key,
  });

  final TextEditingController? controller;
  final String label;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final String? Function(String?)? validator;
  final bool enabled;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<VetPlusTokens>()!;
    final radius = BorderRadius.circular(tokens.radiusField);

    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      maxLines: obscureText ? 1 : maxLines,
      maxLength: maxLength,
      validator: validator,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: tokens.labelText),
        floatingLabelStyle: TextStyle(color: tokens.secondaryAction),
        hintText: hintText,
        hintStyle: TextStyle(color: tokens.hintColor),
        helperText: helperText,
        helperMaxLines: 2,
        helperStyle: TextStyle(color: tokens.hintColor),
        errorText: errorText,
        errorMaxLines: 2,
        errorStyle: TextStyle(color: theme.colorScheme.error),
        suffixIcon: suffixIcon,
        // Limite de caracteres do Material exibe contador por padrão; some com
        // ele para preservar o layout (contadores customizados ficam na tela).
        counterText: '',
        contentPadding: EdgeInsets.symmetric(
          horizontal: tokens.spacingMd,
          vertical: tokens.spacingMd,
        ),
        constraints: const BoxConstraints(minHeight: 48),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.fieldBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.fieldBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.secondaryAction),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: theme.colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: theme.colorScheme.error),
        ),
      ),
    );
  }
}
