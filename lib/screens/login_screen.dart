import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/components/vet_password_field.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/recovery_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';

/// Tela de acesso por senha (mock 05).
///
/// Contrato: `specs/005-local-user-auth/contracts/ui-keys.md` (keys
/// `login-password`, `login-submit`, `login-forgot`, `login-error`) e
/// `contracts/local-auth.md` §1 (`SessionController.login`).
class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _passwordController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    setState(() => _submitting = true);

    final auth = widget.dependencies.auth;
    final isValid = await auth.login(_passwordController.text);

    if (!mounted) {
      return;
    }

    if (isValid) {
      setState(() => _submitting = false);
      AppNavigation.pushReplacement(
        context,
        AnimalListScreen(
          provider: AnimalProvider(
            animals: widget.dependencies.animals,
            breeds: widget.dependencies.breeds,
          ),
          dependencies: widget.dependencies,
        ),
      );
      return;
    }

    _passwordController.clear();
    setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.dependencies.auth,
      builder: (context, _) {
        final errorMessage = widget.dependencies.auth.errorMessage;

        return Scaffold(
          appBar: AppBar(title: const Text('Acesso')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const LocalDataNotice(),
                      const SizedBox(height: 24),
                      VetPasswordField(
                        fieldKey: const Key('login-password'),
                        label: 'Senha',
                        controller: _passwordController,
                        enabled: !_submitting,
                      ),
                      if (errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          errorMessage,
                          key: const Key('login-error'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      VetPrimaryButton(
                        label: 'ENTRAR',
                        key: const Key('login-submit'),
                        onPressed: _submitting ? null : _submit,
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        key: const Key('login-forgot'),
                        onPressed: _submitting
                            ? null
                            : () => AppNavigation.push(
                                context,
                                RecoveryScreen(
                                  dependencies: widget.dependencies,
                                ),
                              ),
                        child: const Text('Esqueci minha senha'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
