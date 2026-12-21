import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/animal_filter_sheet.dart';
import 'package:vet_plus/components/animal_summary_card.dart';
import 'package:vet_plus/components/update_offer.dart';
import 'package:vet_plus/components/update_progress_bar.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/animal_filters.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/routes/incoming_file_opener.dart';
import 'package:vet_plus/screens/animal_detail_screen.dart';
import 'package:vet_plus/screens/create_animal_screen.dart';
import 'package:vet_plus/screens/profile_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/animal_status_display.dart';
import 'package:vet_plus/utils/count_text.dart';
import 'package:vet_plus/utils/farm_initials.dart';
import 'package:vet_plus/utils/person_label.dart';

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
  /// Altura do botão flutuante estendido (56) mais as margens.
  static const double _fabClearance = 88;

  /// Fazendas com o grupo recolhido. Vale enquanto a lista está aberta.
  final _collapsed = <String>{};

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

  void _openFilters() {
    // Sem isto, o teclado da busca volta ao fechar o painel.
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(showAnimalFilterSheet(context, widget.provider));
  }

  /// Envia o texto digitado para o provider. O `VetTextField` não expõe
  /// `onChanged`; o controller abaixo cumpre esse papel sem alterar o
  /// componente da fundação (004).
  late final TextEditingController _searchController = TextEditingController()
    ..addListener(_onSearchChanged);

  void _onSearchChanged() => widget.provider.query = _searchController.text;

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = VetPlusTokens.of(context);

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
              farms: widget.provider.farms,
              shownFarms: widget.provider.shownFarms,
              activeFilters: widget.provider.filters.count,
              onProfilePressed: _openProfile,
              onOpenFilters: _openFilters,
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

    final groups = provider.groups;
    final visible = groups.fold(
      0,
      (total, group) => total + group.animals.length,
    );

    return Column(
      children: [
        _buildSearch(tokens),
        if (provider.filters.count > 0)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _buildActiveFilters(tokens),
          ),
        _buildCount(context, tokens, visible),
        Expanded(child: _buildListContent(context, tokens, groups)),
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

  /// Filtros ativos; tocar em um o retira.
  Widget _buildActiveFilters(VetPlusTokens tokens) {
    final provider = widget.provider;
    final filters = provider.filters;
    Widget tag(String key, String label, AnimalFilters without) => Padding(
      padding: EdgeInsets.only(right: tokens.spacingSm),
      child: InputChip(
        key: Key('active-filter-$key'),
        label: Text(label),
        tooltip: 'Retirar o filtro $label',
        materialTapTargetSize: MaterialTapTargetSize.padded,
        onPressed: () => provider.filters = without,
        onDeleted: () => provider.filters = without,
        deleteButtonTooltipMessage: 'Retirar o filtro $label',
      ),
    );
    return SingleChildScrollView(
      key: const Key('active-filters'),
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(
        tokens.spacingMd,
        tokens.spacingSm,
        tokens.spacingSm,
        0,
      ),
      child: Row(
        children: [
          for (final farm in provider.farms)
            if (filters.farmIds.contains(farm.id))
              tag(
                'farm-${farm.id}',
                provider.farmLabels[farm.id]!,
                filters.toggleFarm(farm.id),
              ),
          for (final MapEntry(key: status, value: label)
              in animalStatusLabels.entries)
            if (filters.statuses.contains(status))
              tag(
                'status-${animalStatusSlug(status)}',
                label,
                filters.toggleStatus(status),
              ),
          for (final person in provider.people)
            if (filters.personIds.contains(person.id))
              tag(
                'person-${person.id}',
                personLabel(person, provider.owner),
                filters.togglePerson(person.id),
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
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              key: const Key('animal-count'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (widget.provider.filters.count > 0)
            TextButton(
              key: const Key('active-filters-clear'),
              onPressed: () => widget.provider.filters = const AnimalFilters(),
              child: const Text('Limpar filtros'),
            ),
        ],
      ),
    );
  }

  Widget _buildListContent(
    BuildContext context,
    VetPlusTokens tokens,
    List<AnimalGroup> groups,
  ) {
    if (groups.every((group) => group.animals.isEmpty)) {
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
      if (groups.isEmpty) {
        return const AsyncStatePanel(
          state: AsyncStatePanelState.empty,
          emptyTitle: 'Nenhum animal encontrado.',
          message: 'Ajuste a busca ou os filtros.',
        );
      }
    }

    // Títulos e animais em uma só sequência, para construir apenas o que
    // aparece (research D10 da spec 012).
    final items = <Object>[
      for (final group in groups) ...[
        if (widget.provider.farms.length > 1) group,
        if (!_collapsed.contains(group.farm.id)) ...group.animals,
      ],
    ];

    return ListView.builder(
      // Embaixo, espaço para o último card subir acima de "Novo animal".
      padding: EdgeInsets.fromLTRB(
        tokens.spacingMd,
        tokens.spacingMd,
        tokens.spacingMd,
        MediaQuery.paddingOf(context).bottom + _fabClearance,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Padding(
          padding: EdgeInsets.only(bottom: tokens.spacingSm),
          child: item is AnimalGroup
              ? _buildGroupHeader(item)
              : _buildCard(tokens, item as Animal),
        );
      },
    );
  }

  Widget _buildCard(VetPlusTokens tokens, Animal animal) => InkWell(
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

  Widget _buildGroupHeader(AnimalGroup group) {
    final id = group.farm.id;
    return _GroupHeader(
      key: Key('farm-group-$id'),
      name: widget.provider.farmLabels[id]!,
      count: group.animals.length,
      expanded: !_collapsed.contains(id),
      onToggle: () => setState(() {
        if (!_collapsed.remove(id)) _collapsed.add(id);
      }),
    );
  }
}

/// Título de uma fazenda na lista; tocar recolhe ou expande os animais dela.
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.name,
    required this.count,
    required this.expanded,
    required this.onToggle,
    super.key,
  });

  final String name;
  final int count;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = VetPlusTokens.of(context);
    return MergeSemantics(
      child: Semantics(
        header: true,
        expanded: expanded,
        child: InkWell(
          borderRadius: BorderRadius.circular(tokens.radiusCard),
          onTap: onToggle,
          child: Padding(
            padding: EdgeInsets.all(tokens.spacingSm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        count == 0
                            ? 'Nenhum animal nesta fazenda'
                            : countText(count, 'animal', 'animais'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(expanded ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cabeçalho verde da lista (mock 06): iniciais da fazenda (abre o perfil),
/// título, fazendas mostradas e botão de filtros.
class _ListHeader extends StatelessWidget {
  const _ListHeader({
    required this.tokens,
    required this.farms,
    required this.shownFarms,
    required this.activeFilters,
    required this.onProfilePressed,
    required this.onOpenFilters,
  });

  final VetPlusTokens tokens;
  final List<Farm> farms;
  final List<Farm> shownFarms;
  final int activeFilters;
  final VoidCallback onProfilePressed;
  final VoidCallback onOpenFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onHeader = tokens.onHeader;
    final single = shownFarms.singleOrNull;
    final farmName = single != null
        ? single.name
        : shownFarms.length == farms.length
        ? 'Todas as fazendas'
        : '${shownFarms.length} fazendas';

    return Container(
      color: tokens.header,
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
                    child: single == null
                        ? Icon(Icons.person_outline, color: onHeader)
                        : Text(
                            farmInitials(single.name),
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
                  if (farms.isNotEmpty)
                    Text(
                      farmName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.onHeaderMuted,
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              key: const Key('list-filters-toggle'),
              icon: Badge(
                isLabelVisible: activeFilters > 0,
                backgroundColor: tokens.headerMark,
                smallSize: 10,
                child: const Icon(Icons.filter_list),
              ),
              tooltip: activeFilters == 0
                  ? 'Filtros'
                  : 'Filtros (${countText(activeFilters, 'ativo', 'ativos')})',
              color: onHeader,
              onPressed: onOpenFilters,
            ),
          ],
        ),
      ),
    );
  }
}
