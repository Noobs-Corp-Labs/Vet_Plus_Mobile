import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/providers/user_registration_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/local_profile_screen.dart';
import 'package:vet_plus/screens/login_screen.dart';
import 'package:vet_plus/screens/registration_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) => Scaffold(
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
                Text(
                  'Vet Plus',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Gestão e acompanhamento do seu rebanho.',
                  textAlign: TextAlign.center,
                ),
                const LocalDataNotice(),
                const SizedBox(height: 32),
                _HomeAction(
                  label: 'ENTRAR',
                  onPressed: () => AppNavigation.push(
                    context,
                    LoginScreen(dependencies: dependencies),
                  ),
                ),
                const SizedBox(height: 12),
                _HomeAction(
                  label: 'REGISTRE-SE',
                  onPressed: () => AppNavigation.push(
                    context,
                    RegistrationScreen(
                      provider: UserRegistrationProvider(dependencies.users),
                    ),
                  ),
                ),
                if (dependencies.localProfiles != null) ...[
                  const SizedBox(height: 12),
                  _HomeAction(
                    label: 'PERFIL LOCAL',
                    onPressed: () => AppNavigation.push(
                      context,
                      LocalProfileScreen(
                        repository: dependencies.localProfiles!,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _HomeAction extends StatelessWidget {
  const _HomeAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: VetPlusTheme.seedColor,
      ),
      child: Text(label),
    ),
  );
}
