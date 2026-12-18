import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/event_type_badge.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/vet_date_field.dart';
import 'package:vet_plus/components/vet_dropdown_field.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/providers/event_provider.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

class AnimalEventsScreen extends StatefulWidget {
  const AnimalEventsScreen({
    required this.animal,
    required this.provider,
    super.key,
  });

  final Animal animal;
  final EventProvider provider;

  @override
  State<AnimalEventsScreen> createState() => _AnimalEventsScreenState();
}

class _AnimalEventsScreenState extends State<AnimalEventsScreen> {
  static const _eventTypes = [
    'Nutricional',
    'Reprodutivo',
    'Saúde',
    'Performance',
    'Geral',
  ];

  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  String _eventType = 'Geral';
  DateTime? _eventDate = DateUtils.dateOnly(DateTime.now());
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    unawaited(widget.provider.loadForAnimal(widget.animal.id));
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validateDescription(String? value) =>
      value?.trim().isNotEmpty == true
      ? null
      : 'Informe a descrição do evento.';

  String? _validateEventDate(DateTime? value) =>
      value == null ? 'Selecione a data do evento.' : null;

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();
    final created = await widget.provider.createEvent(
      EventCreate(
        animalId: widget.animal.id,
        type: _eventType,
        description: _descriptionController.text.trim(),
        eventDate: _eventDate!,
      ),
    );
    if (mounted && created != null) {
      setState(() => _successMessage = 'Evento registrado com sucesso.');
    }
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
    appBar: AppBar(title: Text('Eventos de ${widget.animal.name}')),
    floatingActionButton: const FloatingActionButton.extended(
      key: Key('fab-new-event'),
      onPressed: null,
      icon: Icon(Icons.add),
      label: Text('Registrar evento'),
    ),
    body: AnimatedBuilder(
      animation: widget.provider,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const LocalDataNotice(compact: true),
          if (widget.provider.isLoading)
            const AsyncStatePanel(
              state: AsyncStatePanelState.loading,
              message: 'Carregando eventos...',
            )
          else if (widget.provider.error != null)
            AsyncStatePanel(
              state: AsyncStatePanelState.error,
              message: widget.provider.error,
              onRetry: () =>
                  unawaited(widget.provider.loadForAnimal(widget.animal.id)),
            )
          else if (widget.provider.events.isEmpty)
            const AsyncStatePanel(
              state: AsyncStatePanelState.empty,
              emptyTitle: 'Nenhum evento por aqui ainda',
              message: 'Nenhum evento encontrado.',
            )
          else
            ...widget.provider.events.map(
              (event) => Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Selo do tipo: ícone à esquerda (FR-009). O rótulo
                      // repete `event.type` abaixo — redundância deliberada.
                      EventTypeBadge(typeId: event.type, showLabel: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.description,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${event.type} · ${_formatDate(event.eventDate)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const Divider(height: 32),
          Text(
            'Registrar evento',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VetDropdownField<String>(
                  fieldKey: const Key('event-type'),
                  label: 'Tipo',
                  value: _eventType,
                  items: _eventTypes
                      .map(
                        (type) => DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _eventType = value);
                    }
                  },
                ),
                VetTextField(
                  key: const Key('event-description'),
                  label: 'Descrição',
                  controller: _descriptionController,
                  maxLines: 2,
                  validator: _validateDescription,
                ),
                VetDateField(
                  fieldKey: const Key('event-date'),
                  label: 'Data do evento',
                  initialDate: _eventDate,
                  firstDate: DateTime(DateTime.now().year - 5, 1, 1),
                  lastDate: DateTime(DateTime.now().year, 12, 31),
                  onDateSelected: (value) => setState(() => _eventDate = value),
                  validator: _validateEventDate,
                ),
                const SizedBox(height: 16),
                VetPrimaryButton(
                  label: 'REGISTRAR EVENTO',
                  onPressed: widget.provider.isCreating ? null : _submit,
                ),
                if (widget.provider.isCreating) ...[
                  const SizedBox(height: 12),
                  const Center(
                    child: SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ],
                if (widget.provider.createError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      widget.provider.createError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (_successMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_successMessage!, textAlign: TextAlign.center),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  static String _formatDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.year}';
}
