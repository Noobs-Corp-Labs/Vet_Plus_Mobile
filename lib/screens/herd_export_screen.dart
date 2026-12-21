import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_date_field.dart';
import 'package:vet_plus/components/vet_password_field.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/providers/herd_export_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/herd_animal_picker_screen.dart';
import 'package:vet_plus/services/herd_services.dart';
import 'package:vet_plus/utils/count_text.dart';
import 'package:vet_plus/utils/form_validators.dart';

/// Exporta o rebanho de [farm], inteiro ou em parte, para um arquivo com senha.
///
/// Contrato: `specs/009-herd-backup-sharing/contracts/ui-keys.md`. Fecha com
/// `true` quando o arquivo chega ao destino.
class HerdExportScreen extends StatefulWidget {
  const HerdExportScreen({
    required this.services,
    required this.farm,
    super.key,
  });

  final HerdServices services;
  final Farm farm;

  @override
  State<HerdExportScreen> createState() => _HerdExportScreenState();
}

class _HerdExportScreenState extends State<HerdExportScreen> {
  static const _periods = <({ExportPeriod value, String label, String key})>[
    (value: ExportPeriod.all, label: 'Todo o período', key: 'all'),
    (value: ExportPeriod.week, label: 'Últimos 7 dias', key: 'week'),
    (value: ExportPeriod.month, label: 'Este mês', key: 'month'),
    (value: ExportPeriod.custom, label: 'Escolher datas', key: 'custom'),
  ];

  late final HerdExportProvider _provider = HerdExportProvider(
    widget.services,
    widget.farm.id,
  );
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  ExportDestination? _destination;

  @override
  void initState() {
    super.initState();
    unawaited(_provider.load());
  }

