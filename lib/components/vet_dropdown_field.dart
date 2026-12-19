import 'package:material_ui/material_ui.dart';

import '../theme/vet_plus_theme.dart';

/// Campo de seleção padrão: mesma decoração do [VetTextField], com sufixo
/// `Icons.keyboard_arrow_down` (FR-007).
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §5.
/// Key padrão: `vet-dropdown-field` (sobrescrevível via `key`).
///
/// Observação sobre `value`: no SDK instalado (Flutter 3.50.x) o parâmetro
/// `DropdownButtonFormField.value` está deprecado em favor de `initialValue`.
/// Este wrapper mantém a API pública `value` (contrato §5) e o repassa como
/// `initialValue`. Como `FormField` só aplica `initialValue` na montagem,
/// mudanças posteriores de `value` exigem recriar o widget (troque a `key`)
/// ou remontar o formulário.
// A Key pública é `fieldKey`, aplicada ao DropdownButtonFormField interno (único
// alvo tocável). Expor também `key` no widget externo duplicaria a Key e
// quebraria `find.byKey` — por isso o construtor não recebe `key`.
class VetDropdownField<T> extends StatelessWidget {
  // ignore: use_key_in_widget_constructors
  const VetDropdownField({
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
    this.validator,
    this.hintText,
    this.fieldKey = const Key('vet-dropdown-field'),
  });

  final String label;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final T? value;
  final String? Function(T?)? validator;
  final String? hintText;

  /// Key do `DropdownButtonFormField` interno — alvo tocável único. O widget
  /// externo não recebe `key`, senão `find.byKey(...)` encontra dois elementos.
  final Key fieldKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<VetPlusTokens>()!;
    final radius = BorderRadius.circular(tokens.radiusField);

    // Sem `alignedDropdown`, o menu abre mais largo que o campo e encosta na
    // borda da tela.
    return ButtonTheme(
      alignedDropdown: true,
      child: DropdownButtonFormField<T>(
        key: fieldKey,
        items: items,
        initialValue: value,
        onChanged: onChanged,
        validator: validator,
        isExpanded: true,
        icon: Icon(Icons.keyboard_arrow_down, color: tokens.secondaryAction),
        style: theme.textTheme.bodyLarge?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: tokens.labelText),
          floatingLabelStyle: TextStyle(color: tokens.secondaryAction),
          hintText: hintText,
          hintStyle: TextStyle(color: tokens.hintColor),
          errorStyle: TextStyle(color: theme.colorScheme.error),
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
      ),
    );
  }
}
