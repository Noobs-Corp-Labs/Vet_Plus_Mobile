import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/configs/pages_configs.dart';
import 'package:vet_plus/pages/login_page.dart';
import 'package:vet_plus/routes/router.dart';
import 'package:vet_plus/pages/register_page.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.dependencies});

  final AppDependencies? dependencies;

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vet Plus',
      theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
              seedColor: const Color.fromARGB(255, 79, 191, 139)),
          primaryColor: const Color.fromARGB(255, 79, 191, 139),
          useMaterial3: true,
          scaffoldBackgroundColor: const Color.fromARGB(255, 79, 191, 139),
          fontFamily: 'Kadawa',
          textTheme: const TextTheme(
            titleLarge: TextStyle(color: Colors.black),
            bodyLarge: TextStyle(color: Colors.white),
            bodyMedium: TextStyle(color: Colors.white),
            headlineLarge: TextStyle(color: Colors.white, fontSize: 36.5),
          )),
      home: HomeScreen(
        dependencies: dependencies ?? AppDependencies.fromEnvironment(),
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  Widget build(BuildContext context) {
    PagesConfigs config = PagesConfigs(context);
    Navigation router = Navigation();

    return Scaffold(
      body: Stack(children: [
        Container(
            decoration: const BoxDecoration(
                image: DecorationImage(
          image: AssetImage("assets/main.jpg"),
          fit: BoxFit.cover,
        ))),
        Center(
            child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(
                sigmaX: 15 / config.pixelRatio, sigmaY: 15 / config.pixelRatio),
            child: Container(
              decoration: BoxDecoration(
                  color: const Color.fromARGB(153, 79, 191, 139),
                  borderRadius: BorderRadius.all(
                      Radius.circular(40 / config.pixelRatio))),
              height: config.viewHeight * 0.9 / config.pixelRatio,
              width: config.viewWidth * 0.9 / config.pixelRatio,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: <Widget>[
                  Container(
                    decoration: const BoxDecoration(
                        image: DecorationImage(
                            image: AssetImage("assets/logo_interno.png"))),
                    height: config.viewHeight * 0.5 / config.pixelRatio,
                    width: config.viewWidth,
                  ),
                  SizedBox(
                    width: config.viewWidth * 0.8 / config.pixelRatio,
                    height: 157.5 / config.pixelRatio,
                    child: ElevatedButton(
                      onPressed: () => router.push(context, const LoginPage()),
                      style: ElevatedButton.styleFrom(
                          shadowColor: Colors.black,
                          backgroundColor: Colors.transparent,
                          elevation: 10,
                          side: BorderSide(
                              width: 12 / config.pixelRatio,
                              color: Colors.white),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  30 / config.pixelRatio))),
                      child: Text(
                        "LOGIN",
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: config.viewHeight * 0.06 / config.pixelRatio,
                  ),
                  SizedBox(
                    width: config.viewWidth * 0.8 / config.pixelRatio,
                    height: 157.5 / config.pixelRatio,
                    child: ElevatedButton(
                      onPressed: () =>
                          router.push(context, const RegisterPage()),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          elevation: 10,
                          side: BorderSide(
                              width: 12 / config.pixelRatio,
                              color: Colors.white),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  30 / config.pixelRatio))),
                      child: Text(
                        "REGISTRE-SE",
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
        )),
      ]),
    );
  }
}
