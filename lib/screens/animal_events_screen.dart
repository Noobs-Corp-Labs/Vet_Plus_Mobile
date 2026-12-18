import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/providers/event_provider.dart';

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
  final _dateController = TextEditingController(text: _today());
  String _eventType = 'Geral';
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    unawaited(widget.provider.loadForAnimal(widget.animal.id));
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  String? _validateDescription(String? value) =>
      value?.trim().isNotEmpty == true
      ? null
      : 'Informe a descrição do evento.';

  String? _validateDate(String? value) {
    final dateText = value?.trim() ?? '';
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateText)) {
      return 'Use uma data válida no formato AAAA-MM-DD.';
    }
    final date = DateTime.tryParse(dateText);
    if (date == null || _dateOnly(date) != dateText) {
      return 'Use uma data válida no formato AAAA-MM-DD.';
    }
    return null;
  }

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
        eventDate: DateTime.parse('${_dateController.text.trim()}T00:00:00'),
      ),
    );
    if (mounted && created != null) {
      setState(() => _successMessage = 'Evento registrado com sucesso.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Eventos de ${widget.animal.name}')),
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
              message: 'Nenhum evento encontrado.',
            )
          else
            ...widget.provider.events.map(
              (event) => Card(
                child: ListTile(
                  title: Text(event.description),
                  subtitle: Text(
                    '${event.type} · ${_formatDate(event.eventDate)}',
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
                DropdownButtonFormField<String>(
                  key: const Key('event-type'),
                  initialValue: _eventType,
                  decoration: const InputDecoration(labelText: 'Tipo'),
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
                TextFormField(
                  key: const Key('event-description'),
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Descrição'),
                  maxLines: 2,
                  validator: _validateDescription,
                ),
                TextFormField(
                  key: const Key('event-date'),
                  controller: _dateController,
                  decoration: const InputDecoration(
                    labelText: 'Data do evento',
                    hintText: 'AAAA-MM-DD',
                  ),
                  keyboardType: TextInputType.datetime,
                  validator: _validateDate,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: widget.provider.isCreating ? null : _submit,
                    child: widget.provider.isCreating
                        ? const CircularProgressIndicator()
                        : const Text('REGISTRAR EVENTO'),
                  ),
                ),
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

  static String _today() => _dateOnly(DateTime.now());

  static String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  static String _formatDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.year}';
}