  @override
  void dispose() {
    _provider.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _export(ExportDestination destination) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _destination = destination);
    final done = await _provider.export(destination, _password.text);
    if (!mounted || !done) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (destination) {
          ExportDestination.device => 'Arquivo salvo no aparelho.',
          ExportDestination.otherApp =>
            'Arquivo entregue ao app escolhido. Confira o envio nele.',
        }),
      ),
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _chooseAnimals() async {
    final ids = await AppNavigation.push<Set<String>>(
      context,
      HerdAnimalPickerScreen(
        animals: _provider.animals,
        selected: _provider.animalIds,
      ),
    );
    if (ids != null) {
      _provider.setAnimals(ids);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _provider,
    builder: (context, _) => PopScope<Object?>(
      canPop: !_provider.busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Exportar rebanho')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.farm.name,
                    key: const Key('export-farm'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _buildScope(context),
                  const SizedBox(height: 24),
                  ..._buildPassword(context),
                  const SizedBox(height: 24),
                  ..._buildActions(context),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildScope(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('O que exportar', style: Theme.of(context).textTheme.titleMedium),
      RadioGroup<bool>(
        groupValue: _provider.partial,
        onChanged: (value) => _provider.setPartial(value ?? false),
        child: const Column(
          children: [
            RadioListTile<bool>(
              key: Key('export-scope-full'),
              contentPadding: EdgeInsets.zero,
              value: false,
              title: Text('Rebanho completo'),
              subtitle: Text('Serve para recuperar tudo em outro aparelho.'),
            ),
            RadioListTile<bool>(
              key: Key('export-scope-partial'),
              contentPadding: EdgeInsets.zero,
              value: true,
              title: Text('Parte do rebanho'),
              subtitle: Text('Por período, por animais ou pelos dois.'),
            ),
          ],
        ),
      ),
      if (_provider.partial) ..._buildPartial(context),
    ],
  );

  List<Widget> _buildPartial(BuildContext context) {
    final theme = Theme.of(context);
    final selection = _provider.selection;
    final problem = _provider.scopeProblem;
    final chosen = _provider.animalIds.length;
    return [
      const SizedBox(height: 8),
      Text('Período', style: theme.textTheme.titleSmall),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        children: [
          for (final option in _periods)
            ChoiceChip(
              key: Key('export-period-${option.key}'),
              label: Text(option.label),
              selected: _provider.period == option.value,
              onSelected: (_) => _provider.setPeriod(option.value),
            ),
        ],
      ),
      if (_provider.period == ExportPeriod.custom) ...[
        const SizedBox(height: 12),
        VetDateField(
          label: 'De',
          fieldKey: const Key('export-period-from'),
          firstDate: DateTime(2000),
          lastDate: DateTime.now(),
          initialDate: _provider.customFrom,
          onDateSelected: _provider.setCustomFrom,
        ),
        const SizedBox(height: 12),
        VetDateField(
          label: 'Até',
          fieldKey: const Key('export-period-to'),
          firstDate: DateTime(2000),
          lastDate: DateTime.now(),
          initialDate: _provider.customTo,
          onDateSelected: _provider.setCustomTo,
        ),
      ],
      const SizedBox(height: 8),
      ListTile(
        key: const Key('export-animals'),
        contentPadding: EdgeInsets.zero,
        title: const Text('Animais'),
        subtitle: Text(
          chosen == 0
              ? 'Todos'
              : countText(chosen, 'animal escolhido', 'animais escolhidos'),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: _provider.isLoaded ? _chooseAnimals : null,
      ),
      const SizedBox(height: 8),
      if (problem != null)
        Text(problem, key: const Key('export-scope-problem'))
      else if (selection != null)
        Text(
          'O arquivo leva ${_countsOf(selection)}.',
          key: const Key('export-partial-counts'),
          style: theme.textTheme.titleSmall,
        ),
      const SizedBox(height: 8),
      const Text(
        'Este arquivo leva só parte do rebanho e não substitui a cópia '
        'completa.',
      ),
    ];
  }

  List<Widget> _buildPassword(BuildContext context) => [
    Text('Senha do arquivo', style: Theme.of(context).textTheme.titleMedium),
    const SizedBox(height: 8),
    const Text(
      'Guarde esta senha. Sem ela, ninguém consegue abrir o arquivo, nem você.',
    ),
    const SizedBox(height: 16),
    VetPasswordField(
      fieldKey: const Key('export-password'),
      label: 'Senha',
      helperText: 'Pelo menos 8 caracteres.',
      controller: _password,
      enabled: !_provider.busy,
      validator: FormValidators.validateFilePassword,
    ),
    const SizedBox(height: 16),
    VetPasswordField(
      fieldKey: const Key('export-password-confirm'),
      label: 'Confirmar senha',
      controller: _confirmation,
      enabled: !_provider.busy,
      validator: (value) =>
          FormValidators.validatePasswordConfirmation(value, _password.text),
    ),
  ];

  List<Widget> _buildActions(BuildContext context) {
    final error = _provider.error;
    final ready =
        _provider.isLoaded && !_provider.busy && _provider.scopeProblem == null;
    return [
      if (error != null) ...[
        Text(
          error,
          key: const Key('export-error'),
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        const SizedBox(height: 12),
      ],
      if (_provider.busy) ...[
        const LinearProgressIndicator(semanticsLabel: 'Preparando o arquivo'),
        const SizedBox(height: 12),
      ],
      VetPrimaryButton(
        key: const Key('export-save'),
        label: 'SALVAR NO APARELHO',
        loading: _provider.busy && _destination == ExportDestination.device,
        onPressed: ready ? () => _export(ExportDestination.device) : null,
      ),
      const SizedBox(height: 12),
      VetSecondaryButton(
        key: const Key('export-share'),
        label: 'ENVIAR',
        onPressed: ready ? () => _export(ExportDestination.otherApp) : null,
      ),
    ];
  }

  static String _countsOf(HerdSnapshot herd) =>
      '${countText(herd.animals.length, 'animal', 'animais')} e '
      '${countText(herd.events.length, 'evento', 'eventos')}';
}
