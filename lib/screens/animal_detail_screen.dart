import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/status_chip.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/providers/event_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/animal_events_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/animal_age.dart';

class AnimalDetailScreen extends StatelessWidget {
  const AnimalDetailScreen({
    required this.animal,
    required this.dependencies,
    super.key,
  });

  final Animal animal;
  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final scaffold = _buildScaffold(context);
    // Os componentes do tema (StatusChip, VetSecondaryButton) lêem
    // `VetPlusTokens` via `Theme.of(context).extension`. Em teste a tela é
    // montada sob um MaterialApp sem o tema do app, então injetamos os tokens
    // só quando ausentes (tema real do host intocado) — padrão de T017.
    if (Theme.of(context).extension<VetPlusTokens>() != null) {
      return scaffold;
    }
    return Theme(data: VetPlusTheme.light, child: scaffold);
  }

  Widget _buildScaffold(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        animal.name,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const LocalDataNotice(compact: true),
        // FR-008/§ V: selo de status no topo, junto do nome. O valor gravado
        // não muda (FR-013).
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: StatusChip(statusId: animal.status),
        ),
        const SizedBox(height: 20),
        // Brinco: código COMPLETO; a linha inteira some quando ausente
        // (FR-005 — nada de "—").
        if (_hasText(animal.earTag))
          _DetailRow(label: 'Código de orelha', value: animal.earTag!),
        _DetailRow(label: 'Raça', value: animal.breed.name),
        _DetailRow(label: 'Nascimento', value: _formatDate(animal.birthDate)),
        _DetailRow(
          label: 'Idade',
          value: animalAge(animal.birthDate, DateTime.now()),
        ),
        if (_hasText(animal.description))
          _DetailRow(label: 'Descrição', value: animal.description),
        const SizedBox(height: 12),
        VetSecondaryButton(
          label: 'VER EVENTOS',
          key: const Key('detail-ver-eventos'),
          onPressed: () => AppNavigation.push(
            context,
            AnimalEventsScreen(
              animal: animal,
              provider: EventProvider(dependencies.events),
            ),
          ),
        ),
      ],
    ),
  );

  static bool _hasText(String? value) => value != null && value.trim().isNotEmpty;

  static String _formatDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.year}';
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, this.value, this.valueWidget})
    : assert(
        value != null || valueWidget != null,
        'Informe `value` ou `valueWidget`.',
      );

  final String label;
  final String? value;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        valueWidget ??
            Text(value!, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}
