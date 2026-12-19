import 'package:material_ui/material_ui.dart';

import '../components/discard_guard.dart';
import '../components/local_data_notice.dart';
import '../components/vet_date_field.dart';
import '../components/vet_primary_button.dart';
import '../components/vet_secondary_button.dart';
import '../components/vet_text_field.dart';
import '../models/animal.dart';
import '../models/event.dart';
import '../providers/event_provider.dart';
import '../theme/vet_plus_theme.dart';

/// Abre a folha de registro de evento (mock 11).
///
/// Contrato: `specs/007-events-profile/contracts/events-profile.md` §4.
///
/// `isScrollControlled` permite a folha crescer com o teclado; o padding
/// inferior usa `MediaQuery.viewInsets.bottom` para o conteúdo nunca ficar sob
/// o teclado.
Future<void> showEventRegisterSheet(
  BuildContext context, {
  required Animal animal,
  required EventProvider provider,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // Com o teclado aberto a folha sobe; não pode ficar sob a barra de status.
    useSafeArea: true,
    // Arrastar fecharia sem passar pela confirmação do [DiscardGuard].
    enableDrag: false,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (sheetContext) =>
        EventRegisterSheet(animal: animal, provider: provider),
  );
}

/// Tipos de evento na ordem do mock 11, com o rótulo exibido.
///
/// O valor cru (`'Nutricional'`, ...) é o que vai para o Firestore e para o
/// filtro do provider; o rótulo é apenas apresentação.
const List<({String value, String label, Key chipKey})> _eventTypes = [
  (
    value: 'Nutricional',
    label: 'Nutricional',
    chipKey: Key('event-type-chip-nutricional'),
  ),
  (
    value: 'Reprodutivo',
    label: 'Reprodutivo',
    chipKey: Key('event-type-chip-reprodutivo'),
  ),
  (value: 'Saúde', label: 'Saúde', chipKey: Key('event-type-chip-saude')),
  (
    value: 'Performance',
    label: 'Performance',
    chipKey: Key('event-type-chip-performance'),
  ),
  (value: 'Geral', label: 'Geral', chipKey: Key('event-type-chip-geral')),
];

/// Folha de registro de evento (mock 11).
///
/// Não recebe provider por parâmetro de `ancestor`: os botões agem sobre o
/// [provider] injetado, que é o mesmo da lista, para que a lista e o
/// calendário reflitam o novo evento sem recarga extra.
class EventRegisterSheet extends StatefulWidget {
  const EventRegisterSheet({
    required this.animal,
    required this.provider,
    super.key,
  });

  final Animal animal;
  final EventProvider provider;

  @override
  State<EventRegisterSheet> createState() => _EventRegisterSheetState();
}

class _EventRegisterSheetState extends State<EventRegisterSheet> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();

  /// Sem valor até a pessoa escolher: um tipo pré-marcado seria gravado por
  /// engano, e o evento não pode ser editado (spec 007, FR-007).
  String? _selectedType;
  bool _typeMissing = false;
  final _typeKey = GlobalKey();

  /// Hoje, sem hora: o seletor opera só com datas.
  late DateTime _eventDate;

  String? _submitError;

  @override
  void initState() {
    super.initState();
    _eventDate = DateUtils.dateOnly(DateTime.now());
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validateDescription(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Informe a descrição do evento.';
    }
    if (text.length > 500) {
      return 'A descrição deve ter até 500 caracteres.';
    }
    return null;
  }

  Future<void> _submit() async {
    final type = _selectedType;
    final formIsValid = _formKey.currentState?.validate() ?? false;
    if (type == null) {
      setState(() => _typeMissing = true);
      // Com o teclado aberto, os tipos podem ter rolado para fora da vista.
      await Scrollable.ensureVisible(_typeKey.currentContext!);
      return;
    }
    if (!formIsValid) {
      return;
    }
    setState(() => _submitError = null);
    final created = await widget.provider.createEvent(
      EventCreate(
        animalId: widget.animal.id,
        type: type,
        description: _descriptionController.text.trim(),
        eventDate: _eventDate,
        createdAt: DateTime.now(),
      ),
    );
    if (!mounted) {
      return;
    }
    if (created != null) {
      Navigator.of(context).pop();
      return;
    }
    setState(
      () => _submitError =
          widget.provider.createError ??
          'Não foi possível registrar o evento. Tente novamente.',
    );
  }

  void _cancel() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<VetPlusTokens>()!;
    final media = MediaQuery.of(context);
    final now = DateUtils.dateOnly(DateTime.now());

    final sheet = Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: media.viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Registrar evento',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: tokens.spacingSm),
            // Só os campos rolam: título e botões ficam sempre visíveis.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.shrink(key: _typeKey),
                    Wrap(
                      key: const Key('event-type'),
                      spacing: tokens.spacingSm,
                      runSpacing: tokens.spacingSm,
                      children: [
                        for (final type in _eventTypes)
                          ChoiceChip(
                            key: type.chipKey,
                            label: Text(type.label),
                            selected: _selectedType == type.value,
                            // Alvo de toque >= 48dp (constituicao VIII).
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) =>
                                setState(() {
                                  _selectedType = type.value;
                                  _typeMissing = false;
                                }),
                          ),
                      ],
                    ),
                    if (_typeMissing) ...[
                      SizedBox(height: tokens.spacingXs),
                      Text(
                        'Escolha o tipo do evento.',
                        key: const Key('event-type-error'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    SizedBox(height: tokens.spacingMd),
                    VetDateField(
                      fieldKey: const Key('event-date'),
                      label: 'Data do evento',
                      initialDate: _eventDate,
                      firstDate: DateTime(now.year - 30, now.month, now.day),
                      // Agendamento: eventos futuros são permitidos (FR-007).
                      lastDate: DateTime(now.year + 5, now.month, now.day),
                      onDateSelected: (date) {
                        if (date != null) {
                          setState(() => _eventDate = DateUtils.dateOnly(date));
                        }
                      },
                    ),
                    SizedBox(height: tokens.spacingMd),
                    VetTextField(
                      key: const Key('event-description'),
                      controller: _descriptionController,
                      label: 'Descrição',
                      hintText: 'Descreva o evento',
                      maxLines: 3,
                      maxLength: 500,
                      validator: _validateDescription,
                    ),
                    SizedBox(height: tokens.spacingSm),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _descriptionController,
                      builder: (context, value, _) => Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          '${value.text.length}/500',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.hintColor,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: tokens.spacingSm),
                    const LocalDataNotice(compact: true),
                  ],
                ),
              ),
            ),
            if (_submitError != null) ...[
              SizedBox(height: tokens.spacingSm),
              Text(
                _submitError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            SizedBox(height: tokens.spacingMd),
            VetPrimaryButton(
              label: 'REGISTRAR EVENTO',
              onPressed: _submit,
              key: const Key('event-submit'),
            ),
            // Com o teclado aberto, o espaço fica para os campos.
            if (media.viewInsets.bottom == 0) ...[
              SizedBox(height: tokens.spacingSm),
              VetSecondaryButton(
                label: 'CANCELAR',
                onPressed: _cancel,
                key: const Key('event-cancel'),
              ),
            ],
          ],
        ),
      ),
    );
    return DiscardGuard(
      isDirty: () => _descriptionController.text.trim().isNotEmpty,
      child: sheet,
    );
  }
}
