import 'package:material_ui/material_ui.dart';

import 'vet_text_field.dart';

/// Campo de senha padrão: [VetTextField] com botão de mostrar/ocultar.
///
/// Contrato: `specs/005-local-user-auth/contracts/ui-keys.md` (key entregue
/// pela tela, ex.: `login-password`) e `tasks.md` T006.
///
/// Observação sobre a Key: a Key pública é aplicada ao [VetTextField], que é o
/// alvo único de `find.byKey`/`enterText`. O widget externo NÃO recebe `key`,
/// senão a mesma Key apareceria em dois elementos e `find.byKey(...)`
/// falharia com "Found multiple matches" — mesmo raciocínio documentado em
/// `vet_dropdown_field.dart`.
class VetPasswordField extends StatefulWidget {
  // O fluxo expõe a Key em `fieldKey` para manter um único elemento por Key;
  // ver o comentário da classe. Por isso `key` não é um parâmetro aqui.
  // ignore: use_key_in_widget_constructors
  const VetPasswordField({
    required this.label,
    this.controller,
    this.hintText,
    this.helperText,
    this.errorText,
    this.validator,
    this.enabled = true,
    this.fieldKey,
  });

  final String label;
  final TextEditingController? controller;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final String? Function(String?)? validator;
  final bool enabled;

  /// Key do [VetTextField] interno — alvo tocável único.
  ///
  /// Padrão: `vet-password-field`.
  final Key? fieldKey;

  @override
  State<VetPasswordField> createState() => _VetPasswordFieldState();
}

class _VetPasswordFieldState extends State<VetPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return VetTextField(
      key: widget.fieldKey ?? const Key('vet-password-field'),
      label: widget.label,
      controller: widget.controller,
      hintText: widget.hintText,
      helperText: widget.helperText,
      errorText: widget.errorText,
      obscureText: _obscured,
      keyboardType: TextInputType.visiblePassword,
      validator: widget.validator,
      enabled: widget.enabled,
      suffixIcon: IconButton(
        icon: Icon(
          _obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
        tooltip: _obscured ? 'Mostrar senha' : 'Ocultar senha',
        onPressed: () => setState(() => _obscured = !_obscured),
      ),
    );
  }
}
