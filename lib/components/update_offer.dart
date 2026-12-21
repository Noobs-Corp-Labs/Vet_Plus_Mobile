import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/farm.dart';
import '../providers/app_update_controller.dart';
import '../repositories/herd_repository.dart';
import '../routes/app_navigation.dart';
import '../screens/herd_export_screen.dart';
import '../services/app_dependencies.dart';
import '../services/herd_services.dart';
import '../services/local_store_exception.dart';
import '../theme/vet_plus_theme.dart';

/// Pergunta se a pessoa quer a versão nova e, com a autorização do Android,
/// começa a baixar.
Future<void> showUpdateOffer(
  BuildContext context,
  AppDependencies dependencies,
) async {
  final controller = dependencies.update!;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (_) =>
        _OfferDialog(controller: controller, herd: dependencies.herd),
  );
  // A autorização vem antes do download: alguns Androids fecham o app ao
  // concedê-la, e o arquivo baixado se perderia.
  if (accepted == true &&
      context.mounted &&
      await _ensurePermission(context, controller)) {
    // O andamento aparece na faixa; ninguém espera o download aqui.
    unawaited(controller.download());
  } else {
    await controller.decline();
  }
}

Future<bool> _ensurePermission(
  BuildContext context,
  AppUpdateController controller,
) async {
  if (await controller.installer.canInstall()) return true;
  if (!context.mounted) return false;
  final allowed = await showDialog<bool>(
    context: context,
    builder: (_) => _PermissionDialog(controller: controller),
  );
  return allowed ?? false;
}

/// Oferece e instala a versão nova quando a lista de animais está à mostra.
///
/// Só nela nada se perde: formulários, importação e exportação ficam por cima
/// e adiam a pergunta e a instalação até a pessoa voltar (FR-011).
class UpdateOffer extends StatefulWidget {
  const UpdateOffer({
    required this.dependencies,
    required this.child,
    super.key,
  });

  final AppDependencies dependencies;
  final Widget child;

  @override
  State<UpdateOffer> createState() => _UpdateOfferState();
}

class _UpdateOfferState extends State<UpdateOffer> with WidgetsBindingObserver {
  late final AppUpdateController? _controller = widget.dependencies.update;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller?.addListener(_proceed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Cria a dependência da rota: ao voltar para a lista, passa por aqui.
    ModalRoute.isCurrentOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _proceed());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller?.resumed();
      _proceed();
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_proceed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _proceed() async {
    final controller = _controller;
    if (controller == null || _busy || !mounted || !_isInFront(context)) return;
    final step = switch (controller.stage) {
      UpdateStage.available => showUpdateOffer,
      UpdateStage.ready => _install,
      _ => null,
    };
    if (step == null) return;
    _busy = true;
    try {
      await step(context, widget.dependencies);
    } finally {
      _busy = false;
    }
    unawaited(_proceed());
  }

