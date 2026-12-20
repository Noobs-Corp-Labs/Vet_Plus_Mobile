import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/repositories/local_reference_data_seeder.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/define_password_screen.dart';
import 'package:vet_plus/screens/farm_registration_screen.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/local_store_exception.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    final firestore = FirebaseFirestore.instance;
    // Para o Firestore, tudo que é gravado aqui está pendente de envio. Sem um
    // servidor no endereço, o rebanho não sai do aparelho nem se a rede dele
    // for ligada por engano (spec 010, research D8).
    firestore.settings = const Settings(
      host: '127.0.0.1:9',
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    await firestore.disableNetwork();
    await LocalReferenceDataSeeder(firestore).seedIfMissing();
    final dependencies = AppDependencies.fromFirestore(firestore);
    await dependencies.auth.loadInitial();
    await dependencies.herd?.incoming.start();
    runApp(MyApp(dependencies: dependencies));
    // Ninguém espera: a primeira tela não depende da internet.
    unawaited(dependencies.update?.check());
  } on FirebaseException catch (error) {
    runApp(
      _StartupErrorApp(
        message: error.message ?? 'Falha ao iniciar o armazenamento local.',
      ),
    );
  } on LocalStoreException catch (error) {
    runApp(_StartupErrorApp(message: error.message));
  } on FormatException catch (error) {
    runApp(_StartupErrorApp(message: error.message));
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vet Plus',
      theme: VetPlusTheme.light,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pt', 'BR')],
      locale: const Locale('pt', 'BR'),
      home: _initialScreen(dependencies),
    );
  }

  /// Decide apenas a tela inicial a partir do estado carregado no startup.
  ///
  /// Decisões posteriores (login, bloqueio, cadastro) são tratadas pelas
  /// próprias telas via navegação. FR-016: reabertura com sessão ativa cai
  /// direto na lista de animais.
  Widget _initialScreen(AppDependencies dependencies) {
    final auth = dependencies.auth;
    if (auth.needsPasswordMigration) {
      return DefinePasswordScreen(dependencies: dependencies);
    }
    switch (auth.status) {
      case SessionStatus.etapa2Pendente:
        return FarmRegistrationScreen(
          dependencies: dependencies,
          userName: auth.profileName ?? '',
        );
      case SessionStatus.autenticado:
        return AnimalListScreen(
          provider: AnimalProvider(
            animals: dependencies.animals,
            breeds: dependencies.breeds,
          ),
          dependencies: dependencies,
        );
      case SessionStatus.semUsuario:
      case SessionStatus.bloqueado:
        return HomeScreen(
          dependencies: dependencies,
          status: auth.status,
          profileName: auth.profileName,
          farmName: auth.farmName,
        );
    }
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: SafeArea(child: Center(child: Text(message))),
    ),
  );
}
