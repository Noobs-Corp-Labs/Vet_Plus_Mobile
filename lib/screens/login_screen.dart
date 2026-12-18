import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/components/vet_secondary_button.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) => Scaffold(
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
                Text(
                  'Acesso demonstrativo',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Este fluxo não valida credenciais nem cria uma sessão.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                VetPrimaryButton(
                  label: 'CONTINUAR',
                  onPressed: () => AppNavigation.push(
                    context,
                    AnimalListScreen(
                      provider: AnimalProvider(
                        animals: dependencies.animals,
                        breeds: dependencies.breeds,
                      ),
                      dependencies: dependencies,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                VetSecondaryButton(
                  label: 'CANCELAR',
                  onPressed: () => AppNavigation.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
