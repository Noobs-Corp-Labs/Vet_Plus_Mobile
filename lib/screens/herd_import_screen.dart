import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/discard_guard.dart';
import 'package:vet_plus/components/vet_password_field.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/merge_plan.dart';
import 'package:vet_plus/utils/plain_text.dart';
import 'package:vet_plus/providers/herd_import_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/import_animal_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/herd_services.dart';
import 'package:vet_plus/utils/count_text.dart';
import 'package:vet_plus/utils/date_text.dart';

/// Importa um arquivo do rebanho: escolha, senha, resumo e confirmação.
///
/// Contrato: `specs/009-herd-backup-sharing/contracts/ui-keys.md`.
class HerdImportScreen extends StatefulWidget {
  const HerdImportScreen({
    required this.dependencies,
    required this.services,
    this.receivedPath,
    super.key,
  });

  final AppDependencies dependencies;
  final HerdServices services;

  /// Arquivo tocado em outro app; `null` quando a pessoa ainda vai escolher.
  final String? receivedPath;

  @override
  State<HerdImportScreen> createState() => _HerdImportScreenState();
}

class _HerdImportScreenState extends State<HerdImportScreen> {
  late final HerdImportProvider _provider = HerdImportProvider(
    widget.services,
    widget.dependencies.breeds,
  );
  final _password = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.receivedPath case final path?) {
      unawaited(_provider.receive(path));
    }
  }

  @override
  void dispose() {
    _provider.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    // A senha digitada era a do arquivo anterior.
    if (await _provider.pick() && mounted) {
      _password.clear();
    }
  }

  Future<void> _open() async {
    FocusScope.of(context).unfocus();
    await _provider.open(_password.text);
  }

  Future<void> _confirm() async {
    // A lista é aberta de novo, o que fecha um formulário que estivesse por
    // baixo (research D9).
    if (!await DiscardGuard.confirmCloseAll(context)) {
      return;
    }
    if (!await _provider.confirm()) {
      return;
    }
    await widget.dependencies.auth.enterImportedHerd();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Importação concluída.')));
    unawaited(
      AppNavigation.resetTo<void>(
        context,
        AnimalListScreen(
          provider: widget.dependencies.createAnimalProvider(),
          dependencies: widget.dependencies,
        ),
      ),
    );
  }

  /// Sem novidades: guarda só o que já foi visto e fecha.
  Future<void> _finish() async {
    if (await _provider.confirm() && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _provider,
    builder: (context, _) {
      final plan = _provider.plan;
      return PopScope<Object?>(
        canPop: !_provider.saving,
        child: Scaffold(
          appBar: AppBar(title: const Text('Importar arquivo')),
          body: SafeArea(
            child: plan == null
                ? _buildFileAndPassword(context)
                : _buildSummary(context, plan),
          ),
          bottomNavigationBar: plan == null
              ? null
              : _buildSummaryActions(context, plan),
        ),
      );
    },
  );

  Widget _buildFileAndPassword(BuildContext context) {
    final busy = _provider.busy;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_provider.hasFile) ...[
            const Text('Digite a senha definida por quem exportou o arquivo.'),
            const SizedBox(height: 16),
            VetPasswordField(
              fieldKey: const Key('import-password'),
              label: 'Senha do arquivo',
              controller: _password,
              enabled: !busy,
            ),
          ] else
            const Text(
              'Escolha um arquivo .vtp exportado pelo Vet Plus. Nada é gravado '
              'antes de você conferir e confirmar.',
            ),
          if (_provider.error case final error?) ...[
            const SizedBox(height: 16),
            _ErrorText(error),
          ],
          const SizedBox(height: 24),
          if (_provider.hasFile) ...[
            VetPrimaryButton(
              key: const Key('import-open'),
              label: 'ABRIR ARQUIVO',
              loading: busy,
              onPressed: _open,
            ),
            const SizedBox(height: 12),
            VetSecondaryButton(
              key: const Key('import-pick'),
              label: 'ESCOLHER OUTRO ARQUIVO',
              onPressed: busy ? null : _pick,
            ),
          ] else
            VetPrimaryButton(
              key: const Key('import-pick'),
              label: 'ESCOLHER ARQUIVO',
              loading: busy,
              onPressed: _pick,
            ),
        ],
      ),
    );
  }

  Widget _buildSummary(BuildContext context, MergePlan plan) {
    final changes = [
      ...plan.changes.where((change) => change.conflicts.isNotEmpty),
      ...plan.changes.where((change) => change.conflicts.isEmpty),
    ];
    return CustomScrollView(
      key: const Key('import-summary'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          sliver: SliverList.list(children: _summaryHeader(context, plan)),
        ),
        SliverList.builder(
          itemCount: changes.length,
          itemBuilder: (context, index) =>
              _buildAnimalTile(context, changes[index]),
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
      ],
    );
  }

  List<Widget> _summaryHeader(BuildContext context, MergePlan plan) {
    final theme = Theme.of(context);
    final exportedAt = plan.file.exportedAt;
    return [
      Text(plan.file.farm.name, style: theme.textTheme.titleLarge),
      if (exportedAt != null) Text('Exportado em ${dayTimeText(exportedAt)}'),
      if (plan.hasNews)
        _Notice(switch (plan.target) {
          MergeTarget.newFarm =>
            'Esta fazenda será acrescentada. As outras não mudam.',
          MergeTarget.sameHerd =>
            'Esta fazenda será atualizada. As outras não mudam.',
        }, key: const Key('import-farm-target')),
      const SizedBox(height: 16),
      if (!plan.hasNews)
        Text(
          'Este arquivo não tem novidades.',
          key: const Key('import-no-news'),
          style: theme.textTheme.titleMedium,
        )
      else ...[
        _Count('Animais novos', plan.newAnimals.length, 'new'),
        _Count('Animais atualizados', plan.updatedCount, 'updated'),
        _Count('Animais com conflito', plan.conflictCount, 'conflicts'),
        _Count('Eventos acrescentados', plan.newEvents.length, 'events'),
      ],
      if (plan.breedChanges.added.isNotEmpty)
        _Notice(
          _breedsText('Raças acrescentadas', plan.breedChanges.added),
          key: const Key('import-breeds-added'),
        ),
      if (plan.breedChanges.updated.isNotEmpty)
        _Notice(
          _breedsText('Raças atualizadas', plan.breedChanges.updated),
          key: const Key('import-breeds-updated'),
        ),
      const SizedBox(height: 8),
      if (plan.file.scope case final scope?)
        _Notice(
          'Arquivo parcial${_scopeText(scope)}: leva só parte do rebanho.',
          key: const Key('import-partial'),
        ),
      if (plan.hasFutureDates)
        const _Notice(
          'O arquivo tem mudanças com data no futuro. Confira o relógio dos '
          'aparelhos: ele define qual valor aparece como mais recente.',
          key: Key('import-warning-future'),
        ),
      if (plan.repeatedEarTags.isNotEmpty)
        _Notice(
          'Mais de um animal ficará com o mesmo código de orelha: '
          '${plan.repeatedEarTags.join(', ')}.',
          key: const Key('import-warning-ear-tag'),
        ),
      if (plan.changes.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text('Conferir mudanças', style: theme.textTheme.titleMedium),
        if (plan.conflictCount > 0)
          const Text(
            'Nos conflitos, o valor mais recente já está escolhido. Toque para '
            'conferir ou trocar.',
          ),
      ],
    ];
  }

  Widget _buildAnimalTile(BuildContext context, AnimalChange change) {
    final conflicts = change.conflicts.length;
    final updates = change.diffs
        .where((diff) => diff.outcome == FieldOutcome.takeFile)
        .length;
    return ListTile(
      key: Key('import-animal-${change.id}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: Icon(conflicts > 0 ? Icons.call_split : Icons.download_outlined),
      title: Text(change.local.name),
      subtitle: Text(
        [
          if (conflicts > 0) countText(conflicts, 'conflito', 'conflitos'),
          if (updates > 0)
            countText(updates, 'campo atualizado', 'campos atualizados'),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: _provider.busy
          ? null
          : () => AppNavigation.push<void>(
              context,
              ImportAnimalScreen(change: change, provider: _provider),
            ),
    );
  }

  Widget _buildSummaryActions(BuildContext context, MergePlan plan) => Material(
    elevation: 8,
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_provider.error case final error?) ...[
              _ErrorText(error),
              const SizedBox(height: 12),
            ],
            if (_provider.saving) ...[
              const Text(
                'Gravando o rebanho. Mantenha o app aberto.',
                key: Key('import-saving'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
            ],
            if (plan.hasNews) ...[
              VetPrimaryButton(
                key: const Key('import-confirm'),
                label: 'CONFIRMAR IMPORTAÇÃO',
                loading: _provider.saving,
                onPressed: _confirm,
              ),
              const SizedBox(height: 8),
              VetSecondaryButton(
                key: const Key('import-cancel'),
                label: 'CANCELAR',
                onPressed: _provider.saving
                    ? null
                    : () => Navigator.of(context).pop(),
              ),
            ] else
              VetPrimaryButton(
                key: const Key('import-finish'),
                label: 'FECHAR',
                loading: _provider.saving,
                onPressed: _finish,
              ),
          ],
        ),
      ),
    ),
  );

  static String _scopeText(ExportScope scope) {
    final from = scope.from;
    final to = scope.to;
    final animals = scope.animalIds?.length;
    return [
      if (from != null && to != null) ' de ${dayText(from)} a ${dayText(to)}',
      if (animals != null)
        ' de ${countText(animals, 'animal escolhido', 'animais escolhidos')}',
    ].join(',');
  }
}

/// `Raças acrescentadas: A, B, C, D, E e mais 3`: até cinco nomes, em ordem
/// alfabética.
String _breedsText(String label, List<Breed> breeds) {
  final names = [for (final breed in breeds) breed.name]
    ..sort((a, b) => plainText(a).compareTo(plainText(b)));
  const shown = 5;
  final list = names.take(shown).join(', ');
  final rest = names.length - shown;
  return rest > 0 ? '$label: $list e mais $rest' : '$label: $list';
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.value, this.id);

  final String label;
  final int value;
  final String id;

  @override
  Widget build(BuildContext context) => Padding(
    key: Key('import-count-$id'),
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: MergeSemantics(
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text('$value', style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      key: const Key('import-error'),
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
