import 'package:flutter/widgets.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:vet_plus/main.dart' as app;

/// App com o Flutter Driver ligado, para ser controlado por ferramentas.
///
/// Fica fora de `lib/` para nunca entrar no app de produção. O teclado do
/// aparelho não funciona aqui: o texto só entra pelo driver.
Future<void> main() async {
  enableFlutterDriverExtension();
  _limitWidgetTreeToProject();
  await app.main();
}

/// Sem isto, o inspetor trata `material_ui` como código do projeto e a árvore
/// resumida vem com todos os widgets internos dele.
void _limitWidgetTreeToProject() {
  // A pasta do projeto no computador só aparece no endereço deste arquivo.
  final project = RegExp(
    r'file://\S+?/(?=test_driver/)',
  ).stringMatch('${StackTrace.current}');
  if (project != null) {
    // É a mesma operação que as IDEs pedem pelo VM service.
    // ignore: invalid_use_of_protected_member
    WidgetInspectorService.instance.addPubRootDirectories([project]);
  }
}
