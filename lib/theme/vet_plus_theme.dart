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
/// Valores dos dois temas em `specs/011-dark-mode/data-model.md`.
class VetPlusTokens extends ThemeExtension<VetPlusTokens> {
  const VetPlusTokens({
    required this.brandGreen,
    required this.strongText,
    required this.floatingAction,
    required this.onFloatingAction,
    required this.header,
    required this.onHeader,
    required this.onHeaderMuted,
    required this.headerMark,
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
    required this.errorCircle,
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
  final Color strongText;
  final Color floatingAction;
  final Color onFloatingAction;
  final Color header;
  final Color onHeader;
  final Color onHeaderMuted;
  final Color headerMark;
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
  final Color errorCircle;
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

  /// Tokens do tema atual. Exige o tema do app.
  static VetPlusTokens of(BuildContext context) =>
      Theme.of(context).extension<VetPlusTokens>()!;

  /// Status desconhecido usa o visual neutro de `Fim da Vida`.
  StatusVisual statusVisual(String status) =>
      statusVisuals[status] ?? statusVisuals['Fim da Vida']!;

  /// Tipo desconhecido usa o visual de `Geral`.
  EventVisual eventVisual(String type) =>
      eventTypeVisuals[type] ?? eventTypeVisuals['Geral']!;

  @override
  VetPlusTokens copyWith({
    Color? brandGreen,
    Color? strongText,
    Color? floatingAction,
    Color? onFloatingAction,
    Color? header,
    Color? onHeader,
    Color? onHeaderMuted,
    Color? headerMark,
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
    Color? errorCircle,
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
    strongText: strongText ?? this.strongText,
    floatingAction: floatingAction ?? this.floatingAction,
    onFloatingAction: onFloatingAction ?? this.onFloatingAction,
    header: header ?? this.header,
    onHeader: onHeader ?? this.onHeader,
    onHeaderMuted: onHeaderMuted ?? this.onHeaderMuted,
    headerMark: headerMark ?? this.headerMark,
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
    errorCircle: errorCircle ?? this.errorCircle,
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
      strongText: Color.lerp(strongText, other.strongText, t)!,
      floatingAction: Color.lerp(
        floatingAction,
        other.floatingAction,
        t,
      )!,
      onFloatingAction: Color.lerp(
        onFloatingAction,
        other.onFloatingAction,
        t,
      )!,
      header: Color.lerp(header, other.header, t)!,
      onHeader: Color.lerp(onHeader, other.onHeader, t)!,
      onHeaderMuted: Color.lerp(onHeaderMuted, other.onHeaderMuted, t)!,
      headerMark: Color.lerp(headerMark, other.headerMark, t)!,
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
      errorCircle: Color.lerp(errorCircle, other.errorCircle, t)!,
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
          other.strongText == strongText &&
          other.floatingAction == floatingAction &&
          other.onFloatingAction == onFloatingAction &&
          other.header == header &&
          other.onHeader == onHeader &&
          other.onHeaderMuted == onHeaderMuted &&
          other.headerMark == headerMark &&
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
          other.errorCircle == errorCircle &&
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
    strongText,
    floatingAction,
    onFloatingAction,
    header,
    onHeader,
    onHeaderMuted,
    headerMark,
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
    errorCircle,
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

/// Cores do tema claro, fora do [ColorScheme].
const VetPlusTokens _lightTokens = VetPlusTokens(
  brandGreen: Color(0xFF4FBF8B),
  strongText: Color(0xFF12372A),
  floatingAction: Color(0xFF12372A),
  onFloatingAction: Color(0xFFF6F8F5),
  header: Color(0xFF4FBF8B),
  onHeader: Color(0xFF0F3022),
  onHeaderMuted: Color(0xD90F3022),
  headerMark: Color(0xFF12372A),
  brandBackground: Color(0xFFF6F8F5),
  sealBackground: Color(0xFFE5CDA6),
  sealForeground: Color(0xFF3A2A14),
  onHighlight: Color(0xFF0F3022),
  secondaryAction: Color(0xFF1F6B49),
  avatarBackground: Color(0xFFE3F3EA),
  fieldBorder: Color(0xFF7A9184),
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
  errorCircle: Color(0xFFFBE4E1),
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
      dot: Color(0xFFB86514),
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

/// Cores do tema escuro. É um construtor completo, e não uma cópia alterada do
/// claro, para uma cor esquecida não compilar.
const VetPlusTokens _darkTokens = VetPlusTokens(
  brandGreen: Color(0xFF4FBF8B),
  strongText: Color(0xFFCDE6D9),
  floatingAction: Color(0xFF4FBF8B),
  onFloatingAction: Color(0xFF0F3022),
  header: Color(0xFF12372A),
  onHeader: Color(0xFFE6EEE9),
  onHeaderMuted: Color(0xFFC6D5CD),
  headerMark: Color(0xFF7FD6AC),
  brandBackground: Color(0xFF0E1713),
  sealBackground: Color(0xFF43351D),
  sealForeground: Color(0xFFF0DDBD),
  onHighlight: Color(0xFF0F3022),
  secondaryAction: Color(0xFF7FD6AC),
  avatarBackground: Color(0xFF1E3A2D),
  fieldBorder: Color(0xFF6F877B),
  fieldBorderSubtle: Color(0xFF2B3B33),
  labelText: Color(0xFFE6EEE9),
  hintColor: Color(0xFF9FB0A6),
  sectionLabel: Color(0xFFA9BBB1),
  skeletonBase: Color(0xFF26352D),
  skeletonBone: Color(0xFF2B3B33),
  skeletonPanel: Color(0xFF352C1C),
  skeletonLine: Color(0xFF2B3B33),
  emptyCircle: Color(0xFF1E3A2D),
  emptyIcon: Color(0xFF7FD6AC),
  errorCardBorder: Color(0xFF6B3531),
  errorIcon: Color(0xFFF2A59D),
  errorCircle: Color(0xFF43211E),
  // Translúcido: a foto aparece desfocada por trás do card.
  heroOverlay: Color(0xBF0E1713),
  heroBorder: Color(0xFFFFFFFF),
  onHero: Color(0xFFFFFFFF),
  statusVisuals: <String, StatusVisual>{
    'Disponivel': StatusVisual(
      background: Color(0xFF1B3A2A),
      dot: Color(0xFF6FD3A0),
      text: Color(0xFFCFEBDC),
    ),
    'Lactante': StatusVisual(
      background: Color(0xFF19324A),
      dot: Color(0xFF6CAEE6),
      text: Color(0xFFC9E1F7),
    ),
    'Gravida': StatusVisual(
      background: Color(0xFF46301A),
      dot: Color(0xFFEBA458),
      text: Color(0xFFFADDBD),
    ),
    'Inseminada': StatusVisual(
      background: Color(0xFF34264A),
      dot: Color(0xFFB795E0),
      text: Color(0xFFE3D4F6),
    ),
    'Fim da Vida': StatusVisual(
      background: Color(0xFF303331),
      dot: Color(0xFFA3A7A4),
      text: Color(0xFFDADDDA),
    ),
  },
  eventTypeVisuals: <String, EventVisual>{
    'Nutricional': EventVisual(
      background: Color(0xFF1B3A2A),
      foreground: Color(0xFF8FDDB5),
      icon: Icons.eco,
    ),
    'Reprodutivo': EventVisual(
      background: Color(0xFF34264A),
      foreground: Color(0xFFCDB2EE),
      icon: Icons.favorite_border,
    ),
    'Saúde': EventVisual(
      background: Color(0xFF43211E),
      foreground: Color(0xFFF2A59D),
      icon: Icons.add,
    ),
    'Performance': EventVisual(
      background: Color(0xFF19324A),
      foreground: Color(0xFF9CCBF2),
      icon: Icons.bar_chart,
    ),
    'Geral': EventVisual(
      background: Color(0xFF303331),
      foreground: Color(0xFFD0D4D1),
      icon: Icons.list,
    ),
    'Status': EventVisual(
      background: Color(0xFF173B38),
      foreground: Color(0xFF86D6CE),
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
  /// Family registrada em `pubspec.yaml` (arquivos `Kadwa-Regular`/`Kadwa-Bold`).
  static const String fontFamily = 'Kadawa';

  static const ColorScheme _lightScheme = ColorScheme.light(
    primary: Color(0xFF4FBF8B),
    onPrimary: Color(0xFF0F3022),
    secondary: Color(0xFF4FBF8B),
    onSecondary: Color(0xFF0F3022),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1B2A22),
    error: Color(0xFF8A1F18),
    onError: Color(0xFFFFFFFF),
    outline: Color(0xFF7A9184),
  );

  static const ColorScheme _darkScheme = ColorScheme.dark(
    primary: Color(0xFF4FBF8B),
    onPrimary: Color(0xFF0F3022),
    secondary: Color(0xFF4FBF8B),
    onSecondary: Color(0xFF0F3022),
    surface: Color(0xFF17231D),
    onSurface: Color(0xFFE6EEE9),
    surfaceContainerHighest: Color(0xFF22312A),
    inverseSurface: Color(0xFF2B3B33),
    onInverseSurface: Color(0xFFE6EEE9),
    inversePrimary: Color(0xFF7FD6AC),
    error: Color(0xFFF2A59D),
    onError: Color(0xFF43211E),
    outline: Color(0xFF6F877B),
    outlineVariant: Color(0xFF2B3B33),
  );

  static final ThemeData light = _theme(_lightScheme, _lightTokens);
  static final ThemeData dark = _theme(_darkScheme, _darkTokens);

  static ThemeData _theme(ColorScheme colorScheme, VetPlusTokens tokens) {
    // O verde da marca tem contraste baixo como marcação sobre fundo claro.
    final selected = WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.selected) &&
              !states.contains(WidgetState.disabled)
          ? tokens.secondaryAction
          : null,
    );
    OutlineInputBorder fieldBorder(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.radiusField),
      borderSide: BorderSide(color: color),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.brandBackground,
      fontFamily: fontFamily,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.brandBackground,
        foregroundColor: tokens.labelText,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.floatingAction,
        foregroundColor: tokens.onFloatingAction,
        shape: const StadiumBorder(),
      ),
      radioTheme: RadioThemeData(fillColor: selected),
      checkboxTheme: CheckboxThemeData(
        fillColor: selected,
        checkColor: WidgetStatePropertyAll(colorScheme.surface),
      ),
      // O verde da marca tem contraste baixo como texto sobre fundo claro.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: tokens.secondaryAction),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: fieldBorder(tokens.fieldBorder),
        enabledBorder: fieldBorder(tokens.fieldBorder),
        focusedBorder: fieldBorder(tokens.secondaryAction),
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
}
