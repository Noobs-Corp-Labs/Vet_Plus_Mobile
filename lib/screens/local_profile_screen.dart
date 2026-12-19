import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';

/// Perfil local do usuário (mock 12).
///
/// Mostra os dados do perfil gravado no aparelho — nome, email, fazenda e
/// descrição — e oferece a ação "BLOQUEAR APP", que encerra a sessão e volta
/// para a tela de retorno (mock 02).
///
/// Os dados vêm do [SessionController] já carregado em [AppDependencies]; a
/// tela não faz leitura assíncrona, então não há estados de carregamento,
/// erro ou vazio a representar.
class LocalProfileScreen extends StatefulWidget {
  const LocalProfileScreen({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<LocalProfileScreen> createState() => _LocalProfileScreenState();
}

class _LocalProfileScreenState extends State<LocalProfileScreen> {
  bool _submitting = false;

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
    AppNavigation.pushReplacement(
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

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LocalDataNotice(),
              const SizedBox(height: 24),
              Text(auth.profileName ?? '', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(auth.email ?? '', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 24),
              Text(auth.farmName ?? '', style: theme.textTheme.titleMedium),
              if (farmDescription != null && farmDescription.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(farmDescription, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 32),
              VetSecondaryButton(
                label: 'BLOQUEAR APP',
                key: const Key('profile-block-app'),
                onPressed: _submitting ? null : _block,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
