import 'package:material_ui/material_ui.dart';

enum AsyncStatePanelState { loading, empty, error }

class AsyncStatePanel extends StatelessWidget {
  const AsyncStatePanel({
    required this.state,
    this.message,
    this.onRetry,
    super.key,
  });

  final AsyncStatePanelState state;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final content = switch (state) {
      AsyncStatePanelState.loading => _buildLoading(),
      AsyncStatePanelState.empty => _buildMessage(
        icon: Icons.inbox_outlined,
        text: message ?? 'Nenhum item encontrado.',
      ),
      AsyncStatePanelState.error => _buildError(context),
    };

    return Center(
      child: Padding(padding: const EdgeInsets.all(24), child: content),
    );
  }

  Widget _buildLoading() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const CircularProgressIndicator(),
      if (message != null) ...[const SizedBox(height: 12), Text(message!)],
    ],
  );

  Widget _buildError(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
      const SizedBox(height: 8),
      Text(message ?? 'Não foi possível carregar os dados.'),
      if (onRetry != null) ...[
        const SizedBox(height: 12),
        TextButton(onPressed: onRetry, child: const Text('Tentar novamente')),
      ],
    ],
  );

  Widget _buildMessage({required IconData icon, required String text}) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon), const SizedBox(height: 8), Text(text)],
      );
}
