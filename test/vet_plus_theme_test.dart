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
      expect(theme.colorScheme.outline, const Color(0xFF91A79A));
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
      expect(statuses['Gravida']!.dot, const Color(0xFFD9822B));
      expect(statuses['Gravida']!.text, const Color(0xFF74400F));

      expect(statuses['Inseminada']!.background, const Color(0xFFEDE3F7));
      expect(statuses['Inseminada']!.dot, const Color(0xFF51307A));
      expect(statuses['Inseminada']!.text, const Color(0xFF51307A));

      expect(statuses['Fim da Vida']!.background, const Color(0xFFE6E6E4));
      expect(statuses['Fim da Vida']!.dot, const Color(0xFF7A7A76));
      expect(statuses['Fim da Vida']!.text, const Color(0xFF3F3F3D));
    });
  });
}
