import 'package:material_ui/material_ui.dart';

/// Visual de um status de animal (fundo do chip, cor do ponto, cor do texto).
class StatusVisual {
  const StatusVisual({
    required this.background,
    required this.dot,
    required this.text,
  });

  final Color background;
  final Color dot;
  final Color text;

  static StatusVisual lerp(StatusVisual a, StatusVisual b, double t) =>
      StatusVisual(
        background: Color.lerp(a.background, b.background, t)!,
        dot: Color.lerp(a.dot, b.dot, t)!,
        text: Color.lerp(a.text, b.text, t)!,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatusVisual &&
          other.background == background &&
          other.dot == dot &&
          other.text == text;

  @override
  int get hashCode => Object.hash(background, dot, text);
}

/// Visual de um tipo de evento (fundo do círculo, cor do ícone, ícone).
class EventVisual {
  const EventVisual({
    required this.background,
    required this.foreground,
    required this.icon,
  });

  final Color background;
  final Color foreground;
  final IconData icon;

  static EventVisual lerp(EventVisual a, EventVisual b, double t) => EventVisual(
    background: Color.lerp(a.background, b.background, t)!,
    foreground: Color.lerp(a.foreground, b.foreground, t)!,
    // Ícones não interpolam: troca no meio da transição.
    icon: t < 0.5 ? a.icon : b.icon,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EventVisual &&
          other.background == background &&
          other.foreground == foreground &&
          other.icon == icon;

  @override
  int get hashCode => Object.hash(background, foreground, icon);
}

/// Tokens de apresentação do app. Fonte de cores/espaços fora do [ColorScheme].
///
/// Valores definidos em `specs/004-mobile-visual-foundation/data-model.md` §1–§4.
class VetPlusTokens extends ThemeExtension<VetPlusTokens> {
  const VetPlusTokens({
    required this.brandGreen,
    required this.brandDark,
    required this.brandBackground,
    required this.sealBackground,
    required this.sealForeground,
    required this.onHighlight,
    required this.secondaryAction,
    required this.avatarBackground,
    required this.fieldBorder,
    required this.fieldBorderSubtle,
    required this.labelText,
    required this.hintColor,
    required this.sectionLabel,
    required this.skeletonBase,
    required this.skeletonBone,
    required this.skeletonPanel,
    required this.skeletonLine,
    required this.emptyCircle,
    required this.emptyIcon,
    required this.errorCardBorder,
    required this.errorIcon,
    required this.heroOverlay,
    required this.heroBorder,
    required this.onHero,
    required this.statusVisuals,
    required this.eventTypeVisuals,
    required this.radiusButton,
    required this.radiusField,
    required this.radiusCard,
    required this.radiusAvatar,
    required this.spacingXs,
    required this.spacingSm,
    required this.spacingMd,
    required this.spacingLg,
    required this.spacingXl,
  });

  final Color brandGreen;
  final Color brandDark;
  final Color brandBackground;
  final Color sealBackground;
  final Color sealForeground;
  final Color onHighlight;
  final Color secondaryAction;
  final Color avatarBackground;
  final Color fieldBorder;
  final Color fieldBorderSubtle;
  final Color labelText;
  final Color hintColor;
  final Color sectionLabel;
  final Color skeletonBase;
  final Color skeletonBone;
  final Color skeletonPanel;
  final Color skeletonLine;
  final Color emptyCircle;
  final Color emptyIcon;
  final Color errorCardBorder;
  final Color errorIcon;
  final Color heroOverlay;
  final Color heroBorder;
  final Color onHero;
  final Map<String, StatusVisual> statusVisuals;
  final Map<String, EventVisual> eventTypeVisuals;
  final double radiusButton;
  final double radiusField;
  final double radiusCard;
  final double radiusAvatar;
  final double spacingXs;
  final double spacingSm;
  final double spacingMd;
  final double spacingLg;
  final double spacingXl;

