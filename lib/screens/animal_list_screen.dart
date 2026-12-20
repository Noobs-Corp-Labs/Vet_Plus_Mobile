import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/animal_summary_card.dart';
import 'package:vet_plus/components/update_offer.dart';
import 'package:vet_plus/components/update_progress_bar.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/routes/incoming_file_opener.dart';
import 'package:vet_plus/screens/animal_detail_screen.dart';
import 'package:vet_plus/screens/create_animal_screen.dart';
import 'package:vet_plus/screens/profile_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/farm_initials.dart';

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

/// Chip de filtro exibido na linha alternável da lista (mock 06).
class _StatusChipOption {
  const _StatusChipOption({
    required this.label,
    required this.keyName,
    this.value,
  });

  final String label;

  /// Nome da Key: `chip-status-<keyName>` (contracts/ui-keys.md).
  final String keyName;

  /// Valor cru do status usado no filtro; `null` representa "Todos".
  final String? value;

  Key get key => Key('chip-status-$keyName');
}

/// Opções de filtro, na ordem do mock 06. Os rótulos pt-BR vêm de
/// `displayAnimalStatus`; os valores crus são os gravados no banco e não
/// mudam (constitution IV).
const List<_StatusChipOption> _statusChips = [
  _StatusChipOption(label: 'Todos', keyName: 'todos'),
  _StatusChipOption(
    label: 'Disponível',
    keyName: 'disponivel',
    value: 'Disponivel',
  ),
  _StatusChipOption(
    label: 'Lactante',
    keyName: 'lactante',
    value: 'Lactante',
  ),
  _StatusChipOption(
    label: 'Grávida',
    keyName: 'gravida',
    value: 'Gravida',
  ),
  _StatusChipOption(
    label: 'Inseminada',
    keyName: 'inseminada',
    value: 'Inseminada',
  ),
  _StatusChipOption(
    label: 'Fim da vida',
    keyName: 'fim-da-vida',
    value: 'Fim da Vida',
  ),
];

class _AnimalListScreenState extends State<AnimalListScreen> {
 /// Altura do botão flutuante estendido (56) mais as margens.
 static const double _fabClearance = 88;

 /// Visibilidade da linha de chips (mock 06): visível por padrão e alternada
 /// pelo botão de filtros do cabeçalho (FR-001). Estado de sessão de tela —
 /// não persiste entre aberturas.
 bool _filtersVisible = true;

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

  void _openProfile() => AppNavigation.push(
    context,
    ProfileScreen(dependencies: widget.dependencies),
  );

  void _toggleFilters() => setState(() => _filtersVisible = !_filtersVisible);

  /// Envia o texto digitado para o provider. O `VetTextField` não expõe
  /// `onChanged`; o controller abaixo cumpre esse papel sem alterar o
  /// componente da fundação (004).
  late final TextEditingController _searchController = TextEditingController()
    ..addListener(_onSearchChanged);

  void _onSearchChanged() =>
      widget.provider.query = _searchController.text;

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokensOf(context);
    final farmName = widget.dependencies.auth.farmName ?? '';

