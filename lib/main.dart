import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/repositories/local_reference_data_seeder.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/local_store_exception.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    final firestore = FirebaseFirestore.instance;
    firestore.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    await firestore.disableNetwork();
    await LocalReferenceDataSeeder(firestore).seedIfMissing();
    runApp(MyApp(dependencies: AppDependencies.fromFirestore(firestore)));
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
      home: HomeScreen(
        dependencies: dependencies,
      ),
    );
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