  static Future<void> _install(
    BuildContext context,
    AppDependencies dependencies,
  ) async {
    final controller = dependencies.update!;
    if (!await _ensurePermission(context, controller)) {
      return controller.decline();
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _InstallDialog(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Se a rota de [context] é a que a pessoa está vendo agora.
bool _isInFront(BuildContext context) {
  final state = WidgetsBinding.instance.lifecycleState;
  return (ModalRoute.of(context)?.isCurrent ?? true) &&
      (state == null || state == AppLifecycleState.resumed);
}

class _OfferDialog extends StatefulWidget {
  const _OfferDialog({required this.controller, required this.herd});

  final AppUpdateController controller;
  final HerdServices? herd;

  @override
  State<_OfferDialog> createState() => _OfferDialogState();
}

class _OfferDialogState extends State<_OfferDialog> {
  late final _version = widget.controller.version!;

  /// Fazendas que nunca foram exportadas.
  List<Farm> _notExported = const [];
  int _farmCount = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadFarms());
  }

  Future<void> _loadFarms() async {
    final List<FarmOverview>? farms;
    try {
      farms = await widget.herd?.repository.listOverviews();
    } on LocalStoreException {
      // Sem a resposta, só não há a sugestão; a atualização não depende dela.
      return;
    }
    if (!mounted || farms == null) return;
    final all = farms;
    setState(() {
      _farmCount = all.length;
      _notExported = [
        for (final overview in all)
          if (overview.lastExportAt == null) overview.farm,
      ];
    });
  }

  Future<void> _export(Farm farm) async {
    await AppNavigation.push<bool>(
      context,
      HerdExportScreen(services: widget.herd!, farm: farm),
    );
    await _loadFarms();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = VetPlusTokens.of(context);
    final megabytes = (_version.size / (1024 * 1024)).ceil();

    return AlertDialog(
      key: const Key('update-offer'),
      scrollable: true,
      title: Text('Versão ${_version.version} disponível'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_version.notes.isNotEmpty) ...[
            Column(
              key: const Key('update-notes'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final note in _version.notes)
                  Padding(
                    padding: EdgeInsets.only(bottom: tokens.spacingSm),
                    child: Text('• $note'),
                  ),
              ],
            ),
            SizedBox(height: tokens.spacingSm),
          ],
          Text(
            'Download de $megabytes MB.',
            key: const Key('update-size'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: tokens.spacingSm),
          const Text('Seu rebanho e seu login continuam no aparelho.'),
          if (_notExported.firstOrNull case final farm?) ...[
            SizedBox(height: tokens.spacingMd),
            Text(
              _farmCount == 1
                  ? 'Você ainda não exportou o rebanho. Uma cópia protege seus '
                        'dados se algo der errado.'
                  : 'Você ainda não exportou a fazenda ${farm.name}. Uma cópia '
                        'protege seus dados se algo der errado.',
              key: const Key('update-export-hint'),
            ),
            TextButton(
              key: const Key('update-export'),
              onPressed: () => _export(farm),
              child: const Text('EXPORTAR ANTES'),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          key: const Key('update-later'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('AGORA NÃO'),
        ),
        TextButton(
          key: const Key('update-accept'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('ATUALIZAR'),
        ),
      ],
    );
  }
}

class _PermissionDialog extends StatelessWidget {
  const _PermissionDialog({required this.controller});

  final AppUpdateController controller;

  Future<void> _open(BuildContext context) async {
    final allowed = await controller.installer.requestPermission();
    if (allowed && context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const Key('update-permission'),
    scrollable: true,
    title: const Text('Autorize a instalação'),
    content: const Text(
      'Para atualizar, o Android precisa que você autorize o Vet Plus a '
      'instalar apps. Na próxima tela, ative "Permitir desta fonte" e volte.',
    ),
    actions: [
      TextButton(
        key: const Key('update-permission-later'),
        onPressed: () => Navigator.of(context).pop(false),
        child: const Text('AGORA NÃO'),
      ),
      TextButton(
        key: const Key('update-permission-open'),
        onPressed: () => _open(context),
        child: const Text('ABRIR CONFIGURAÇÃO'),
      ),
    ],
  );
}

/// Avisa que o app vai fechar e instala em seguida.
class _InstallDialog extends StatefulWidget {
  const _InstallDialog({required this.controller});

  final AppUpdateController controller;

  @override
  State<_InstallDialog> createState() => _InstallDialogState();
}

class _InstallDialogState extends State<_InstallDialog> {
  /// Tempo para a pessoa ler o aviso.
  static const _readingTime = Duration(seconds: 3);

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_readingTime, _install);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _install() async {
    final route = ModalRoute.of(context)!;
    // Se um arquivo recebido abriu outra tela, ou a pessoa saiu do app, fica
    // para quando ela voltar à lista.
    if (_isInFront(context)) await widget.controller.install();
    if (mounted) Navigator.of(context).removeRoute(route);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = VetPlusTokens.of(context);
    return PopScope(
      canPop: false,
      child: AlertDialog(
        key: const Key('update-closing'),
        scrollable: true,
        content: Row(
          children: [
            const CircularProgressIndicator(semanticsLabel: 'Aguarde'),
            SizedBox(width: tokens.spacingLg),
            const Expanded(
              child: Text(
                'O Vet Plus vai fechar para atualizar. Abra de novo em alguns '
                'segundos.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