  @override
  VetPlusTokens copyWith({
    Color? brandGreen,
    Color? brandDark,
    Color? brandBackground,
    Color? sealBackground,
    Color? sealForeground,
    Color? onHighlight,
    Color? secondaryAction,
    Color? avatarBackground,
    Color? fieldBorder,
    Color? fieldBorderSubtle,
    Color? labelText,
    Color? hintColor,
    Color? sectionLabel,
    Color? skeletonBase,
    Color? skeletonBone,
    Color? skeletonPanel,
    Color? skeletonLine,
    Color? emptyCircle,
    Color? emptyIcon,
    Color? errorCardBorder,
    Color? errorIcon,
    Color? heroOverlay,
    Color? heroBorder,
    Color? onHero,
    Map<String, StatusVisual>? statusVisuals,
    Map<String, EventVisual>? eventTypeVisuals,
    double? radiusButton,
    double? radiusField,
    double? radiusCard,
    double? radiusAvatar,
    double? spacingXs,
    double? spacingSm,
    double? spacingMd,
    double? spacingLg,
    double? spacingXl,
  }) => VetPlusTokens(
    brandGreen: brandGreen ?? this.brandGreen,
    brandDark: brandDark ?? this.brandDark,
    brandBackground: brandBackground ?? this.brandBackground,
    sealBackground: sealBackground ?? this.sealBackground,
    sealForeground: sealForeground ?? this.sealForeground,
    onHighlight: onHighlight ?? this.onHighlight,
    secondaryAction: secondaryAction ?? this.secondaryAction,
    avatarBackground: avatarBackground ?? this.avatarBackground,
    fieldBorder: fieldBorder ?? this.fieldBorder,
    fieldBorderSubtle: fieldBorderSubtle ?? this.fieldBorderSubtle,
    labelText: labelText ?? this.labelText,
    hintColor: hintColor ?? this.hintColor,
    sectionLabel: sectionLabel ?? this.sectionLabel,
    skeletonBase: skeletonBase ?? this.skeletonBase,
    skeletonBone: skeletonBone ?? this.skeletonBone,
    skeletonPanel: skeletonPanel ?? this.skeletonPanel,
    skeletonLine: skeletonLine ?? this.skeletonLine,
    emptyCircle: emptyCircle ?? this.emptyCircle,
    emptyIcon: emptyIcon ?? this.emptyIcon,
    errorCardBorder: errorCardBorder ?? this.errorCardBorder,
    errorIcon: errorIcon ?? this.errorIcon,
    heroOverlay: heroOverlay ?? this.heroOverlay,
    heroBorder: heroBorder ?? this.heroBorder,
    onHero: onHero ?? this.onHero,
    statusVisuals: statusVisuals ?? this.statusVisuals,
    eventTypeVisuals: eventTypeVisuals ?? this.eventTypeVisuals,
    radiusButton: radiusButton ?? this.radiusButton,
    radiusField: radiusField ?? this.radiusField,
    radiusCard: radiusCard ?? this.radiusCard,
    radiusAvatar: radiusAvatar ?? this.radiusAvatar,
    spacingXs: spacingXs ?? this.spacingXs,
    spacingSm: spacingSm ?? this.spacingSm,
    spacingMd: spacingMd ?? this.spacingMd,
    spacingLg: spacingLg ?? this.spacingLg,
    spacingXl: spacingXl ?? this.spacingXl,
  );

