import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/breed_selector.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';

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
  final _birthDateController = TextEditingController();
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
    _birthDateController.dispose();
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

  String? _validateBirthDate(String? value) {
    final dateText = value?.trim() ?? '';
    if (dateText.isEmpty) {
      return 'Informe a data de nascimento.';
    }
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateText)) {
      return 'Use o formato AAAA-MM-DD.';
    }
    final birthDate = DateTime.tryParse(dateText);
    if (birthDate == null || _dateOnly(birthDate) != dateText) {
      return 'Informe uma data válida.';
    }
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    if (birthDate.isAfter(todayDate)) {
      return 'A data de nascimento não pode ser futura.';
    }
    final earliestDate = DateTime(today.year - 30, today.month, today.day);
    if (birthDate.isBefore(earliestDate)) {
      return 'A data de nascimento não pode ter mais de 30 anos.';
    }
    return null;
  }

  Future<void> _submit() async {
    final formIsValid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _breedError = _selectedBreedId == null ? 'Selecione uma raça.' : null;
    });
    if (!formIsValid || _selectedBreedId == null) {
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
        birthDate: DateTime.parse(_birthDateController.text.trim()),
        status: _status,
      ),
    );
    if (mounted && created != null) {
      setState(() => _created = true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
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
            message: widget.statusProvider.error ?? 'Nenhum status disponível.',
            onRetry: () => unawaited(widget.statusProvider.loadStatuses()),
          );
        }
        if (widget.provider.isLoadingBreeds && widget.provider.breeds.isEmpty) {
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
                    TextFormField(
                      key: const Key('animal-name'),
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'Nome'),
                      textCapitalization: TextCapitalization.words,
                      validator: _validateName,
                    ),
                    TextFormField(
                      key: const Key('animal-ear-tag'),
                      controller: _earTagController,
                      decoration: const InputDecoration(
                        labelText: 'Código de orelha',
                      ),
                      textCapitalization: TextCapitalization.characters,
                      validator: _validateEarTag,
                    ),
                    TextFormField(
                      key: const Key('animal-description'),
                      controller: _descriptionController,
                      decoration: const InputDecoration(labelText: 'Descrição'),
                      maxLines: 3,
                      validator: _validateDescription,
                    ),
                    TextFormField(
                      key: const Key('animal-birth-date'),
                      controller: _birthDateController,
                      decoration: const InputDecoration(
                        labelText: 'Data de nascimento',
                        hintText: 'AAAA-MM-DD',
                      ),
                      keyboardType: TextInputType.datetime,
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
                    DropdownButtonFormField<String>(
                      initialValue: _status,
                      decoration: const InputDecoration(labelText: 'Status'),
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
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: widget.provider.isCreating ? null : _submit,
                        child: widget.provider.isCreating
                            ? const CircularProgressIndicator()
                            : const Text('CADASTRAR ANIMAL'),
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

  static String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
