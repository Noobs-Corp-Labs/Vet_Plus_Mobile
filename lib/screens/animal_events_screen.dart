import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/event_type_badge.dart';
import 'package:vet_plus/components/event_type_chip.dart';
import 'package:vet_plus/components/vet_dropdown_field.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/providers/event_provider.dart';
import 'package:vet_plus/utils/animal_status_display.dart';
import 'package:vet_plus/utils/event_grouping.dart';
import 'package:vet_plus/utils/event_types.dart';
import 'package:vet_plus/utils/person_label.dart';

/// Lista de eventos do animal (mock 10).
///
/// Tela somente de leitura: o registro de eventos acontece na folha modal
/// ([EventRegisterSheet], ligada em T015). Aqui o FAB apenas dispara
/// [onRegisterRequested]; quando o callback é nulo o FAB fica desabilitado.
class AnimalEventsScreen extends StatefulWidget {
  const AnimalEventsScreen({
    required this.animal,
    required this.provider,
    this.owner,
    this.initialDayFilter,
    this.onRegisterRequested,
    super.key,
  });

  final Animal animal;
  final EventProvider provider;

  /// Pessoa deste aparelho, marcada no filtro.
  final Author? owner;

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
  @override
  void initState() {
    super.initState();
    // A tela é a dona dos filtros: tipo volta para "Todos" (null) e o dia vem
    // do calendário do detalhe, quando houver. Atribuições diretas nos setters
    // só notificam quando o valor realmente muda.
    widget.provider.typeFilter = null;
    widget.provider.personFilter = null;
    widget.provider.dayFilter = widget.initialDayFilter;
    unawaited(widget.provider.loadForAnimal(widget.animal.id));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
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
          if (widget.provider.people case final people when people.length > 1)
            ...[const SizedBox(height: 16), _buildPersonFilter(people)],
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
        ChoiceChip(
          key: const Key('chip-type-todos'),
          label: const Text('Todos'),
          selected: provider.typeFilter == null,
          onSelected: (_) => provider.typeFilter = null,
        ),
        for (final type in eventTypes)
          EventTypeChip(
            key: Key('chip-type-${type.slug}'),
            type: type.value,
            selected: provider.typeFilter == type.value,
            onSelected: () => provider.typeFilter = type.value,
          ),
      ],
    );
  }

  Widget _buildPersonFilter(List<Author> people) {
    final selected = widget.provider.personFilter;
    // O campo só lê o valor ao ser montado, e registrar um evento o limpa.
    return KeyedSubtree(
      key: ValueKey(selected),
      child: VetDropdownField<String?>(
        fieldKey: const Key('events-person-filter'),
        label: 'Registrado por',
        value: selected,
        items: [
          const DropdownMenuItem(child: Text('Todas as pessoas')),
          for (final person in people)
            DropdownMenuItem(
              value: person.id,
              child: Text(
                personLabel(person, widget.owner),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (value) => widget.provider.personFilter = value,
      ),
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
    final hasFilter =
        provider.typeFilter != null ||
        provider.dayFilter != null ||
        provider.personFilter != null;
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
                  if (event.author?.name case final author?)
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