    final scaffold = Scaffold(
      // Com o teclado aberto o botão cobriria os resultados da busca.
      // Sem animais na tela (vazio, erro), ele cobriria a ação do painel.
      floatingActionButton: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : ListenableBuilder(
              listenable: widget.provider,
              builder: (context, _) => widget.provider.animals.isEmpty
                  ? const SizedBox.shrink()
                  : FloatingActionButton.extended(
                      onPressed: _openCreateAnimal,
                      key: const Key('fab-new-animal'),
                      // Ao fechar o teclado, o Scaffold anima dois destes botões ao
                      // mesmo tempo; com a tag padrão, a troca de tela falha.
                      heroTag: null,
                      icon: const Icon(Icons.add),
                      label: const Text('Novo animal'),
                    ),
            ),
      // O cabeçalho fica no corpo, não em `appBar`, para ter a altura do
      // próprio conteúdo: uma altura fixa estoura com fonte grande.
      body: Column(
        children: [
          ListenableBuilder(
            listenable: widget.provider,
            builder: (context, _) => _ListHeader(
              tokens: tokens,
              initials: farmInitials(farmName),
              farmName: farmName,
              hasActiveFilter: widget.provider.statusFilter != null,
              onProfilePressed: _openProfile,
              onToggleFilters: _toggleFilters,
            ),
          ),
          if (widget.dependencies.update case final update?)
            UpdateProgressBar(controller: update),
          Expanded(
            child: AnimatedBuilder(
              animation: widget.provider,
              builder: (context, _) {
                // O provider é a fonte da verdade da busca: quando ele limpa
                // `query` (pós-cadastro, FR-009), o texto digitado acompanha.
                // Só atribui quando difere, para não reposicionar o cursor a
                // cada rebuild.
                if (_searchController.text != widget.provider.query) {
                  _searchController.text = widget.provider.query;
                }
                return _buildBody(context, tokens);
              },
            ),
          ),
        ],
      ),
    );
    return IncomingFileOpener(
      dependencies: widget.dependencies,
      child: UpdateOffer(dependencies: widget.dependencies, child: scaffold),
    );
  }

  Widget _buildBody(BuildContext context, VetPlusTokens tokens) {
    final provider = widget.provider;

    // Esqueleto somente quando não há lista física carregada: com dados em
    // memória, recarregar não deve apagar a lista da tela.
    if (provider.isLoadingAnimals && provider.animals.isEmpty) {
      return Column(
        children: [
          _buildSearch(tokens),
          if (_filtersVisible) _buildFilters(context, tokens),
          const Expanded(
            child: AsyncStatePanel(
              state: AsyncStatePanelState.skeleton,
              skeletonCount: 2,
            ),
          ),
        ],
      );
    }

    if (provider.animalError != null) {
      return Column(
        children: [
          _buildSearch(tokens),
          if (_filtersVisible) _buildFilters(context, tokens),
          Expanded(
            child: AsyncStatePanel(
              state: AsyncStatePanelState.error,
              message: provider.animalError,
              onRetry: () => unawaited(provider.loadAnimals()),
            ),
          ),
        ],
      );
    }

    final visible = provider.visibleAnimals;

    return Column(
      children: [
        _buildSearch(tokens),
        if (_filtersVisible) _buildFilters(context, tokens),
        _buildCount(context, tokens, visible.length),
        Expanded(child: _buildListContent(context, tokens, visible)),
      ],
    );
  }

  Widget _buildSearch(VetPlusTokens tokens) => Padding(
    padding: EdgeInsets.fromLTRB(
      tokens.spacingMd,
      tokens.spacingMd,
      tokens.spacingMd,
      0,
    ),
    child: VetTextField(
      key: const Key('animal-search'),
      label: 'Buscar',
     hintText: 'Buscar por nome ou brinco',
     controller: _searchController,
     suffixIcon: const Icon(Icons.search),
    ),
  );

  Widget _buildFilters(BuildContext context, VetPlusTokens tokens) {
    final selected = widget.provider.statusFilter;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(
        tokens.spacingMd,
        tokens.spacingSm,
        tokens.spacingMd,
        tokens.spacingXs,
      ),
      child: Row(
        children: [
          for (final chip in _statusChips)
            Padding(
              padding: EdgeInsets.only(right: tokens.spacingSm),
              child: ChoiceChip(
                key: chip.key,
                label: Text(chip.label),
                selected: selected == chip.value,
                // Alvo de toque ≥ 48dp (constitution VIII).
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => widget.provider.statusFilter = chip.value,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCount(BuildContext context, VetPlusTokens tokens, int visible) {
    // Com busca ou filtro escondendo animais, o total evita que a lista
    // parcial pareça o rebanho inteiro.
    final total = widget.provider.animals.length;
    final noun = total == 1 ? 'animal' : 'animais';
    final label = visible < total ? '$visible de $total $noun' : '$total $noun';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.spacingMd,
        tokens.spacingXs,
        tokens.spacingMd,
        tokens.spacingXs,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          key: const Key('animal-count'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          ),
        ),
    );
  }

  Widget _buildListContent(
    BuildContext context,
    VetPlusTokens tokens,
    List<Animal> visible,
  ) {
    if (visible.isEmpty) {
      // Lista física vazia: estado vazio do mock 07, com a ação de cadastro.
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

      // Há animais cadastrados, mas a busca/filtro não retornou nada: sem ação
      // de cadastro (FR-007).
      return const AsyncStatePanel(
        state: AsyncStatePanelState.empty,
        emptyTitle: 'Nenhum animal encontrado.',
        message: 'Ajuste a busca ou o filtro de status.',
      );
    }

    return ListView.separated(
      // Embaixo, espaço para o último card subir acima de "Novo animal".
      padding: EdgeInsets.fromLTRB(
        tokens.spacingMd,
        tokens.spacingMd,
        tokens.spacingMd,
        MediaQuery.paddingOf(context).bottom + _fabClearance,
      ),
      itemCount: visible.length,
      separatorBuilder: (_, __) => SizedBox(height: tokens.spacingSm),
      itemBuilder: (context, index) {
        final animal = visible[index];
        return InkWell(
          borderRadius: BorderRadius.circular(tokens.radiusCard),
          onTap: () => AppNavigation.push(
            context,
            AnimalDetailScreen(
              animal: animal,
              provider: widget.provider,
              dependencies: widget.dependencies,
            ),
          ),
          child: AnimalSummaryCard(animal: animal),
        );
      },
    );
  }
}

/// Cabeçalho verde da lista (mock 06): iniciais da fazenda (abre o perfil),
/// título e nome da fazenda e botão de filtros.
class _ListHeader extends StatelessWidget {
  const _ListHeader({
    required this.tokens,
    required this.initials,
    required this.farmName,
    required this.hasActiveFilter,
    required this.onProfilePressed,
    required this.onToggleFilters,
  });

  final VetPlusTokens tokens;
  final String initials;
  final String farmName;

  /// Marca o botão de filtros: a linha de chips pode estar escondida.
  final bool hasActiveFilter;
  final VoidCallback onProfilePressed;
  final VoidCallback onToggleFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onHeader = theme.colorScheme.onPrimary;

    return Container(
      color: theme.colorScheme.primary,
      padding: EdgeInsets.fromLTRB(
        tokens.spacingMd,
        tokens.spacingSm,
        tokens.spacingSm,
        tokens.spacingMd,
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            // O botão redondo das iniciais é o ponto de entrada do perfil:
            // mantém a Key `profile-open` (usada pelo teste de fluxo) — sem
            // IconButton duplicado nas actions.
            Tooltip(
              message: 'Perfil',
              child: InkWell(
                key: const Key('profile-open'),
                onTap: onProfilePressed,
                customBorder: const CircleBorder(),
                child: Padding(
                  padding: EdgeInsets.all(tokens.spacingXs),
                  child: Container(
                    key: const Key('farm-initials-button'),
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: onHeader.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      initials,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: onHeader,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: tokens.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Animais',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: onHeader,
                    ),
                  ),
                  if (farmName.isNotEmpty)
                    Text(
                      farmName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onHeader.withValues(alpha: 0.85),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              key: const Key('list-filters-toggle'),
              icon: Badge(
                isLabelVisible: hasActiveFilter,
                backgroundColor: tokens.brandDark,
                smallSize: 10,
                child: const Icon(Icons.filter_list),
              ),
              tooltip: hasActiveFilter ? 'Filtros (1 ativo)' : 'Filtros',
              color: onHeader,
              onPressed: onToggleFilters,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tokens do tema corrente, com fallback para o tema do app quando o host
/// monta a tela sem [VetPlusTokens] (mesmo padrão de `async_state_panel.dart`).
VetPlusTokens _tokensOf(BuildContext context) =>
    Theme.of(context).extension<VetPlusTokens>() ??
    VetPlusTheme.light.extension<VetPlusTokens>()!;
