import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/breed_catalog.dart';
import 'package:vet_plus/repositories/breed_catalog_store.dart';
import 'package:vet_plus/repositories/farm_sync_migration.dart';
import 'package:vet_plus/repositories/local_reference_data_seeder.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/define_password_screen.dart';
import 'package:vet_plus/screens/farm_registration_screen.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/local_store_exception.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/farm_names.dart';

const _breedAsset = 'assets/data/breeds.json';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var themeMode = ThemeMode.system;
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
    final dependencies = AppDependencies.fromFirestore(firestore);
    await dependencies.appearance.load();
    themeMode = dependencies.appearance.mode;
    await LocalReferenceDataSeeder(firestore).seedIfMissing();
    await BreedCatalogStore(FirestoreBreedStorage(firestore))
        .apply(BreedCatalog.parse(await rootBundle.loadString(_breedAsset)));
    await migrateDeviceSyncToFarm(firestore);
    await dependencies.auth.loadInitial();
    await dependencies.herd?.incoming.start();
    runApp(MyApp(dependencies: dependencies));
    // Ninguém espera: a primeira tela não depende da internet.
    unawaited(dependencies.update?.check());
    unawaited(dependencies.breedUpdate?.check());
  } on FirebaseException catch (error) {
    runApp(
      StartupErrorApp(
        themeMode: themeMode,
        message: error.message ?? 'Falha ao iniciar o armazenamento local.',
      ),
    );
  } on LocalStoreException catch (error) {
    runApp(StartupErrorApp(themeMode: themeMode, message: error.message));
  } on FormatException catch (error) {
    runApp(StartupErrorApp(themeMode: themeMode, message: error.message));
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  /// Criada uma vez: trocar o tema reconstrói o [MaterialApp], e a sessão já
  /// pode ser outra.
  late final Widget _home = _initialScreen(widget.dependencies);

  @override
  Widget build(BuildContext context) {
    final appearance = widget.dependencies.appearance;
    return ListenableBuilder(
      listenable: appearance,
      builder: (context, _) =>
          _VetPlusApp(themeMode: appearance.mode, home: _home),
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
          provider: dependencies.createAnimalProvider(),
          dependencies: dependencies,
        );
      case SessionStatus.semUsuario:
      case SessionStatus.bloqueado:
        return HomeScreen(
          dependencies: dependencies,
          status: auth.status,
          profileName: auth.profileName,
          farmName: farmsText(auth.farms),
        );
    }
  }
}

/// Tela mostrada quando o armazenamento local não abre.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({
    required this.themeMode,
    required this.message,
    super.key,
  });

  final ThemeMode themeMode;
  final String message;

  @override
  Widget build(BuildContext context) => _VetPlusApp(
    themeMode: themeMode,
    home: Scaffold(
      body: SafeArea(child: Center(child: Text(message))),
    ),
  );
}

class _VetPlusApp extends StatelessWidget {
  const _VetPlusApp({required this.themeMode, required this.home});

  final ThemeMode themeMode;
  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Vet Plus',
    theme: VetPlusTheme.light,
    darkTheme: VetPlusTheme.dark,
    themeMode: themeMode,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('pt', 'BR')],
    locale: const Locale('pt', 'BR'),
    // Ícones da hora, da bateria e da navegação nas telas sem AppBar.
    builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: child!,
    ),
    home: home,
  );
}
