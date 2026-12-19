import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/event_type_badge.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/providers/event_provider.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/animal_status_display.dart';
import 'package:vet_plus/utils/event_grouping.dart';

/// Lista de eventos do animal (mock 10).
///
/// Tela somente de leitura: o registro de eventos acontece na folha modal
/// ([EventRegisterSheet], ligada em T015). Aqui o FAB apenas dispara
/// [onRegisterRequested]; quando o callback é nulo o FAB fica desabilitado.
class AnimalEventsScreen extends StatefulWidget {
  const AnimalEventsScreen({
    required this.animal,
    required this.provider,
    this.initialDayFilter,
    this.onRegisterRequested,
    super.key,
  });

  final Animal animal;
  final EventProvider provider;

  /// Dia pré-selecionado quando a tela é aberta pelo calendário do detalhe;
  /// `null` abre sem filtro de dia.
  final DateTime? initialDayFilter;

  /// Disparado pelo FAB "Registrar evento". A folha de registro é ligada em
  /// T015; sem callback o FAB permanece desabilitado.
  final VoidCallback? onRegisterRequested;

  @override
  State<AnimalEventsScreen> createState() => _AnimalEventsScreenState();
}

class _AnimalEventsScreenState extends State<AnimalEventsScreen> {
  /// Tipos crus exibidos nos chips (valor persistido → rótulo/rótulo curto).
  static const _typeChips = <({String value, String label, String keySuffix})>[
    (value: 'Nutricional', label: 'Nutricional', keySuffix: 'nutricional'),
    (value: 'Reprodutivo', label: 'Reprodutivo', keySuffix: 'reprodutivo'),
    (value: 'Saúde', label: 'Saúde', keySuffix: 'saude'),
    (value: 'Performance', label: 'Performance', keySuffix: 'performance'),
    (value: 'Geral', label: 'Geral', keySuffix: 'geral'),
    (value: statusEventType, label: 'Status', keySuffix: 'status'),
  ];

  @override
  void initState() {
    super.initState();
    // A tela é a dona dos filtros: tipo volta para "Todos" (null) e o dia vem
    // do calendário do detalhe, quando houver. Atribuições diretas nos setters
    // só notificam quando o valor realmente muda.
    widget.provider.typeFilter = null;
    widget.provider.dayFilter = widget.initialDayFilter;
    unawaited(widget.provider.loadForAnimal(widget.animal.id));
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = _buildScaffold(context);
    // Os componentes lêem `VetPlusTokens` via `Theme.of(context).extension` com
    // null-check. Em teste a tela é montada sob um MaterialApp sem o tema do
    // app, então injetamos os tokens só quando ausentes (tema real intocado).
    if (Theme.of(context).extension<VetPlusTokens>() != null) {
      return scaffold;
    }
    return Theme(data: VetPlusTheme.light, child: scaffold);
  }

