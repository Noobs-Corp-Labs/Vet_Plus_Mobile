import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/providers/event_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/animal_events_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';

class AnimalDetailScreen extends StatelessWidget {
  const AnimalDetailScreen({
    required this.animal,
    required this.dependencies,
    super.key,
  });

  final Animal animal;
  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(animal.name)),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const LocalDataNotice(compact: true),
        _DetailRow(label: 'Nome', value: animal.name),
        _DetailRow(label: 'Código de orelha', value: animal.earTag ?? '—'),
        _DetailRow(label: 'Descrição', value: animal.description),
        _DetailRow(label: 'Raça', value: animal.breed.name),
        _DetailRow(label: 'Nascimento', value: _formatDate(animal.birthDate)),
        _DetailRow(label: 'Status', value: animal.status),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => AppNavigation.push(
            context,
            AnimalEventsScreen(
              animal: animal,
              provider: EventProvider(dependencies.events),
            ),
          ),
          child: const Text('EVENTOS'),
        ),
      ],
    ),
  );

  static String _formatDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.year}';
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}
