import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/breed_selector.dart';
import 'package:vet_plus/components/discard_guard.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/vet_date_field.dart';
import 'package:vet_plus/components/vet_dropdown_field.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/utils/animal_status_display.dart';
import 'package:vet_plus/utils/form_validators.dart';

/// Formulário do animal (mock 08): cadastro e, com [animal], edição.
///
/// A edição usa os mesmos campos e regras (spec 008) e fecha devolvendo o
/// [Animal] atualizado para quem abriu a tela.
class CreateAnimalScreen extends StatefulWidget {
  const CreateAnimalScreen({
    required this.provider,
    required this.statusProvider,
    this.animal,
    super.key,
  });

  final AnimalProvider provider;
  final AnimalStatusProvider statusProvider;

  /// Animal em edição; `null` cadastra um novo.
  final Animal? animal;

  @override
  State<CreateAnimalScreen> createState() => _CreateAnimalScreenState();
}

class _CreateAnimalScreenState extends State<CreateAnimalScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: _animal?.name);
  late final _earTagController = TextEditingController(text: _animal?.earTag);
  late final _descriptionController = TextEditingController(
    text: _animal?.description,
  );
  late DateTime? _birthDate = _animal?.birthDate;
  late String? _selectedBreedId = _animal?.breed.id;
  late String _status = _initialStatus;

  /// Só no cadastro, e só com mais de uma fazenda no aparelho.
  late final bool _asksFarm =
      _animal == null && widget.provider.farms.length > 1;
  late final String? _initialFarmId =
      widget.provider.shownFarms.singleOrNull?.id;
  late String? _farmId = _initialFarmId;

  Animal? get _animal => widget.animal;
  String get _initialStatus => _animal?.status ?? 'Disponivel';

  bool get _isDirty =>
      _nameController.text.trim() != (_animal?.name ?? '') ||
      _earTagController.text.trim().toUpperCase() != (_animal?.earTag ?? '') ||
      _descriptionController.text.trim() != (_animal?.description ?? '') ||
      _birthDate != _animal?.birthDate ||
      _selectedBreedId != _animal?.breed.id ||
      _status != _initialStatus ||
      _farmId != _initialFarmId;

  @override
  void initState() {
    super.initState();
    // O provider vive mais que a tela: um erro anterior não vale aqui.
    widget.provider.saveError = null;
    unawaited(widget.provider.loadBreeds());
    unawaited(widget.statusProvider.loadStatuses());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _earTagController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// O seletor restringe o intervalo (`firstDate`/`lastDate`), então só falta
  /// exigir a presença da data.
  String? _validateBirthDate(DateTime? value) =>
      value == null ? 'Informe a data de nascimento.' : null;

  Future<void> _submit() async {
    final formIsValid = _formKey.currentState?.validate() ?? false;
    if (!formIsValid || _selectedBreedId == null || _birthDate == null) {
      return;
    }

    FocusScope.of(context).unfocus();
    final data = AnimalCreate(
      earTag: _earTagController.text.trim().isEmpty
          ? null
          : _earTagController.text.trim().toUpperCase(),
      breedId: _selectedBreedId!,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      birthDate: _birthDate!,
      status: _status,
    );
    final editing = _animal;
    final saved = editing == null
        ? await widget.provider.createAnimal(data, farmId: _farmId)
        : await widget.provider.updateAnimal(editing.id, data);
    // O provider já recarregou a lista; no cadastro, também limpou os filtros
    // para o novo animal aparecer.
    if (mounted && saved != null) {
      AppNavigation.pop(context, saved);
    }
  }

  /// Há 30 anos (FR-008 da spec 006), ou a data já gravada, se for anterior:
  /// o campo não pode mostrar uma data diferente da que será salva.
  DateTime get _firstBirthDate {
    final now = DateTime.now();
    final limit = DateTime(now.year - 30, now.month, now.day);
    final current = _animal?.birthDate;
    return current != null && current.isBefore(limit)
        ? DateUtils.dateOnly(current)
        : limit;
  }

  /// Status do catálogo, mais o do animal caso tenha saído do catálogo: o
  /// seletor exige que o valor atual esteja entre as opções.
  List<String> get _statusOptions {
    final statuses = widget.statusProvider.statuses;
    return statuses.contains(_initialStatus)
        ? statuses
        : [...statuses, _initialStatus];
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _animal != null;
    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar animal' : 'Cadastrar animal'),
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([widget.provider, widget.statusProvider]),
        builder: (context, _) {
          if (widget.statusProvider.isLoading &&
              widget.statusProvider.statuses.isEmpty) {
            return const AsyncStatePanel(
              state: AsyncStatePanelState.loading,
              message: 'Carregando status...',
            );
          }
          if (widget.statusProvider.error != null ||
              widget.statusProvider.statuses.isEmpty) {
            return AsyncStatePanel(
              state: AsyncStatePanelState.error,
              message:
                  widget.statusProvider.error ?? 'Nenhum status disponível.',
              onRetry: () => unawaited(widget.statusProvider.loadStatuses()),
            );
          }
          if (widget.provider.isLoadingBreeds &&
              widget.provider.breeds.isEmpty) {
            return const AsyncStatePanel(
              state: AsyncStatePanelState.loading,
              message: 'Carregando raças...',
            );
          }
          if (widget.provider.breedError != null) {
            return AsyncStatePanel(
              state: AsyncStatePanelState.error,
              message: widget.provider.breedError,
              onRetry: () => unawaited(widget.provider.loadBreeds()),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_asksFarm) ...[
                        VetDropdownField<String>(
                          fieldKey: const Key('animal-farm'),
                          label: 'Fazenda',
                          value: _farmId,
                          items: [
                            for (final farm in widget.provider.farms)
                              DropdownMenuItem(
                                value: farm.id,
                                child: Text(
                                  widget.provider.farmLabels[farm.id]!,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) => setState(() => _farmId = value),
                          validator: (value) =>
                              value == null ? 'Escolha a fazenda.' : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      VetTextField(
                        key: const Key('animal-name'),
                        label: 'Nome',
                        controller: _nameController,
                        validator: FormValidators.validateAnimalName,
                      ),
                      const SizedBox(height: 12),
                      VetTextField(
                        key: const Key('animal-ear-tag'),
                        label: 'Código de orelha',
                        controller: _earTagController,
                        validator: FormValidators.validateEarTag,
                      ),
                      const SizedBox(height: 12),
                      VetTextField(
                        key: const Key('animal-description'),
                        label: 'Descrição',
                        controller: _descriptionController,
                        maxLines: 3,
                        validator: FormValidators.validateAnimalDescription,
                      ),
                      const SizedBox(height: 12),
                      VetDateField(
                        fieldKey: const Key('animal-birth-date'),
                        label: 'Data de nascimento',
                        initialDate: _birthDate,
                        firstDate: _firstBirthDate,
                        lastDate: DateTime(
                          DateTime.now().year,
                          DateTime.now().month,
                          DateTime.now().day,
                        ),
                        onDateSelected: (value) =>
                            setState(() => _birthDate = value),
                        validator: _validateBirthDate,
                      ),
                      const SizedBox(height: 16),
                      BreedSelector(
                        breeds: widget.provider.breeds,
                        value: _selectedBreedId,
                        onChanged: (value) =>
                            setState(() => _selectedBreedId = value),
                        validator: (value) =>
                            value == null ? 'Selecione uma raça.' : null,
                      ),
                      const SizedBox(height: 16),
                      VetDropdownField<String>(
                        label: 'Status',
                        value: _status,
                        items: _statusOptions
                            .map(
                              (status) => DropdownMenuItem<String>(
                                value: status,
                                child: Text(displayAnimalStatus(status)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _status = value);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      const LocalDataNotice(compact: true),
                      const SizedBox(height: 16),
                      Center(
                        child: VetPrimaryButton(
                          label: isEditing
                              ? 'SALVAR ALTERAÇÕES'
                              : 'CADASTRAR ANIMAL',
                          key: const Key('animal-submit'),
                          loading: widget.provider.isSaving,
                          onPressed: _submit,
                        ),
                      ),
                      if (widget.provider.saveError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            widget.provider.saveError!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    return DiscardGuard(isDirty: () => _isDirty, child: scaffold);
  }
}