  @override
  VetPlusTokens lerp(ThemeExtension<VetPlusTokens>? other, double t) {
    if (other is! VetPlusTokens) {
      return this;
    }

    return VetPlusTokens(
      brandGreen: Color.lerp(brandGreen, other.brandGreen, t)!,
      brandDark: Color.lerp(brandDark, other.brandDark, t)!,
      brandBackground: Color.lerp(
        brandBackground,
        other.brandBackground,
        t,
      )!,
      sealBackground: Color.lerp(sealBackground, other.sealBackground, t)!,
      sealForeground: Color.lerp(sealForeground, other.sealForeground, t)!,
      onHighlight: Color.lerp(onHighlight, other.onHighlight, t)!,
      secondaryAction: Color.lerp(
        secondaryAction,
        other.secondaryAction,
        t,
      )!,
      avatarBackground: Color.lerp(
        avatarBackground,
        other.avatarBackground,
        t,
      )!,
      fieldBorder: Color.lerp(fieldBorder, other.fieldBorder, t)!,
      fieldBorderSubtle: Color.lerp(
        fieldBorderSubtle,
        other.fieldBorderSubtle,
        t,
      )!,
      labelText: Color.lerp(labelText, other.labelText, t)!,
      hintColor: Color.lerp(hintColor, other.hintColor, t)!,
      sectionLabel: Color.lerp(sectionLabel, other.sectionLabel, t)!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      skeletonBone: Color.lerp(skeletonBone, other.skeletonBone, t)!,
      skeletonPanel: Color.lerp(skeletonPanel, other.skeletonPanel, t)!,
      skeletonLine: Color.lerp(skeletonLine, other.skeletonLine, t)!,
      emptyCircle: Color.lerp(emptyCircle, other.emptyCircle, t)!,
      emptyIcon: Color.lerp(emptyIcon, other.emptyIcon, t)!,
      errorCardBorder: Color.lerp(
        errorCardBorder,
        other.errorCardBorder,
        t,
      )!,
      errorIcon: Color.lerp(errorIcon, other.errorIcon, t)!,
      heroOverlay: Color.lerp(heroOverlay, other.heroOverlay, t)!,
      heroBorder: Color.lerp(heroBorder, other.heroBorder, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      statusVisuals: _lerpStatusVisuals(statusVisuals, other.statusVisuals, t),
      eventTypeVisuals: _lerpEventTypeVisuals(
        eventTypeVisuals,
        other.eventTypeVisuals,
        t,
      ),
      radiusButton: _lerpDouble(radiusButton, other.radiusButton, t),
      radiusField: _lerpDouble(radiusField, other.radiusField, t),
      radiusCard: _lerpDouble(radiusCard, other.radiusCard, t),
      radiusAvatar: _lerpDouble(radiusAvatar, other.radiusAvatar, t),
      spacingXs: _lerpDouble(spacingXs, other.spacingXs, t),
      spacingSm: _lerpDouble(spacingSm, other.spacingSm, t),
      spacingMd: _lerpDouble(spacingMd, other.spacingMd, t),
      spacingLg: _lerpDouble(spacingLg, other.spacingLg, t),
      spacingXl: _lerpDouble(spacingXl, other.spacingXl, t),
    );
  }

  // Chaves fixas: interpola só onde as duas pontas têm a mesma chave.
  static Map<String, StatusVisual> _lerpStatusVisuals(
    Map<String, StatusVisual> a,
    Map<String, StatusVisual> b,
    double t,
  ) {
    final result = <String, StatusVisual>{};
    for (final key in a.keys) {
      final target = b[key];
      result[key] = target == null
          ? a[key]!
          : StatusVisual.lerp(a[key]!, target, t);
    }
    return result;
  }

  static Map<String, EventVisual> _lerpEventTypeVisuals(
    Map<String, EventVisual> a,
    Map<String, EventVisual> b,
    double t,
  ) {
    final result = <String, EventVisual>{};
    for (final key in a.keys) {
      final target = b[key];
      result[key] = target == null
          ? a[key]!
          : EventVisual.lerp(a[key]!, target, t);
    }
    return result;
  }

  static double _lerpDouble(double a, double b, double t) => a + (b - a) * t;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VetPlusTokens &&
          other.brandGreen == brandGreen &&
          other.brandDark == brandDark &&
          other.brandBackground == brandBackground &&
          other.sealBackground == sealBackground &&
          other.sealForeground == sealForeground &&
          other.onHighlight == onHighlight &&
          other.secondaryAction == secondaryAction &&
          other.avatarBackground == avatarBackground &&
          other.fieldBorder == fieldBorder &&
          other.fieldBorderSubtle == fieldBorderSubtle &&
          other.labelText == labelText &&
          other.hintColor == hintColor &&
          other.sectionLabel == sectionLabel &&
          other.skeletonBase == skeletonBase &&
          other.skeletonBone == skeletonBone &&
          other.skeletonPanel == skeletonPanel &&
          other.skeletonLine == skeletonLine &&
          other.emptyCircle == emptyCircle &&
          other.emptyIcon == emptyIcon &&
          other.errorCardBorder == errorCardBorder &&
          other.errorIcon == errorIcon &&
          other.heroOverlay == heroOverlay &&
          other.heroBorder == heroBorder &&
          other.onHero == onHero &&
          _mapEquals(other.statusVisuals, statusVisuals) &&
          _mapEquals(other.eventTypeVisuals, eventTypeVisuals) &&
          other.radiusButton == radiusButton &&
          other.radiusField == radiusField &&
          other.radiusCard == radiusCard &&
          other.radiusAvatar == radiusAvatar &&
          other.spacingXs == spacingXs &&
          other.spacingSm == spacingSm &&
          other.spacingMd == spacingMd &&
          other.spacingLg == spacingLg &&
          other.spacingXl == spacingXl;

  @override
  int get hashCode => Object.hashAll([
    brandGreen,
    brandDark,
    brandBackground,
    sealBackground,
    sealForeground,
    onHighlight,
    secondaryAction,
    avatarBackground,
    fieldBorder,
    fieldBorderSubtle,
    labelText,
    hintColor,
    sectionLabel,
    skeletonBase,
    skeletonBone,
    skeletonPanel,
    skeletonLine,
    emptyCircle,
    emptyIcon,
    errorCardBorder,
    errorIcon,
    heroOverlay,
    heroBorder,
    onHero,
    Object.hashAllUnordered(statusVisuals.entries),
    Object.hashAllUnordered(eventTypeVisuals.entries),
    radiusButton,
    radiusField,
    radiusCard,
    radiusAvatar,
    spacingXs,
    spacingSm,
    spacingMd,
    spacingLg,
    spacingXl,
  ]);

  static bool _mapEquals<K, V>(Map<K, V> a, Map<K, V> b) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (final key in a.keys) {
      if (!b.containsKey(key) || a[key] != b[key]) {
        return false;
      }
    }
    return true;
  }
}

/// Tokens padrão (única definição de cores do app, fora do [ColorScheme]).
const VetPlusTokens _defaultTokens = VetPlusTokens(
  brandGreen: Color(0xFF4FBF8B),
  brandDark: Color(0xFF12372A),
  brandBackground: Color(0xFFF6F8F5),
  sealBackground: Color(0xFFE5CDA6),
  sealForeground: Color(0xFF3A2A14),
  onHighlight: Color(0xFF0F3022),
  secondaryAction: Color(0xFF1F6B49),
  avatarBackground: Color(0xFFE3F3EA),
  fieldBorder: Color(0xFF91A79A),
  fieldBorderSubtle: Color(0xFFDAE2DD),
  labelText: Color(0xFF1B2A22),
  hintColor: Color(0xFF6B6B6B),
  sectionLabel: Color(0xFF46594E),
  skeletonBase: Color(0xFFE3EAE5),
  skeletonBone: Color(0xFFD9E3DC),
  skeletonPanel: Color(0xFFEFE3CF),
  skeletonLine: Color(0xFFDAE4DD),
  emptyCircle: Color(0xFFE3F3EA),
  emptyIcon: Color(0xFF1F6B49),
  errorCardBorder: Color(0xFFE6B8B3),
  errorIcon: Color(0xFF8A1F18),
  // Translúcido: a foto aparece desfocada por trás do card.
  heroOverlay: Color(0xA612523A),
  heroBorder: Color(0xFFFFFFFF),
  onHero: Color(0xFFFFFFFF),
  statusVisuals: <String, StatusVisual>{
    'Disponivel': StatusVisual(
      background: Color(0xFFE0F2E8),
      dot: Color(0xFF124B2E),
      text: Color(0xFF1B2A22),
    ),
    'Lactante': StatusVisual(
      background: Color(0xFFE1EDF9),
      dot: Color(0xFF3B82C4),
      text: Color(0xFF174A78),
    ),
    'Gravida': StatusVisual(
      background: Color(0xFFFBE8D3),
      dot: Color(0xFFD9822B),
      text: Color(0xFF74400F),
    ),
    'Inseminada': StatusVisual(
      background: Color(0xFFEDE3F7),
      dot: Color(0xFF51307A),
      text: Color(0xFF51307A),
    ),
    'Fim da Vida': StatusVisual(
      background: Color(0xFFE6E6E4),
      dot: Color(0xFF7A7A76),
      text: Color(0xFF3F3F3D),
    ),
  },
  eventTypeVisuals: <String, EventVisual>{
    'Nutricional': EventVisual(
      background: Color(0xFFE0F2E8),
      foreground: Color(0xFF124B2E),
      icon: Icons.eco,
    ),
    'Reprodutivo': EventVisual(
      background: Color(0xFFEDE3F7),
      foreground: Color(0xFF51307A),
      icon: Icons.favorite_border,
    ),
    'Saúde': EventVisual(
      background: Color(0xFFFBE4E1),
      foreground: Color(0xFF8A1F18),
      icon: Icons.add,
    ),
    'Performance': EventVisual(
      background: Color(0xFFE1EDF9),
      foreground: Color(0xFF174A78),
      icon: Icons.bar_chart,
    ),
    'Geral': EventVisual(
      background: Color(0xFFE6E6E4),
      foreground: Color(0xFF3F3F3D),
      icon: Icons.list,
    ),
    'Status': EventVisual(
      background: Color(0xFFD9F0EE),
      foreground: Color(0xFF0F5650),
      icon: Icons.swap_horiz,
    ),
  },
  radiusButton: 12,
  radiusField: 12,
  radiusCard: 16,
  radiusAvatar: 12,
  spacingXs: 4,
  spacingSm: 8,
  spacingMd: 12,
  spacingLg: 16,
  spacingXl: 24,
);

abstract final class VetPlusTheme {
  /// Verde da marca. Mantido como constante pública: `home_screen.dart` ainda o
  /// consome (removido em T007).
  static const Color seedColor = Color(0xFF4FBF8B);

