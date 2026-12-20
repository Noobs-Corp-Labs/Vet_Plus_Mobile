import 'package:material_ui/material_ui.dart';

import '../repositories/herd_repository.dart';
import '../utils/count_text.dart';
import '../utils/date_text.dart';
import 'vet_text_field.dart';

/// As duas confirmações para remover uma fazenda (FR-018 da spec 012).
///
/// `true` só quando a pessoa aceita a primeira e escreve "Deletar" na segunda.
Future<bool> confirmFarmRemoval(
  BuildContext context,
  FarmOverview overview,
) async {
  final continues = await showDialog<bool>(
    context: context,
    builder: (_) => _SureDialog(overview),
  );
  if (continues != true || !context.mounted) {
    return false;
  }
  return await showDialog<bool>(
        context: context,
        builder: (_) => _DeleteDialog(overview.farm.name),
      ) ??
      false;
}

class _SureDialog extends StatelessWidget {
  const _SureDialog(this.overview);

  final FarmOverview overview;

  @override
  Widget build(BuildContext context) {
    final animals = countText(overview.animalCount, 'animal', 'animais');
    final lastExport = overview.lastExportAt;
    return AlertDialog(
      scrollable: true,
      title: Text('Remover ${overview.farm.name}?'),
      content: Text(
        'Tem certeza? Ela tem $animals neste aparelho. '
        '${lastExport == null ? 'Ela nunca foi exportada.' : 'Última exportação: ${dayText(lastExport)}.'}',
      ),
      actions: [
        TextButton(
          key: const Key('farm-remove-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('CANCELAR'),
        ),
        TextButton(
          key: const Key('farm-remove-continue'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('CONTINUAR'),
        ),
      ],
    );
  }
}

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog(this.farmName);

  final String farmName;

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  final _word = TextEditingController();

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Todos os dados serão apagados'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Os animais e eventos de ${widget.farmName} serão apagados deste '
          'aparelho. Isso não pode ser desfeito. As cópias de outras pessoas '
          'não mudam.',
        ),
        const SizedBox(height: 12),
        const Text('Para continuar, escreva Deletar.'),
        const SizedBox(height: 12),
        VetTextField(
          key: const Key('farm-delete-word'),
          label: 'Escreva Deletar',
          controller: _word,
        ),
      ],
    ),
    actions: [
      TextButton(
        key: const Key('farm-delete-cancel'),
        onPressed: () => Navigator.of(context).pop(false),
        child: const Text('CANCELAR'),
      ),
      ValueListenableBuilder(
        valueListenable: _word,
        builder: (context, value, _) => TextButton(
          key: const Key('farm-delete-confirm'),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: value.text.trim().toLowerCase() == 'deletar'
              ? () => Navigator.of(context).pop(true)
              : null,
          child: const Text('APAGAR TUDO'),
        ),
      ),
    ],
  );
}
