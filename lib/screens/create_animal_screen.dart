import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/breed_selector.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/vet_date_field.dart';
import 'package:vet_plus/components/vet_dropdown_field.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_text_field.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

class CreateAnimalScreen extends StatefulWidget {
  const CreateAnimalScreen({
    required this.provider,
    required this.statusProvider,
    super.key,
  });

  final AnimalProvider provider;
  final AnimalStatusProvider statusProvider;

  @override
  State<CreateAnimalScreen> createState() => _CreateAnimalScreenState();
}

class _CreateAnimalScreenState extends State<CreateAnimalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _earTagController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime? _birthDate;
  String? _selectedBreedId;
  String? _breedError;
  String _status = 'Disponivel';
  bool _created = false;

  @override
  void initState() {
    super.initState();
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

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Informe o nome do animal.';
    }
    if (name.length > 100) {
      return 'O nome deve ter no máximo 100 caracteres.';
    }
    return null;
  }

  String? _validateEarTag(String? value) {
    if ((value?.trim().length ?? 0) > 50) {
      return 'O código de orelha deve ter no máximo 50 caracteres.';
    }
    return null;
  }

  String? _validateDescription(String? value) {
    if ((value?.trim().length ?? 0) > 500) {
      return 'A descrição deve ter no máximo 500 caracteres.';
    }
    return null;
  }

  /// O seletor restringe o intervalo (`firstDate`/`lastDate`), então só falta
  /// exigir a presença da data.
  String? _validateBirthDate(DateTime? value) =>
      value == null ? 'Informe a data de nascimento.' : null;

  Future<void> _submit() async {
    final formIsValid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _breedError = _selectedBreedId == null ? 'Selecione uma raça.' : null;
    });
    if (!formIsValid || _selectedBreedId == null || _birthDate == null) {
      return;
    }

    FocusScope.of(context).unfocus();
    final created = await widget.provider.createAnimal(
      AnimalCreate(
        earTag: _earTagController.text.trim().isEmpty
            ? null
            : _earTagController.text.trim().toUpperCase(),
        breedId: _selectedBreedId!,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        birthDate: _birthDate!,
        status: _status,
      ),
    );
    if (mounted && created != null) {
      setState(() => _created = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      appBar: AppBar(title: const Text('Cadastrar animal')),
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
                      const LocalDataNotice(),
                      const SizedBox(height: 12),
                      VetTextField(
                        key: const Key('animal-name'),
                        label: 'Nome',
                        controller: _nameController,
                        validator: _validateName,
                      ),
                      const SizedBox(height: 12),
                      VetTextField(
                        key: const Key('animal-ear-tag'),
                        label: 'Código de orelha',
                        controller: _earTagController,
                        validator: _validateEarTag,
                      ),
                      const SizedBox(height: 12),
                      VetTextField(
                        key: const Key('animal-description'),
                        label: 'Descrição',
                        controller: _descriptionController,
                        maxLines: 3,
                        validator: _validateDescription,
                      ),
                      const SizedBox(height: 12),
                      VetDateField(
                        fieldKey: const Key('animal-birth-date'),
                        label: 'Data de nascimento',
                        firstDate: DateTime(
                          DateTime.now().year - 30,
                          DateTime.now().month,
                          DateTime.now().day,
                        ),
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
                      ),
                      if (_breedError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _breedError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      VetDropdownField<String>(
                        label: 'Status',
                        value: _status,
                        items: widget.statusProvider.statuses
                            .map(
                              (status) => DropdownMenuItem<String>(
                                value: status,
                                child: Text(status),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _status = value);
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: VetPrimaryButton(
                          label: 'CADASTRAR ANIMAL',
                          onPressed: widget.provider.isCreating
                              ? null
                              : _submit,
                        ),
                      ),
                      if (widget.provider.isCreating)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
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
                      if (_created)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Animal cadastrado com sucesso.',
                            textAlign: TextAlign.center,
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

    // As telas de teste montam sob um `MaterialApp` puro, sem os tokens do
    // app; os componentes padrão exigem `VetPlusTokens`. Injetamos o tema do
    // app apenas quando ausente (o tema real do host fica intocado).
    if (Theme.of(context).extension<VetPlusTokens>() != null) {
      return scaffold;
    }
    return Theme(data: VetPlusTheme.light, child: scaffold);
  }
}
