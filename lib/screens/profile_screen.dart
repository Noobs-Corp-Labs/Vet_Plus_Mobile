import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/utils/app_info.dart';

/// Perfil do usuário (mock 12).
///
/// Mostra os dados do perfil gravado no aparelho — nome, email, data de
/// criação da conta, fazenda (nome e descrição), aviso de dados locais e a
/// versão do app — e oferece a ação "BLOQUEAR APP", que encerra a sessão e
/// volta para a tela de retorno (mock 02).
///
/// O perfil vem do [SessionController] já carregado em [AppDependencies] e não
/// há leitura assíncrona de dados. A única informação carregada de forma
/// assíncrona é a versão do app ([appVersion]), exibida quando disponível.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _submitting = false;
  String? _version;

  @override
  void initState() {
    super.initState();
    _loadVersion();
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
            if (version != null) ...[
              const SizedBox(height: 24),
              Text(
                'Versão $version',
                key: const Key('profile-version'),
                style: theme.textTheme.bodySmall,
              ),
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
    );
  }
}
