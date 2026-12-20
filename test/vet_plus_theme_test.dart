import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

void main() {
  group('VetPlusTheme.light', () {
    test('usa ColorScheme.light explícito, sem fromSeed', () {
      final theme = VetPlusTheme.light;

      expect(theme.colorScheme.primary, const Color(0xFF4FBF8B));
      expect(theme.colorScheme.onPrimary, const Color(0xFF0F3022));
      expect(theme.colorScheme.surface, const Color(0xFFFFFFFF));
      expect(theme.colorScheme.onSurface, const Color(0xFF1B2A22));
      expect(theme.colorScheme.error, const Color(0xFF8A1F18));
      expect(theme.colorScheme.outline, const Color(0xFF7A9184));
      expect(theme.useMaterial3, isTrue);
    });

    test('fundo, AppBar e FAB seguem os tokens', () {
      final theme = VetPlusTheme.light;

      expect(theme.scaffoldBackgroundColor, const Color(0xFFF6F8F5));
      expect(theme.appBarTheme.backgroundColor, const Color(0xFFF6F8F5));
      expect(theme.appBarTheme.foregroundColor, const Color(0xFF1B2A22));
      expect(
        theme.floatingActionButtonTheme.backgroundColor,
        const Color(0xFF12372A),
      );
      expect(
        theme.floatingActionButtonTheme.foregroundColor,
        const Color(0xFFF6F8F5),
      );
      expect(
        theme.floatingActionButtonTheme.shape,
        isA<StadiumBorder>(),
      );
      expect(theme.textTheme.bodyMedium!.fontFamily, 'Kadawa');
    });

    test('nenhum estilo do textTheme fica abaixo de 14 px', () {
      final textTheme = VetPlusTheme.light.textTheme;
      final styles = <String, TextStyle?>{
        'headlineLarge': textTheme.headlineLarge,
        'titleLarge': textTheme.titleLarge,
        'bodyLarge': textTheme.bodyLarge,
        'bodyMedium': textTheme.bodyMedium,
        'labelLarge': textTheme.labelLarge,
        'bodySmall': textTheme.bodySmall,
        'labelSmall': textTheme.labelSmall,
      };

      styles.forEach((name, style) {
        expect(style, isNotNull, reason: '$name não pode ser nulo');
        expect(
          style!.fontSize!,
          greaterThanOrEqualTo(14),
          reason: '$name tem ${style.fontSize} px',
        );
      });

      expect(textTheme.headlineLarge!.fontSize, 32);
      expect(textTheme.headlineLarge!.fontWeight, FontWeight.bold);
      expect(textTheme.titleLarge!.fontSize, 20);
      expect(textTheme.titleLarge!.fontWeight, FontWeight.bold);
      expect(textTheme.bodyLarge!.fontSize, 17);
      expect(textTheme.bodyMedium!.fontSize, 16);
      expect(textTheme.labelLarge!.fontSize, 16);
      expect(textTheme.labelLarge!.fontWeight, FontWeight.bold);
    });
  });

  group('VetPlusTokens', () {
    testWidgets('fica disponível em Theme.of(context).extension', (tester) async {
      VetPlusTokens? resolved;

      await tester.pumpWidget(
        MaterialApp(
          theme: VetPlusTheme.light,
          home: Builder(
            builder: (context) {
              resolved = Theme.of(context).extension<VetPlusTokens>();
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(resolved, isNotNull);
      expect(resolved!.brandGreen, const Color(0xFF4FBF8B));
      expect(resolved!.heroOverlay, const Color(0xA612523A));
      expect(resolved!.onHero, const Color(0xFFFFFFFF));
      expect(resolved!.heroBorder, const Color(0xFFFFFFFF));
      expect(resolved!.statusVisuals.length, 5);
      expect(resolved!.eventTypeVisuals.length, 6);
    });

    testWidgets('statusVisuals traz os hexes do data-model §3', (tester) async {
      VetPlusTokens? resolved;

      await tester.pumpWidget(
        MaterialApp(
          theme: VetPlusTheme.light,
          home: Builder(
            builder: (context) {
              resolved = Theme.of(context).extension<VetPlusTokens>();
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final statuses = resolved!.statusVisuals;
      expect(statuses.length, 5);

      expect(statuses['Disponivel']!.background, const Color(0xFFE0F2E8));
      expect(statuses['Disponivel']!.dot, const Color(0xFF124B2E));
      expect(statuses['Disponivel']!.text, const Color(0xFF1B2A22));

      expect(statuses['Lactante']!.background, const Color(0xFFE1EDF9));
      expect(statuses['Lactante']!.dot, const Color(0xFF3B82C4));
      expect(statuses['Lactante']!.text, const Color(0xFF174A78));

      expect(statuses['Gravida']!.background, const Color(0xFFFBE8D3));
      expect(statuses['Gravida']!.dot, const Color(0xFFB86514));
      expect(statuses['Gravida']!.text, const Color(0xFF74400F));

      expect(statuses['Inseminada']!.background, const Color(0xFFEDE3F7));
      expect(statuses['Inseminada']!.dot, const Color(0xFF51307A));
      expect(statuses['Inseminada']!.text, const Color(0xFF51307A));

      expect(statuses['Fim da Vida']!.background, const Color(0xFFE6E6E4));
      expect(statuses['Fim da Vida']!.dot, const Color(0xFF7A7A76));
      expect(statuses['Fim da Vida']!.text, const Color(0xFF3F3F3D));
    });
  });

  final themes = {'claro': VetPlusTheme.light, 'escuro': VetPlusTheme.dark};

  themes.forEach((name, theme) {
    test('contrastes do tema $name', () {
      final tokens = theme.extension<VetPlusTokens>()!;
      final scheme = theme.colorScheme;
      final background = tokens.brandBackground;
      final surface = scheme.surface;

      void check(String what, Color color, List<Color> over, double minimum) {
        for (final base in over) {
          expect(
            _contrast(color, base),
            greaterThanOrEqualTo(minimum),
            reason: '$what em $base',
          );
        }
      }

      const text = 4.5;
      const mark = 3.0;
      final pages = [background, surface];
      check('texto', tokens.labelText, pages, text);
      check('texto do esquema', scheme.onSurface, pages, text);
      check('filtro do dia', scheme.onSurface, [
        scheme.surfaceContainerHighest,
      ], text);
      check('destaque', tokens.strongText, pages, text);
      check('link', tokens.secondaryAction, pages, text);
      check('dica', tokens.hintColor, pages, text);
      check('seção', tokens.sectionLabel, pages, text);
      check('erro', scheme.error, pages, text);
      check('botão', tokens.onHighlight, [scheme.primary], text);
      check('hoje', tokens.onHighlight, [tokens.brandGreen], text);
      check('escolhido', scheme.onSecondary, [scheme.secondary], text);
      check('flutuante', tokens.onFloatingAction, [
        tokens.floatingAction,
      ], text);
      check('cabeçalho', tokens.onHeader, [tokens.header], text);
      check('fazenda', tokens.onHeaderMuted, [tokens.header], text);
      check('inicial', tokens.secondaryAction, [tokens.avatarBackground], text);
      check('brinco', tokens.sealForeground, [tokens.sealBackground], text);
      check('aviso rápido', scheme.onInverseSurface, [
        scheme.inverseSurface,
      ], text);

      check('borda do campo', tokens.fieldBorder, pages, mark);
      check('filtro ativo', tokens.headerMark, [tokens.header], mark);
      check('vazio', tokens.emptyIcon, [tokens.emptyCircle], mark);
      check('ícone de erro', tokens.errorIcon, [tokens.errorCircle], mark);

      tokens.statusVisuals.forEach((status, visual) {
        check(status, visual.text, [visual.background], text);
        check('ponto $status', visual.dot, [visual.background], mark);
      });
      tokens.eventTypeVisuals.forEach((type, visual) {
        check(type, visual.foreground, [visual.background, ...pages], text);
        check('botão $type', scheme.onSurface, [visual.background], text);
      });
    });
  });

  test('cores dos status e dos eventos não se repetem no tema escuro', () {
    final tokens = VetPlusTheme.dark.extension<VetPlusTokens>()!;
    expect(
      tokens.eventTypeVisuals.values.map((v) => v.foreground).toSet(),
      hasLength(6),
    );
    expect(
      tokens.statusVisuals.values.map((v) => v.background).toSet(),
      hasLength(5),
    );
  });

  test('fora do tema, nenhuma cor é escrita no código', () {
    final color = RegExp(r'\bColors\.(?!transparent)|\bColor(\.from\w+)?\((0x|\d)');
    final found = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.endsWith('vet_plus_theme.dart') &&
            color.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(found, isEmpty);
  });
}

double _contrast(Color text, Color background) {
  final a = Color.alphaBlend(text, background).computeLuminance();
  final b = background.computeLuminance();
  return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}
