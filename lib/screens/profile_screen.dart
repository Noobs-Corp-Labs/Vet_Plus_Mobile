import 'dart:async';

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/update_offer.dart';
import 'package:vet_plus/components/update_progress_bar.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/providers/animal_provider.dart';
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

/// Perfil do usuário (mock 12).
///
/// Mostra os dados do perfil gravado no aparelho — nome, email, data de
/// criação da conta, fazenda (nome e descrição), aviso de dados locais e a
/// versão do app — e oferece a escolha do tema (spec 011), exportar e importar o rebanho, desfazer a última
/// importação (spec 009) e "BLOQUEAR APP", que encerra a sessão e volta para a
/// tela de retorno (mock 02).
///
/// O perfil vem do [SessionController] já carregado em [AppDependencies]. A
/// versão do app e a situação do rebanho aparecem quando terminam de carregar.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _submitting = false;
  String? _version;
  HerdSyncStatus? _herdStatus;
  String? _herdError;

  /// Se a pessoa procurou atualização nesta visita ao perfil.
  bool _updateAsked = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
    unawaited(_loadHerdStatus());
  }

  Future<void> _loadHerdStatus() async {
    final herd = widget.dependencies.herd;
    if (herd == null) return;
    HerdSyncStatus? status;
    String? error;
    try {
      status = await herd.repository.readStatus();
    } on LocalStoreException catch (exception) {
      error = exception.message;
    }
    if (!mounted) return;
    setState(() {
      _herdStatus = status;
      _herdError = error;
    });
  }

  Future<void> _export(HerdServices herd) async {
    final exported = await AppNavigation.push<bool>(
      context,
      HerdExportScreen(services: herd),
    );
    if (exported ?? false) {
      await _loadHerdStatus();
    }
  }

  Future<void> _undoImport(HerdServices herd, DateTime importedAt) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Desfazer a última importação?'),
        content: Text(
          'O rebanho volta a ser como era antes da importação de '
          '${dayTimeText(importedAt)}.',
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
    setState(() {
      _submitting = true;
      _herdError = null;
    });
    final auth = widget.dependencies.auth;
    try {
      await herd.repository.undoLastImport();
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Importação desfeita.')),
    );
    // A importação pode ter trazido a própria fazenda: sem ela, a pessoa volta
    // para a etapa 2 do cadastro.
    AppNavigation.resetTo(
      context,
      auth.status == SessionStatus.etapa2Pendente
          ? FarmRegistrationScreen(
              dependencies: widget.dependencies,
              userName: auth.profileName ?? '',
            )
          : AnimalListScreen(
              provider: AnimalProvider(
                animals: widget.dependencies.animals,
                breeds: widget.dependencies.breeds,
              ),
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
        farmName: auth.farmName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = widget.dependencies.auth;
    final theme = Theme.of(context);
    final farmDescription = auth.farmDescription;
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
            Text(auth.farmName ?? '', style: theme.textTheme.titleMedium),
            if (farmDescription != null && farmDescription.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(farmDescription, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 24),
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
            if (widget.dependencies.herd case final herd?)
              ..._buildHerdActions(context, herd),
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

  List<Widget> _buildHerdActions(BuildContext context, HerdServices herd) {
    final theme = Theme.of(context);
    final status = _herdStatus;
    final lastExport = status?.lastExportAt;
    return [
      if (status != null) ...[
        Text(
          lastExport == null
              ? 'Nunca exportado'
              : 'Última exportação em ${dayText(lastExport)}',
          key: const Key('profile-last-export'),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
      ],
      if (_herdError case final error?) ...[
        Text(
          error,
          key: const Key('profile-herd-error'),
          style: TextStyle(color: theme.colorScheme.error),
        ),
        const SizedBox(height: 8),
      ],
      VetPrimaryButton(
        key: const Key('profile-export'),
        label: 'EXPORTAR REBANHO',
        onPressed: _submitting ? null : () => _export(herd),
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
      if (status?.undoableImportAt case final importedAt?) ...[
        const SizedBox(height: 4),
        TextButton(
          key: const Key('profile-undo-import'),
          onPressed: _submitting ? null : () => _undoImport(herd, importedAt),
          child: const Text('DESFAZER ÚLTIMA IMPORTAÇÃO'),
        ),
      ],
      const SizedBox(height: 24),
    ];
  }
}
