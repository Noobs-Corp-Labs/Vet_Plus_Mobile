import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../providers/app_update_controller.dart';
import '../services/app_update/app_update.dart';
import '../theme/vet_plus_theme.dart';

/// Faixa com o andamento da atualização, na lista de animais e no perfil.
///
/// Não ocupa espaço quando não há download nem erro.
class UpdateProgressBar extends StatelessWidget {
  const UpdateProgressBar({required this.controller, super.key});

  final AppUpdateController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => switch (controller.stage) {
      UpdateStage.downloading => _buildDownload(context),
      UpdateStage.ready || UpdateStage.installing => _Strip(
        key: const Key('update-ready'),
        children: [
          Text(
            'Versão ${controller.version!.version} baixada. Ela é instalada '
            'quando você volta à lista de animais.',
          ),
        ],
      ),
      UpdateStage.failed => _buildError(context),
      _ => const SizedBox.shrink(),
    },
  );

  Widget _buildDownload(BuildContext context) {
    final tokens = Theme.of(context).extension<VetPlusTokens>()!;
    return _Strip(
      key: const Key('update-progress'),
      children: [
        Text(
          'Baixando a versão ${controller.version!.version}: '
          '${controller.progress}%',
        ),
        SizedBox(height: tokens.spacingSm),
        // O texto acima já informa o andamento ao leitor de tela.
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: controller.progress / 100,
            color: tokens.secondaryAction,
            backgroundColor: tokens.fieldBorderSubtle,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const Key('update-cancel'),
            onPressed: () => unawaited(controller.decline()),
            child: const Text('CANCELAR'),
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context) => _Strip(
    key: const Key('update-error'),
    children: [
      Semantics(
        liveRegion: true,
        child: Text(
          _errorText,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: Wrap(
          alignment: WrapAlignment.end,
          children: [
            TextButton(
              key: const Key('update-dismiss'),
              onPressed: () => unawaited(controller.decline()),
              child: const Text('AGORA NÃO'),
            ),
            TextButton(
              key: const Key('update-retry'),
              onPressed: () => unawaited(controller.retry()),
              child: const Text('TENTAR DE NOVO'),
            ),
          ],
        ),
      ),
    ],
  );

  String get _errorText => switch (controller.error) {
    UpdateError.network =>
      'O download parou. Confira a internet e tente de novo.',
    UpdateError.corrupt =>
      'O arquivo baixado não é o oficial ou está incompleto. Nada foi '
          'instalado.',
    UpdateError.noSpace => 'Falta espaço no aparelho para atualizar.',
    _ =>
      'A atualização não foi instalada. Você continua na versão '
          '${controller.installed}.',
  };
}

class _Strip extends StatelessWidget {
  const _Strip({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<VetPlusTokens>()!;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: tokens.fieldBorderSubtle)),
      ),
      padding: EdgeInsets.fromLTRB(
        tokens.spacingMd,
        tokens.spacingMd,
        tokens.spacingMd,
        tokens.spacingSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}