  /// Family registrada em `pubspec.yaml` (arquivos `Kadwa-Regular`/`Kadwa-Bold`).
  static const String fontFamily = 'Kadawa';

  static const ColorScheme colorScheme = ColorScheme.light(
    primary: Color(0xFF4FBF8B),
    onPrimary: Color(0xFF0F3022),
    secondary: Color(0xFF4FBF8B),
    onSecondary: Color(0xFF0F3022),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1B2A22),
    error: Color(0xFF8A1F18),
    onError: Color(0xFFFFFFFF),
    outline: Color(0xFF91A79A),
  );

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: const Color(0xFFF6F8F5),
    fontFamily: fontFamily,
    extensions: const <ThemeExtension<dynamic>>[_defaultTokens],
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFF6F8F5),
      foregroundColor: Color(0xFF1B2A22),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF12372A),
      foregroundColor: Color(0xFFF6F8F5),
      shape: StadiumBorder(),
    ),
    // O verde da marca tem contraste baixo como texto sobre fundo claro.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: _defaultTokens.secondaryAction,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_defaultTokens.radiusField),
        borderSide: const BorderSide(color: Color(0xFF91A79A)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_defaultTokens.radiusField),
        borderSide: const BorderSide(color: Color(0xFF91A79A)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_defaultTokens.radiusField),
        borderSide: const BorderSide(color: Color(0xFF1F6B49)),
      ),
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 32,
        fontWeight: FontWeight.bold,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      bodyLarge: TextStyle(fontFamily: fontFamily, fontSize: 17),
      bodyMedium: TextStyle(fontFamily: fontFamily, fontSize: 16),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
      bodySmall: TextStyle(fontFamily: fontFamily, fontSize: 14),
      labelSmall: TextStyle(fontFamily: fontFamily, fontSize: 14),
    ),
  );
}
