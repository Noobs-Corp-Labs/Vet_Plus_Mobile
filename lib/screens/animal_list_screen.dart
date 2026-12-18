import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/animal_detail_screen.dart';
import 'package:vet_plus/screens/create_animal_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';

class AnimalListScreen extends StatefulWidget {
  const AnimalListScreen({
    required this.provider,
    required this.dependencies,
    super.key,
  });

  final AnimalProvider provider;
  final AppDependencies dependencies;

  @override
  State<AnimalListScreen> createState() => _AnimalListScreenState();
}

class _AnimalListScreenState extends State<AnimalListScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.provider.loadAnimals());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Animais'),
          Text('Acesso demonstrativo', style: TextStyle(fontSize: 12)),
          LocalDataNotice(compact: true),
        ],
      ),
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: widget.dependencies.animalStatuses == null
          ? null
          : () => AppNavigation.push(
              context,
              CreateAnimalScreen(
                provider: widget.provider,
                statusProvider: AnimalStatusProvider(
                  widget.dependencies.animalStatuses!,
                ),
              ),
            ),
      tooltip: 'Cadastrar animal',
      child: const Icon(Icons.add),
    ),
    body: AnimatedBuilder(
      animation: widget.provider,
      builder: (context, _) {
        if (widget.provider.isLoadingAnimals &&
            widget.provider.animals.isEmpty) {
          return const AsyncStatePanel(
            state: AsyncStatePanelState.loading,
            message: 'Carregando animais...',
          );
        }
        if (widget.provider.animalError != null) {
          return AsyncStatePanel(
            state: AsyncStatePanelState.error,
            message: widget.provider.animalError,
            onRetry: () => unawaited(widget.provider.loadAnimals()),
          );
        }
        if (widget.provider.animals.isEmpty) {
          return const AsyncStatePanel(
            state: AsyncStatePanelState.empty,
            message: 'Nenhum animal encontrado.',
          );
        }

        final animals = widget.provider.animals;
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: animals.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final animal = animals[index];
            return Card(
              child: ListTile(
                title: Text(animal.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(animal.description),
                    Text('Status: ${animal.status}'),
                    if (animal.earTag != null) Text('Brinco: ${animal.earTag}'),
                  ],
                ),
                onTap: () => AppNavigation.push(
                  context,
                  AnimalDetailScreen(
                    animal: animal,
                    dependencies: widget.dependencies,
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
