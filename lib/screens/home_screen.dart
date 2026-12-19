import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/vet_primary_button.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/routes/app_navigation.dart';
import 'package:vet_plus/screens/login_screen.dart';
import 'package:vet_plus/screens/registration_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/incoming_herd_file.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.dependencies,
    required this.status,
    this.profileName,
    this.farmName,
    super.key,
  });

  final AppDependencies dependencies;
  final SessionStatus status;
  final String? profileName;
  final String? farmName;

  @override
  Widget build(BuildContext context) {
    // Roteamento de `etapa2Pendente`, `autenticado` e do estado derivado de
    // migração é feito no `main.dart` (ver T023). Aqui só existem dois layouts:
    // `semUsuario` e `bloqueado`. Qualquer outro valor cai no layout de
    // primeira abertura como fallback defensivo, para que a tela nunca renderize
    // vazia caso o roteamento mude.
    final isBlocked = status == SessionStatus.bloqueado;

    return _StatusScaffold(
      incoming: dependencies.herd?.incoming,
      incomingText: isBlocked
          ? 'Entre para abrir o arquivo recebido.'
          : 'Cadastre-se para abrir o arquivo recebido.',
      child: isBlocked
          ? _BlockedContent(
              dependencies: dependencies,
              profileName: profileName,
              farmName: farmName,
            )
          : _FirstOpenContent(dependencies: dependencies),
    );
  }
}

/// Fundo `assets/main.jpg` + card do hero, comum aos dois layouts.
class _StatusScaffold extends StatelessWidget {
  const _StatusScaffold({
    required this.incoming,
    required this.incomingText,
    required this.child,
  });

  /// Arquivo tocado em outro app, à espera do login ou do cadastro.
  final IncomingHerdFile? incoming;
  final String incomingText;
  final Widget child;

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
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: ColoredBox(
                          color: tokens.heroOverlay,
                          child: Padding(
                            padding: EdgeInsets.all(tokens.spacingXl),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Image.asset(
                                  'assets/vetplusicon_white.png',
                                  height: 96,
                                  fit: BoxFit.contain,
                                  semanticLabel: 'Vet Plus',
                                ),
                                SizedBox(height: tokens.spacingLg),
                                Text(
                                  'Gestão e acompanhamento do seu rebanho.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: tokens.onHero),
                                ),
                                SizedBox(height: tokens.spacingXl),
                                if (incoming case final incoming?)
                                  _IncomingFileHint(incoming, incomingText),
                                child,
                              ],
                            ),
                          ),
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

class _IncomingFileHint extends StatelessWidget {
  const _IncomingFileHint(this.incoming, this.text);

  final IncomingHerdFile incoming;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = _tokensOf(context);
    return ListenableBuilder(
      listenable: incoming,
      builder: (context, _) => incoming.isWaiting
          ? Padding(
              padding: EdgeInsets.only(bottom: tokens.spacingMd),
              child: Text(
                text,
                key: const Key('home-incoming-file'),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: tokens.onHero),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

/// Layout de primeira abertura (mock 01): sem usuário cadastrado no aparelho.
class _FirstOpenContent extends StatelessWidget {
  const _FirstOpenContent({required this.dependencies});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final tokens = _tokensOf(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VetPrimaryButton(
          label: 'CADASTRAR',
          key: const Key('home-cadastrar'),
          onPressed: () => AppNavigation.push(
            context,
            RegistrationScreen(dependencies: dependencies),
          ),
        ),
        SizedBox(height: tokens.spacingLg),
        const _LocalDataCaption(),
      ],
    );
  }
}

/// Layout de retorno (mock 02): usuário cadastrado com a sessão bloqueada.
class _BlockedContent extends StatelessWidget {
  const _BlockedContent({
    required this.dependencies,
    this.profileName,
    this.farmName,
  });

  final AppDependencies dependencies;
  final String? profileName;
  final String? farmName;

  @override
  Widget build(BuildContext context) {
    final tokens = _tokensOf(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Olá, ${profileName ?? ''}',
          key: const Key('home-greeting'),
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(color: tokens.onHero),
        ),
        SizedBox(height: tokens.spacingXs),
        Text(
          farmName ?? '',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: tokens.onHero),
        ),
        SizedBox(height: tokens.spacingXl),
        VetPrimaryButton(
          label: 'ENTRAR',
          key: const Key('home-enter'),
          onPressed: () {
            dependencies.auth.clearError();
            AppNavigation.push(
              context,
              LoginScreen(dependencies: dependencies),
            );
          },
        ),
        SizedBox(height: tokens.spacingLg),
        const _LocalDataCaption(),
      ],
    );
  }
}

/// Frase curta sobre os dados locais (mocks 01 e 02).
class _LocalDataCaption extends StatelessWidget {
  const _LocalDataCaption();

  @override
  Widget build(BuildContext context) => Text(
    'Seus dados ficam somente neste aparelho.',
    key: const Key('home-local-data'),
    textAlign: TextAlign.center,
    style: Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: _tokensOf(context).onHero),
  );
}

/// Tokens do app a partir do tema corrente.
///
/// `HomeScreen` é montada fora de `MyApp` em testes que usam um `MaterialApp`
/// puro (ex.: `local_profile_screen_test.dart`); nesse caso o tema não traz o
/// [VetPlusTokens]. Cai no tema do app para que a tela não dependa do host.
VetPlusTokens _tokensOf(BuildContext context) =>
    Theme.of(context).extension<VetPlusTokens>() ??
    VetPlusTheme.light.extension<VetPlusTokens>()!;
