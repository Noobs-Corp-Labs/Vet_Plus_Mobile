import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/herd_import_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';

/// Abre a importação quando chega um arquivo tocado em outro app.
///
/// Envolve a tela raiz de quem já entrou e a etapa da fazenda. Nas telas de
/// login e de cadastro do usuário o arquivo fica esperando (FR-026 da spec 009).
class IncomingFileOpener extends StatefulWidget {
  const IncomingFileOpener({
    required this.dependencies,
    required this.child,
    super.key,
  });

  final AppDependencies dependencies;
  final Widget child;

  @override
  State<IncomingFileOpener> createState() => _IncomingFileOpenerState();
}

class _IncomingFileOpenerState extends State<IncomingFileOpener> {
  late final _herd = widget.dependencies.herd;

  @override
  void initState() {
    super.initState();
    _herd?.incoming.addListener(_open);
    // A rota desta tela ainda está sendo montada.
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    _herd?.incoming.removeListener(_open);
    super.dispose();
  }

  void _open() {
    final herd = _herd;
    final path = mounted ? herd?.incoming.take() : null;
    if (herd != null && path != null) {
      AppNavigation.push<void>(
        context,
        HerdImportScreen(
          dependencies: widget.dependencies,
          services: herd,
          receivedPath: path,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
