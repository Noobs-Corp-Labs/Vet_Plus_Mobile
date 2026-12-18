import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/utils/alerts/alert_dialog.dart';
import 'package:vet_plus/components/utils/checkbox/checkbox_tile.dart';
import 'package:vet_plus/components/utils/textfields/password_field.dart';
import 'package:vet_plus/configs/pages_configs.dart';
import 'package:vet_plus/routes/router.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  bool isPasswordVisible = false;
  bool isPersonRemembered = false;
  String password = '';
  String confirmPassword = '';
  bool passwordsMatch = true;

  // Função para validar a confirmação da senha
  String? validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Por favor, confirme sua senha';
    }
    if (value != password) {
      setState(() {
        passwordsMatch = false;
      });
      return 'As senhas não coincidem';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    PagesConfigs screenConfig = PagesConfigs(context);
    Navigation router = Navigation();
    AlertDialogContext alertContext = AlertDialogContext(context);

    return Scaffold(
        body: GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
            },
            child: Stack(
              children: <Widget>[
                Center(
                  child: Container(
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(
                              40 / screenConfig.pixelRatio)),
                      height: screenConfig.viewHeight *
                          0.9 /
                          screenConfig.pixelRatio,
                      width: screenConfig.viewWidth *
                          0.9 /
                          screenConfig.pixelRatio,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            decoration: const BoxDecoration(
                                // color: Colors.amber,
                                image: DecorationImage(
                                    image: AssetImage(
                                        "assets/vetplustexticon.png"))),
                            height: screenConfig.viewWidth *
                                0.6 /
                                screenConfig.pixelRatio,
                            width: screenConfig.viewWidth *
                                0.9 /
                                screenConfig.pixelRatio,
                          ),
                          Container(
                            width: screenConfig.viewWidth *
                                0.8 /
                                screenConfig.pixelRatio,
                            height: 60,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "Email",
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          SizedBox(
                            width: screenConfig.viewWidth *
                                0.8 /
                                screenConfig.pixelRatio,
                            child: TextField(
                              decoration: InputDecoration(
                                hintText: "${screenConfig.viewHeight}",
                                prefixIcon: const Icon(
                                  Icons.email_outlined,
                                  size: 32,
                                ),
                                contentPadding: const EdgeInsets.only(top: 12),
                              ),
                              style: const TextStyle(color: Colors.black),
                              keyboardType: TextInputType.emailAddress,
                            ),
                          ),
                          const SizedBox(
                            height: 15,
                          ),
                          Container(
                            width: screenConfig.viewWidth *
                                0.8 /
                                screenConfig.pixelRatio,
                            height: 30,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "Senha",
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          PasswordField(
                            obscureText: isPasswordVisible,
                            hintText: "Insira sua Senha",
                            onPressed: () {
                              setState(() {
                                isPasswordVisible = !isPasswordVisible;
                              });
                            },
                            width: screenConfig.viewWidth *
                                0.8 /
                                screenConfig.pixelRatio,
                            fontSize: 17,
                          ),
                          const SizedBox(
                            height: 15,
                          ),
                          Container(
                            width: screenConfig.viewWidth *
                                0.8 /
                                screenConfig.pixelRatio,
                            height: 30,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "Senha Novamente",
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          PasswordField(
                            obscureText: isPasswordVisible,
                            hintText: "Insira sua Senha novamente",
                            onPressed: () {
                              setState(() {
                                isPasswordVisible = !isPasswordVisible;
                              });
                            },
                            width: screenConfig.viewWidth *
                                0.8 /
                                screenConfig.pixelRatio,
                          ),
                          SizedBox(
                            height: 40,
                            width: screenConfig.viewWidth *
                                0.8 /
                                screenConfig.pixelRatio,
                            child: CheckboxTile(
                              title: const Text(
                                "Permanecer conectado",
                                style: TextStyle(fontSize: 18),
                              ),
                              iconSize: 30,
                              value: isPersonRemembered,
                              onChanged: (bool? value) {
                                setState(() {
                                  isPersonRemembered = value!;
                                });
                              },
                              selected: isPersonRemembered,
                              controlAffinity: ListTileControlAffinity.leading,
                              activeColor:
                                  const Color.fromARGB(255, 79, 191, 139),
                            ),
                          ),
                          const SizedBox(
                            height: 40,
                          ),
                          Container(
                              width: screenConfig.viewWidth *
                                  0.8 /
                                  screenConfig.pixelRatio,
                              height: 60,
                              decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: const [
                                    BoxShadow(
                                        color:
                                            Color.fromARGB(255, 193, 193, 193),
                                        blurRadius: 5,
                                        offset: Offset(0, 5))
                                  ],
                                  gradient: const LinearGradient(colors: [
                                    Color.fromARGB(255, 210, 140, 140),
                                    Color.fromARGB(255, 214, 134, 28)
                                  ])),
                              child: ElevatedButton(
                                onPressed: () {
                                  alertContext.showAlertDialog(
                                    alertTitle: const Text("Register"),
                                    alertContent: const Text(
                                        "You are registered, enjoy your new app ;)"),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                    shadowColor: Colors.transparent,
                                    backgroundColor: Colors.transparent,
                                    elevation: 10,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(20))),
                                child: Text(
                                  "REGISTRAR",
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineLarge
                                      ?.copyWith(color: Colors.black),
                                ),
                              )),
                          SizedBox(
                            height: 40,
                            width: screenConfig.viewWidth,
                          ),
                          Container(
                              width: screenConfig.viewWidth *
                                  0.8 /
                                  screenConfig.pixelRatio,
                              height: 60,
                              decoration: BoxDecoration(
                                  boxShadow: const [
                                    BoxShadow(
                                        color:
                                            Color.fromARGB(255, 193, 193, 193),
                                        blurRadius: 5,
                                        offset: Offset(0, 5))
                                  ],
                                  borderRadius: BorderRadius.circular(20),
                                  gradient: const LinearGradient(colors: [
                                    Color.fromARGB(255, 182, 42, 54),
                                    Color.fromARGB(255, 128, 26, 35)
                                  ])),
                              child: ElevatedButton(
                                onPressed: () => router.back(context),
                                style: ElevatedButton.styleFrom(
                                    shadowColor: Colors.transparent,
                                    backgroundColor: Colors.transparent,
                                    elevation: 10,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(20))),
                                child: Text(
                                  "CANCELAR",
                                  style:
                                      Theme.of(context).textTheme.headlineLarge,
                                ),
                              )),
                        ],
                      )),
                )
              ],
            )));
  }
}
