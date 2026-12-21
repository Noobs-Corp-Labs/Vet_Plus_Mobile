import 'package:material_ui/material_ui.dart';

import '../theme/vet_plus_theme.dart';
import '../utils/form_validators.dart';

/// Os requisitos da senha, um por linha, que mudam de estado enquanto a pessoa
/// digita em [controller].
///
/// Contrato: `specs/013-breeds-update/contracts/ui.md`, ponto 4.
class PasswordRequirements extends StatelessWidget {
  const PasswordRequirements({required this.controller, super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final tokens = VetPlusTokens.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => Column(
        key: const Key('password-requirements'),
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: tokens.spacingSm,
        children: [
          for (final requirement in FormValidators.passwordRequirements)
            _Line(
              key: Key('password-requirement-${requirement.id}'),
              label: requirement.label,
              met: requirement.isMet(value.text),
            ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.met, super.key});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final tokens = VetPlusTokens.of(context);
    // O estado não depende só da cor: o ícone muda de forma.
    final color = met ? tokens.brandGreen : tokens.labelText;
    return Semantics(
      container: true,
      label: label,
      value: met ? 'atendido' : 'não atendido',
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(
            met ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 20,
            color: color,
          ),
          SizedBox(width: tokens.spacingSm),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 14, color: color)),
          ),
        ],
      ),
    );
  }
}
