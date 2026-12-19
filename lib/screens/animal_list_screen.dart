import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/animal_summary_card.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/animal_detail_screen.dart';
import 'package:vet_plus/screens/create_animal_screen.dart';
import 'package:vet_plus/screens/local_profile_screen.dart';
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

  /// Navegação única para a criação de animal, compartilhada pelo FAB e pela
  /// ação do estado vazio (mock 07). Desabilitada enquanto os status não
  /// estiverem disponíveis — `null` desabilita ambos os botões. Não altera
  /// dados nem rotas (FR-013).
  VoidCallback? get _openCreateAnimal {
    final statuses = widget.dependencies.animalStatuses;
    if (statuses == null) {
      return null;
    }
    return () => AppNavigation.push(
      context,
      CreateAnimalScreen(
        provider: widget.provider,
        statusProvider: AnimalStatusProvider(statuses),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Animais'),
          LocalDataNotice(compact: true),
        ],
      ),
      actions: [
        IconButton(
          key: const Key('profile-open'),
          icon: const Icon(Icons.account_circle_outlined),
          tooltip: 'Perfil',
          onPressed: () => AppNavigation.push(
            context,
            LocalProfileScreen(dependencies: widget.dependencies),
          ),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _openCreateAnimal,
      key: const Key('fab-new-animal'),
      icon: const Icon(Icons.add),
      label: const Text('Novo animal'),
    ),
    body: AnimatedBuilder(
      animation: widget.provider,
      builder: (context, _) {
        if (widget.provider.isLoadingAnimals &&
            widget.provider.animals.isEmpty) {
          return const AsyncStatePanel(
            state: AsyncStatePanelState.skeleton,
            skeletonCount: 2,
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
          return AsyncStatePanel(
            state: AsyncStatePanelState.empty,
            emptyTitle: 'Nenhum animal por aqui ainda',
            message:
                'Cadastre o primeiro animal para acompanhar eventos e '
                'históricos.',
            emptyActionLabel: 'Cadastrar animal',
            onEmptyAction: _openCreateAnimal,
          );
        }

        final animals = widget.provider.animals;
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: animals.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final animal = animals[index];
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => AppNavigation.push(
                context,
                AnimalDetailScreen(
                  animal: animal,
                  dependencies: widget.dependencies,
                ),
              ),
              child: AnimalSummaryCard(animal: animal),
            );
          },
        );
      },
    ),
  );
}