  Widget _buildScaffold(BuildContext context) => Scaffold(
    appBar: AppBar(title: _buildTitle(context)),
    floatingActionButton: FloatingActionButton.extended(
      key: const Key('fab-new-event'),
      onPressed: widget.onRegisterRequested,
      icon: const Icon(Icons.add),
      label: const Text('Registrar evento'),
    ),
    body: AnimatedBuilder(
      animation: widget.provider,
      builder: (context, _) => ListView(
        // Embaixo, espaço para o último evento subir acima do botão.
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.paddingOf(context).bottom + 88,
        ),
        children: [
          _buildTypeChips(context),
          if (widget.provider.dayFilter != null) ...[
            const SizedBox(height: 8),
            _buildDayFilterIndicator(context),
          ],
          const SizedBox(height: 8),
          ..._buildBody(context),
        ],
      ),
    ),
  );

  Widget _buildTitle(BuildContext context) {
    final style = Theme.of(context).textTheme;
    final earTag = widget.animal.earTag;
    final hasEarTag = earTag != null && earTag.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Eventos'),
        Text(
          hasEarTag
              ? '${widget.animal.name} · $earTag'
              : widget.animal.name,
          style: style.bodySmall,
        ),
      ],
    );
  }

  Widget _buildTypeChips(BuildContext context) {
    final provider = widget.provider;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _TypeChip(
          label: 'Todos',
          chipKey: const Key('chip-type-todos'),
          selected: provider.typeFilter == null,
          onSelected: () => provider.typeFilter = null,
        ),
        for (final chip in _typeChips)
          _TypeChip(
            label: chip.label,
            chipKey: Key('chip-type-${chip.keySuffix}'),
            selected: provider.typeFilter == chip.value,
            onSelected: () => provider.typeFilter = chip.value,
          ),
      ],
    );
  }

  Widget _buildDayFilterIndicator(BuildContext context) {
    final day = widget.provider.dayFilter!;
    final theme = Theme.of(context);
    return Container(
      key: const Key('events-day-filter'),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Dia ${_formatDate(day)}', style: theme.textTheme.bodyMedium),
          IconButton(
            key: const Key('events-day-filter-clear'),
            icon: const Icon(Icons.close, size: 18),
            tooltip: 'Limpar filtro do dia',
            visualDensity: VisualDensity.compact,
            onPressed: () => widget.provider.dayFilter = null,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildBody(BuildContext context) {
    final provider = widget.provider;
    if (provider.isLoading) {
      return const [
        AsyncStatePanel(
          state: AsyncStatePanelState.loading,
          message: 'Carregando eventos...',
        ),
      ];
    }
    if (provider.error != null) {
      return [
        AsyncStatePanel(
          state: AsyncStatePanelState.error,
          message: provider.error,
          onRetry: () => unawaited(provider.loadForAnimal(widget.animal.id)),
        ),
      ];
    }
    if (provider.events.isEmpty) {
      return const [
        AsyncStatePanel(
          state: AsyncStatePanelState.empty,
          emptyTitle: 'Nenhum evento por aqui ainda',
          message: 'Nenhum evento encontrado.',
        ),
      ];
    }

    final visible = provider.visibleEvents;
    final hasFilter = provider.typeFilter != null || provider.dayFilter != null;
    if (visible.isEmpty && hasFilter) {
      // Filtro ativo sem resultado NÃO oferece o cadastro (FR: "sem botão").
      return const [AsyncStatePanel(state: AsyncStatePanelState.empty)];
    }

    final groups = groupEventsByMonth(visible);
    return [
      for (final entry in groups.entries) ...[
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Text(
            entry.key,
            key: Key('month-header-${entry.key}'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        for (final event in entry.value) _EventCard(event: event),
      ],
    ];
  }

  static String _formatDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.year}';
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.chipKey,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final Key chipKey;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    key: chipKey,
    label: Text(label),
    selected: selected,
    onSelected: (_) => onSelected(),
  );
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final createdAt = event.createdAt;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selo do tipo: ícone à esquerda (FR-009). O rótulo repete
            // `event.type` abaixo — redundância deliberada.
            EventTypeBadge(typeId: event.type, showLabel: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (event.type == statusEventType)
                    Text(
                      '${displayAnimalStatus(event.statusFrom ?? '')} → '
                      '${displayAnimalStatus(event.statusTo ?? '')}',
                      key: const Key('event-status-change'),
                      style: theme.textTheme.titleMedium,
                    )
                  else
                    Text(
                      event.description,
                      style: theme.textTheme.titleMedium,
                    ),
                  const SizedBox(height: 2),
                  Text(
                    '${event.type} · '
                    '${_AnimalEventsScreenState._formatDate(event.eventDate)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (createdAt != null)
                    Text(
                      'registrado em '
                      '${_AnimalEventsScreenState._formatDate(createdAt)}',
                      key: const Key('event-registered-at'),
                      style: theme.textTheme.bodySmall,
                    ),
                  if (event.authorName case final author?)
                    Text(
                      'por $author',
                      key: const Key('event-author'),
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
