import 'package:material_ui/material_ui.dart';

class LocalDataNotice extends StatelessWidget {
  const LocalDataNotice({this.compact = false, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        compact ? 'Dados somente neste dispositivo; sem sincronização.' : 'Dados armazenados somente neste dispositivo. Não há sincronização nem backup; ao limpar os dados do aplicativo ou desinstalá-lo, eles podem ser perdidos permanentemente.',
      ),
    ),
  );
}
