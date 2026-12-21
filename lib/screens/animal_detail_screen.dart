import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/event_calendar.dart';
import 'package:vet_plus/components/status_chip.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/providers/event_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/animal_events_screen.dart';
import 'package:vet_plus/screens/create_animal_screen.dart';
import 'package:vet_plus/screens/event_register_sheet.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/animal_age.dart';

class AnimalDetailScreen extends StatefulWidget {
  const AnimalDetailScreen({
    required this.animal,
    required this.provider,
    required this.dependencies,
    super.key,
  });

  final Animal animal;

  /// O mesmo da lista, para a edição aparecer nela ao voltar.
  final AnimalProvider provider;
  final AppDependencies dependencies;

  @override
  State<AnimalDetailScreen> createState() => _AnimalDetailScreenState();
}

class _AnimalDetailScreenState extends State<AnimalDetailScreen> {
  /// Provider próprio da tela (contrato §6): o calendário e a lista de eventos
  /// compartilham a MESMA instância, então o que é criado na folha aparece nos
  /// dois lugares sem releitura.
  late final EventProvider _eventProvider = EventProvider(
    widget.dependencies.events,
  );

  /// Mês exibido no calendário (controlado — o widget não tem estado interno).
  late DateTime _displayedMonth;

  /// Estado da tela: a edição o substitui sem sair do detalhe.
  late Animal _animal = widget.animal;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayedMonth = DateTime(now.year, now.month);
    // `_notifyAfterBuild` dentro do provider adia a notificação para depois do
    // frame, então disparar aqui não gera "setState during build".
    unawaited(_eventProvider.loadForAnimal(_animal.id));
  }

  @override
  void didUpdateWidget(AnimalDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animal != oldWidget.animal) {
      _animal = widget.animal;
    }
  }

  @override
  void dispose() {
    _eventProvider.dispose();
    super.dispose();
  }

  Future<void> _edit(AnimalStatusRepository statuses) async {
    final updated = await AppNavigation.push<Animal>(
      context,
      CreateAnimalScreen(
        provider: widget.provider,
        statusProvider: AnimalStatusProvider(statuses),
        animal: _animal,
      ),
    );
    if (mounted && updated != null) {
      // Mudar o status acrescenta um evento ao histórico (FR-037 da spec 009).
      if (updated.status != _animal.status) {
        unawaited(_eventProvider.loadForAnimal(updated.id));
      }
      setState(() => _animal = updated);
    }
  }

  Future<void> _registerEvent() async {
    await showEventRegisterSheet(
      context,
      animal: _animal,
      provider: _eventProvider,
    );
    // O evento pode ser da primeira vez de alguém neste animal.
    await widget.provider.refreshPeople();
  }

  void _changeMonth(int delta) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + delta,
      );
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        _animal.name,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      actions: [
        if (widget.dependencies.animalStatuses case final statuses?)
          IconButton(
            key: const Key('detail-edit'),
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Editar animal',
            onPressed: () => unawaited(_edit(statuses)),
          ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        // FR-008/§ V: selo de status no topo, junto do nome. O valor gravado
        // não muda (FR-013).
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: StatusChip(statusId: _animal.status),
        ),
        const SizedBox(height: 20),
        _buildData(),
        Divider(
          key: const Key('detail-calendar-divider'),
          height: 1,
          color: VetPlusTokens.of(context).fieldBorder,
        ),
        const SizedBox(height: 24),
        _buildCalendarSection(context),
        const SizedBox(height: 12),
        VetSecondaryButton(
          label: 'VER EVENTOS',
          key: const Key('detail-ver-eventos'),
          onPressed: () => AppNavigation.push(
            context,
            AnimalEventsScreen(
              animal: _animal,
              provider: _eventProvider,
              owner: widget.provider.owner,
              onRegisterRequested: () => unawaited(_registerEvent()),
            ),
          ),
        ),
      ],
    ),
  );

  /// Dados em duas colunas iguais; descrição e fazenda na largura toda.
  Widget _buildData() {
    final farms = widget.provider.farms;
    return Column(
      key: const Key('detail-data'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TwoColumns(
          children: [
            // O código aparece completo; sem ele, o dado some (FR-005).
            if (_hasText(_animal.earTag))
              _DetailRow(label: 'Código de orelha', value: _animal.earTag!),
            _DetailRow(label: 'Raça', value: _animal.breed.name),
            _DetailRow(
              label: 'Nascimento',
              value: _formatDate(_animal.birthDate),
            ),
            _DetailRow(
              label: 'Idade',
              value: animalAge(_animal.birthDate, DateTime.now()),
            ),
          ],
        ),
        if (_hasText(_animal.description))
          _DetailRow(label: 'Descrição', value: _animal.description),
        if (farms.length > 1)
          _DetailRow(
            key: const Key('detail-farm'),
            label: 'Fazenda',
            value: widget.provider.farmLabels[_animal.farmId] ?? '',
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  /// Seção do calendário (contrato §6): entre os dados e "VER EVENTOS".
  /// Numa falha de leitura (FR-002) o calendário fica sem pontos e a seção
  /// oferece repetir a leitura, em vez de escondê-lo.
  Widget _buildCalendarSection(BuildContext context) => AnimatedBuilder(
    animation: _eventProvider,
    builder: (context, _) {
      final error = _eventProvider.error;
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Calendário',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            EventCalendar(
              events: _eventProvider.events,
              displayedMonth: _displayedMonth,
              onDayTap: _openEventsForDay,
              onPreviousMonth: () => _changeMonth(-1),
              onNextMonth: () => _changeMonth(1),
            ),
            if (error != null) ...[
              const SizedBox(height: 4),
              Text(
                error,
                key: const Key('calendar-error'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const Key('calendar-retry'),
                  onPressed: () => unawaited(
                    _eventProvider.loadForAnimal(_animal.id),
                  ),
                  child: const Text('TENTAR NOVAMENTE'),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );

  /// Toque em dia com ponto: abre a lista já filtrada por aquele dia, com o
  /// MESMO provider (o calendário continua atualizado sem releitura).
  void _openEventsForDay(DateTime day) {
    AppNavigation.push(
      context,
      AnimalEventsScreen(
        animal: _animal,
        provider: _eventProvider,
        owner: widget.provider.owner,
        initialDayFilter: day,
        onRegisterRequested: () => unawaited(_registerEvent()),
      ),
    );
  }

  static bool _hasText(String? value) => value != null && value.trim().isNotEmpty;

  static String _formatDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.year}';
}

/// [children] de dois em dois, com metade da largura cada; um por linha quando
/// não há espaço.
class _TwoColumns extends StatelessWidget {
  const _TwoColumns({required this.children});

  static const double _gap = 16;

  /// Largura mínima (em dp, com fonte normal) de cada coluna.
  static const double _minColumnWidth = 100;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final column = (constraints.maxWidth - _gap) / 2;
      final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
      if (column / textScale < _minColumnWidth) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      }
      return Column(
        children: [
          for (var i = 0; i < children.length; i += 2)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: column, child: children[i]),
                const SizedBox(width: _gap),
                if (i + 1 < children.length)
                  SizedBox(width: column, child: children[i + 1]),
              ],
            ),
        ],
      );
    },
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, super.key});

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
