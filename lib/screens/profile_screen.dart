import 'dart:async';

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/farm_card.dart';
import 'package:vet_plus/components/farm_removal_dialogs.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/update_offer.dart';
import 'package:vet_plus/components/update_progress_bar.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/providers/app_update_controller.dart';
import 'package:vet_plus/providers/appearance_controller.dart';
import 'package:vet_plus/repositories/herd_repository.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/farm_registration_screen.dart';
import 'package:vet_plus/screens/herd_export_screen.dart';
import 'package:vet_plus/screens/herd_import_screen.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/herd_services.dart';
import 'package:vet_plus/services/local_store_exception.dart';
import 'package:vet_plus/utils/app_info.dart';
import 'package:vet_plus/utils/date_text.dart';
import 'package:vet_plus/utils/farm_names.dart';

/// Perfil do usuário (mock 12).
///
/// Mostra os dados do perfil, as fazendas do aparelho, a aparência e a versão.
/// Cada fazenda pode ser exportada ou removida (spec 012). Também importa um
/// arquivo, desfaz a última importação (spec 009) e bloqueia o app.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _submitting = false;
  String? _version;
  List<FarmOverview>? _farms;
  UndoableImport? _undoable;
  String? _farmsError;

  /// Falha da última ação sobre as fazendas.
  String? _herdError;

  /// Se a pessoa procurou atualização nesta visita ao perfil.
  bool _updateAsked = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
    unawaited(_loadFarms());
  }

  Future<void> _loadFarms() async {
    final herd = widget.dependencies.herd;
    if (herd == null) return;
    setState(() => _farmsError = null);
    try {
      final farms = await herd.repository.listOverviews();
      final undoable = await herd.repository.readUndoable();
      if (!mounted) return;
      setState(() {
        _farms = farms;
        _undoable = undoable;
      });
    } on LocalStoreException catch (exception) {
      if (mounted) setState(() => _farmsError = exception.message);
    }
  }

  Future<void> _export(HerdServices herd, Farm farm) async {
    final exported = await AppNavigation.push<bool>(
      context,
      HerdExportScreen(services: herd, farm: farm),
    );
    if (exported ?? false) {
      await _loadFarms();
    }
  }

  Future<void> _remove(HerdServices herd, FarmOverview overview) async {
    if (await confirmFarmRemoval(context, overview) && mounted) {
      await _changeFarms(
        () => herd.repository.removeFarm(overview.farm.id),
        'Fazenda removida deste aparelho.',
      );
    }
  }

  Future<void> _undoImport(HerdServices herd, UndoableImport undoable) async {
    final farm = _farms
        ?.where((overview) => overview.farm.id == undoable.farmId)
        .firstOrNull
        ?.farm
        .name;
    final when = dayTimeText(undoable.importedAt);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Desfazer a última importação?'),
        content: Text(
          undoable.addedFarm
              ? '"$farm", acrescentada em $when, sai deste aparelho.'
              : '"$farm" volta a ser como era antes da importação de $when.',
        ),
        actions: [
          TextButton(
            key: const Key('undo-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('CANCELAR'),
          ),
          TextButton(
            key: const Key('undo-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('DESFAZER'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _changeFarms(herd.repository.undoLastImport, 'Importação desfeita.');
  }

  /// Executa [change] e reabre o app a partir das fazendas que ficaram: sem
  /// nenhuma, a pessoa volta para a etapa 2 do cadastro.
  Future<void> _changeFarms(
    Future<void> Function() change,
    String message,
  ) async {
    setState(() {
      _submitting = true;
      _herdError = null;
    });
    final auth = widget.dependencies.auth;
    try {
      await change();
      await auth.loadInitial();
    } on LocalStoreException catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _herdError = error.message;
        });
      }
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    AppNavigation.resetTo(
      context,
      auth.status == SessionStatus.etapa2Pendente
          ? FarmRegistrationScreen(
              dependencies: widget.dependencies,
              userName: auth.profileName ?? '',
            )
          : AnimalListScreen(
              provider: widget.dependencies.createAnimalProvider(),
              dependencies: widget.dependencies,
            ),
    );
  }

  Future<void> _loadVersion() async {
    String? version;
    try {
      version = await appVersion();
    } catch (_) {
      // Falha ao ler a versão não impede o uso do perfil: a linha é omitida.
      version = null;
    }
    if (!mounted) return;
    setState(() => _version = version);
  }

  Future<void> _block() async {
    setState(() => _submitting = true);
    final auth = widget.dependencies.auth;
    try {
      await auth.block();
    } catch (_) {
      if (mounted) setState(() => _submitting = false);
      return;
    }
    if (!mounted) return;
    AppNavigation.resetTo(
      context,
      HomeScreen(
        dependencies: widget.dependencies,
        status: SessionStatus.bloqueado,
        profileName: auth.profileName,
        farmName: farmsText(auth.farms),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = widget.dependencies.auth;
    final theme = Theme.of(context);
    final createdAt = auth.accountCreatedAt;
    final version = _version;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const LocalDataNotice(),
            const SizedBox(height: 24),
            Text(auth.profileName ?? '', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(auth.email ?? '', style: theme.textTheme.bodyMedium),
            if (createdAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Conta criada em '
                '${DateFormat('dd/MM/yyyy', 'pt_BR').format(createdAt)}',
                key: const Key('profile-created-at'),
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 24),
            if (widget.dependencies.herd case final herd?) ...[
              _buildFarms(context, herd),
              const SizedBox(height: 24),
            ],
            ListenableBuilder(
              listenable: widget.dependencies.appearance,
              builder: (context, _) =>
                  _buildAppearance(context, widget.dependencies.appearance),
            ),
            if (version != null) ...[
              const SizedBox(height: 24),
              Text(
                'Versão $version',
                key: const Key('profile-version'),
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (widget.dependencies.update case final update?)
              ListenableBuilder(
                listenable: update,
                builder: (context, _) => _buildUpdate(context, update),
              ),
            const SizedBox(height: 32),
            VetSecondaryButton(
              label: 'BLOQUEAR APP',
              key: const Key('profile-block-app'),
              onPressed: _submitting ? null : _block,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppearance(
    BuildContext context,
    AppearanceController appearance,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Aparência', style: Theme.of(context).textTheme.titleMedium),
      RadioGroup<ThemeMode>(
        key: const Key('profile-theme'),
        groupValue: appearance.mode,
        onChanged: (mode) => unawaited(appearance.choose(mode!)),
        child: const Column(
          children: [
            RadioListTile<ThemeMode>(
              key: Key('profile-theme-system'),
              contentPadding: EdgeInsets.zero,
              value: ThemeMode.system,
              title: Text('Sistema'),
              subtitle: Text('Segue o tema do celular'),
            ),
            RadioListTile<ThemeMode>(
              key: Key('profile-theme-light'),
              contentPadding: EdgeInsets.zero,
              value: ThemeMode.light,
              title: Text('Claro'),
            ),
            RadioListTile<ThemeMode>(
              key: Key('profile-theme-dark'),
              contentPadding: EdgeInsets.zero,
              value: ThemeMode.dark,
              title: Text('Escuro'),
            ),
          ],
        ),
      ),
      if (appearance.saveFailed)
        Semantics(
          liveRegion: true,
          child: Text(
            'Não foi possível salvar a aparência. Tente de novo.',
            key: const Key('profile-theme-error'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
    ],
  );

  Future<void> _checkUpdate(AppUpdateController update) async {
    setState(() => _updateAsked = true);
    await update.check(asked: true);
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    if (update.stage == UpdateStage.available) {
      await showUpdateOffer(context, widget.dependencies);
    }
  }

  Widget _buildUpdate(BuildContext context, AppUpdateController update) {
    if (update.isUpdating || update.stage == UpdateStage.failed) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: UpdateProgressBar(controller: update),
      );
    }
    // Sem o pedido da pessoa, a procura feita ao abrir o app é silenciosa.
    final stage = _updateAsked ? update.stage : UpdateStage.idle;
    final checking = stage == UpdateStage.checking;
    final status = switch (stage) {
      UpdateStage.upToDate => 'Você já tem a versão mais nova.',
      UpdateStage.checkFailed =>
        'Não foi possível procurar agora. Confira a internet e tente de novo.',
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        VetSecondaryButton(
          key: const Key('profile-check-update'),
          label: checking ? 'PROCURANDO…' : 'PROCURAR ATUALIZAÇÃO',
          onPressed: checking || _submitting
              ? null
              : () => _checkUpdate(update),
        ),
        if (status != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              status,
              key: const Key('profile-update-status'),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFarms(BuildContext context, HerdServices herd) {
    final theme = Theme.of(context);
    return Column(
      key: const Key('profile-farms'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Fazendas', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        if (_farmsError case final error?) ...[
          Text(
            error,
            key: const Key('profile-farms-error'),
            style: TextStyle(color: theme.colorScheme.error),
          ),
          TextButton(
            key: const Key('profile-farms-retry'),
            onPressed: () => unawaited(_loadFarms()),
            child: const Text('TENTAR NOVAMENTE'),
          ),
        ] else if (_farms case final farms?)
          for (final overview in farms)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FarmCard(
                key: Key('farm-card-${overview.farm.id}'),
                overview: overview,
                onExport: _submitting
                    ? null
                    : () => _export(herd, overview.farm),
                onRemove: _submitting ? null : () => _remove(herd, overview),
              ),
            )
        else
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(
              semanticsLabel: 'Carregando as fazendas',
            ),
          ),
        if (_herdError case final error?) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              key: const Key('profile-herd-error'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
          const SizedBox(height: 12),
        ],
        VetSecondaryButton(
          key: const Key('profile-add-farm'),
          label: 'CADASTRAR OUTRA FAZENDA',
          onPressed: _submitting
              ? null
              : () {
                  widget.dependencies.auth.clearError();
                  AppNavigation.push<void>(
                    context,
                    FarmRegistrationScreen(
                      dependencies: widget.dependencies,
                      userName: widget.dependencies.auth.profileName ?? '',
                      additional: true,
                    ),
                  );
                },
        ),
        const SizedBox(height: 12),
        VetSecondaryButton(
          key: const Key('profile-import'),
          label: 'IMPORTAR ARQUIVO',
          onPressed: _submitting
              ? null
              : () => AppNavigation.push<void>(
                  context,
                  HerdImportScreen(
                    dependencies: widget.dependencies,
                    services: herd,
                  ),
                ),
        ),
        if (_undoable case final undoable?) ...[
          const SizedBox(height: 4),
          TextButton(
            key: const Key('profile-undo-import'),
            onPressed: _submitting ? null : () => _undoImport(herd, undoable),
            child: const Text('DESFAZER ÚLTIMA IMPORTAÇÃO'),
          ),
        ],
      ],
    );
  }
}
