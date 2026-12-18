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
  Widget build(BuildContext context) {
    final tokens = _tokensOf(context);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/main.jpg', fit: BoxFit.cover),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: FractionallySizedBox(
                    widthFactor: 0.88,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tokens.heroOverlay,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(tokens.spacingXl),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Image.asset(
                              'assets/logo_interno.png',
                              height: 96,
                              fit: BoxFit.contain,
                            ),
                            SizedBox(height: tokens.spacingLg),
                            Text(
                              'Vet Plus',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineLarge
                                  ?.copyWith(color: tokens.onHero),
                            ),
                            SizedBox(height: tokens.spacingSm),
                            Text(
                              'Gestão e acompanhamento do seu rebanho.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: tokens.onHero),
                            ),
                            SizedBox(height: tokens.spacingXl),
                            const LocalDataNotice(compact: true),
                            SizedBox(height: tokens.spacingXl),
                            _HeroButton(
                              label: 'ENTRAR',
                              onPressed: () => AppNavigation.push(
                                context,
                                LoginScreen(dependencies: dependencies),
                              ),
                            ),
                            SizedBox(height: tokens.spacingMd),
                            _HeroButton(
                              label: 'REGISTRE-SE',
                              onPressed: () => AppNavigation.push(
                                context,
                                RegistrationScreen(
                                  provider: UserRegistrationProvider(
                                    dependencies.users,
                                  ),
                                ),
                              ),
                            ),
                            if (dependencies.localProfiles != null) ...[
                              SizedBox(height: tokens.spacingMd),
                              _HeroButton(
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botão de contorno branco sobre o card do hero (mocks 01/02).
///
/// Estilo específico do hero: transparente, borda `tokens.heroBorder` e texto
/// `tokens.onHero`. Não usa [VetSecondaryButton] porque aquele é verde sobre
/// fundo claro — ver `contracts/theme-tokens.md`.
class _HeroButton extends StatelessWidget {
  const _HeroButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = _tokensOf(context);

    return SizedBox(
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: tokens.onHero,
          side: BorderSide(color: tokens.heroBorder, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusButton),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge,
        ),
        child: Text(label),
      ),
    );
  }
}

/// Tokens do app a partir do tema corrente.
///
/// `HomeScreen` é montada fora de `MyApp` em testes que usam um `MaterialApp`
/// puro (ex.: `local_profile_screen_test.dart`); nesse caso o tema não traz o
/// [VetPlusTokens]. Cai no tema do app para que a tela não dependa do host.
VetPlusTokens _tokensOf(BuildContext context) =>
    Theme.of(context).extension<VetPlusTokens>() ??
    VetPlusTheme.light.extension<VetPlusTokens>()!;
