# Vet Plus Mobile

## Conferir mudanças no emulador

Use só emuladores, sempre com `-d` ou `adb -s`. O celular ligado ao computador pode ter o rebanho
real: nunca instale, desinstale nem limpe dados nele. O SDK está em `android/local.properties`.

Para explorar uma tela ou conferir uma mudança, controle o app pela árvore de widgets, não por
coordenadas:

1. Suba o emulador com `-gpu host` e, em segundo plano, rode
   `flutter run -d emulator-5554 -t test_driver/main_driver.dart --print-dtd`.
2. Com o MCP do Dart, conecte no endereço impresso (`dtd`, comando `connect`).
3. Leia a tela com `widget_inspector` (`get_widget_tree`, `summaryOnly: true`). Telas abertas antes
   continuam na árvore; a atual é a última.
4. Aja com `flutter_driver_command`, de preferência `ByValueKey`. Para digitar, toque no campo e só
   depois mande `enter_text`. Envie um comando por vez: em paralelo, a ordem se perde.
5. Depois de mudar o código, use `hot_reload` (ou `hot_restart`) em vez de compilar de novo.
6. Veja `get_runtime_errors` antes de concluir. Use `screenshot` só para conferir o visual.

Use `adb` apenas no que está fora do Flutter: seletor de arquivos, compartilhamento, abrir um `.vtp`
por outro app. Espere por uma condição, não por um `sleep` fixo.

Todo elemento novo com que se interage recebe uma `Key` própria.

## Testes

- `flutter analyze` e `flutter test`: o CI exige os dois.
- `flutter test integration_test -d emulator-5554`: fluxo principal no app real. Apaga os dados do
  "Vet Plus Dev" e o remove no fim. Rode ao mexer em cadastro, login, navegação ou lista de animais.
- Fluxo novo importante ganha um teste em `integration_test/`, com as funções de
  `support/app_robot.dart`.
