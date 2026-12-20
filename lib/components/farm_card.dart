import 'package:material_ui/material_ui.dart';

import '../repositories/herd_repository.dart';
import '../theme/vet_plus_theme.dart';
import '../utils/count_text.dart';
import '../utils/date_text.dart';
import 'vet_secondary_button.dart';

/// Uma fazenda do aparelho, no perfil.
class FarmCard extends StatelessWidget {
  const FarmCard({
    required this.overview,
    required this.onExport,
    required this.onRemove,
    super.key,
  });

  final FarmOverview overview;

  /// `null` desabilita, por exemplo durante outra operação.
  final VoidCallback? onExport;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = VetPlusTokens.of(context);
    final farm = overview.farm;
    final lastExport = overview.lastExportAt;
    return Container(
      padding: EdgeInsets.all(tokens.spacingMd),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(tokens.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            farm.name,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (farm.description case final description?
              when description.isNotEmpty) ...[
            SizedBox(height: tokens.spacingXs),
            Text(description),
          ],
          SizedBox(height: tokens.spacingSm),
          Text(countText(overview.animalCount, 'animal', 'animais')),
          Text(switch (farm.createdBy) {
            null => 'Criada por: Não informado',
            final person => 'Criada por ${person.name}',
          }),
          Text(
            lastExport == null
                ? 'Nunca exportada'
                : 'Última exportação em ${dayText(lastExport)}',
          ),
          SizedBox(height: tokens.spacingMd),
          VetSecondaryButton(
            key: Key('farm-export-${farm.id}'),
            label: 'EXPORTAR',
            onPressed: onExport,
          ),
          TextButton(
            key: Key('farm-remove-${farm.id}'),
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              minimumSize: const Size(0, 48),
            ),
            onPressed: onRemove,
            child: const Text('REMOVER DO APARELHO'),
          ),
        ],
      ),
    );
  }
}
