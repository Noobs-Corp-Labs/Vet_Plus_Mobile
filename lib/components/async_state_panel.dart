import 'package:material_ui/material_ui.dart';

import '../theme/vet_plus_theme.dart';
import 'vet_primary_button.dart';
import 'vet_secondary_button.dart';

/// Estado de leitura apresentado por [AsyncStatePanel].
enum AsyncStatePanelState { loading, empty, error, skeleton }

/// Painel de estados de leitura: carregando, esqueleto, vazio e erro.
///
/// Contrato: `specs/004-mobile-visual-foundation/contracts/ui-components.md` §9.
///
/// Retrocompatibilidade: os usos anteriores (apenas `state`/`message`/`onRetry`)
/// continuam válidos. `skeleton`, `emptyTitle`, `emptyActionLabel` e
/// `onEmptyAction` são opcionais e têm defaults neutros.
///
/// Sem animação (FR-014): o esqueleto é estático.
class AsyncStatePanel extends StatelessWidget {
  const AsyncStatePanel({
    required this.state,
    this.message,
    this.onRetry,
    this.emptyTitle = 'Nenhum item encontrado.',
    this.emptyActionLabel,
    this.onEmptyAction,
    this.skeletonCount = 2,
    super.key,
  });

  final AsyncStatePanelState state;
  final String? message;
  final VoidCallback? onRetry;
  final String emptyTitle;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  /// Quantidade de cards do estado [AsyncStatePanelState.skeleton].
  final int skeletonCount;

  @override
  Widget build(BuildContext context) {
    final content = switch (state) {
      AsyncStatePanelState.loading => _buildLoading(context),
      AsyncStatePanelState.skeleton => _buildSkeleton(context),
      AsyncStatePanelState.empty => _buildEmpty(context),
      AsyncStatePanelState.error => _buildError(context),
    };

    // Os botões compartilhados (VetPrimaryButton/VetSecondaryButton) exigem
    // `VetPlusTokens` no tema corrente. Telas montadas sem o tema do app
    // (ex.: testes que só usam MaterialApp) quebrariam com `!`. Injeta os
    // tokens localmente quando o host não os fornece.
    return _withTokens(
      context,
      Center(
        // Rola quando a área fica baixa (ex.: teclado aberto).
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: content,
        ),
      ),
    );
  }

  Widget _buildLoading(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const CircularProgressIndicator(),
      if (message != null) ...[
        const SizedBox(height: 12),
        Text(message!, textAlign: TextAlign.center),
      ],
    ],
  );

  Widget _buildSkeleton(BuildContext context) {
    final tokens = _tokensOf(context);

    return Column(
      key: const Key('async-state-skeleton'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < skeletonCount; i++)
          Padding(
            key: Key('async-state-skeleton-$i'),
            padding: EdgeInsets.only(bottom: i == skeletonCount - 1 ? 0 : 12),
            child: _SkeletonCard(tokens: tokens),
          ),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final tokens = _tokensOf(context);
    final textTheme = Theme.of(context).textTheme;
    final hasAction = emptyActionLabel != null && onEmptyAction != null;

    return Column(
      key: const Key('async-state-empty'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: tokens.emptyCircle,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.inventory_2_outlined,
            color: tokens.emptyIcon,
            size: 40,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          emptyTitle,
          style: textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          message ?? 'Cadastre o primeiro item para começar.',
          style: textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        if (hasAction) ...[
          const SizedBox(height: 24),
          // A Key fica no KeyedSubtree, não no botão: os botões repassam a
          // `key` ao widget Material interno, o que duplicaria o finder.
          KeyedSubtree(
            key: const Key('async-state-empty-action'),
            child: VetPrimaryButton(
              label: emptyActionLabel!,
              onPressed: onEmptyAction,
              icon: Icons.add,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildError(BuildContext context) {
    final tokens = _tokensOf(context);
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Container(
      key: const Key('async-state-error'),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.errorCardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              // Cor do mock 07: não há token equivalente no tema.
              color: Color(0xFFFBE4E1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.error_outline, color: tokens.errorIcon, size: 40),
          ),
          const SizedBox(height: 16),
          Text(
            'Não foi possível carregar',
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message ?? 'Houve um problema ao ler os dados salvos neste aparelho.',
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 24),
            KeyedSubtree(
              key: const Key('async-state-retry'),
              child: VetSecondaryButton(
                label: 'Tentar novamente',
                onPressed: onRetry,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Card estático de esqueleto: avatar + 2 linhas + painel à direita (mock 07).
class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.tokens});

  final VetPlusTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(tokens.radiusCard),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: tokens.skeletonBase,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          SizedBox(width: tokens.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: tokens.skeletonBone,
                    borderRadius: BorderRadius.circular(tokens.spacingXs),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 8,
                  width: 120,
                  decoration: BoxDecoration(
                    color: tokens.skeletonBone,
                    borderRadius: BorderRadius.circular(tokens.spacingXs),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: tokens.spacingMd),
          // Painel da direita do card (mock 07). Largura fixa: o card pode ser
          // montado sob largura não limitada (Center/Column), e uma fração
          // exigiria constraints definidas — quebraria o layout.
          Container(
            width: 72,
            height: 48,
            decoration: BoxDecoration(
              color: tokens.skeletonPanel,
              borderRadius: BorderRadius.circular(tokens.radiusAvatar),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tokens do tema corrente, com fallback para o tema do app quando o host
/// monta o widget sem [VetPlusTokens] (mesmo padrão de `status_chip.dart`).
VetPlusTokens _tokensOf(BuildContext context) =>
    Theme.of(context).extension<VetPlusTokens>() ??
    VetPlusTheme.light.extension<VetPlusTokens>()!;

/// Garante que [VetPlusTokens] esteja disponível para os descendentes.
///
/// Se o tema corrente já os expõe, devolve [child] sem envolver (nenhum
/// rebuild extra). Caso contrário, usa o tema do app como fonte dos tokens.
Widget _withTokens(BuildContext context, Widget child) {
  final theme = Theme.of(context);
  if (theme.extension<VetPlusTokens>() != null) {
    return child;
  }
  return Theme(
    data: theme.copyWith(
      extensions: VetPlusTheme.light.extensions.values,
    ),
    child: child,
  );
}
