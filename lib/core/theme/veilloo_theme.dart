import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette Veillo Campus : vert profond, terre cuite, ivoire.
abstract final class VeillooColors {
  // Verts
  static const primary = Color(0xFF0F4C3A);
  static const primaryDeep = Color(0xFF0B3A2C);
  static const primarySoft = Color(0xFF1F6B54);
  static const onPrimary = Color(0xFFFBF7F0);

  // Orange (décor #E8772E, texte WCAG AA #B4530F en clair / #F29B63 en sombre)
  static const secondary = Color(0xFFE8772E);
  static const secondaryText = Color(0xFFB4530F);
  static const onSecondary = Color(0xFFFFFFFF);
  static const secondarySoft = Color(0xFFF29B63);
  static const accent = Color(0xFFE8772E);
  static const onAccent = Color(0xFFFFFFFF);

  static Color orangeText(Brightness brightness) =>
      brightness == Brightness.dark ? secondarySoft : secondaryText;

  // Fond ivoire & texte
  static const backgroundLight = Color(0xFFFBF7F0);
  static const cardLight = Color(0xFFFFFFFF);
  static const foregroundLight = Color(0xFF14201C);
  static const mutedForeground = Color(0xFF4A5953);
  static const borderLight = Color(0xFFE2D9C8);
  static const surfaceMutedLight = Color(0xFFF1E9DA);

  // Ocre (accents ponctuels)
  static const ochre = Color(0xFFB4530F);

  static const destructive = Color(0xFFB91C1C);

  // Sombre : vert nuit
  static const backgroundDark = Color(0xFF0E1814);
  static const foregroundDark = Color(0xFFFBF7F0);
  static const cardDark = Color(0xFF15241E);
  static const borderDark = Color(0xFF283D34);
  static const surfaceDark = Color(0xFF1B2E26);
  static const onDarkPrimary = Color(0xFF0E2119);
}

abstract final class VeillooTheme {
  static const _radius = 10.0;
  static const _radiusLarge = 14.0;

  static TextTheme _editorialTextTheme(Brightness brightness) {
    final base = brightness == Brightness.light
        ? ThemeData.light(useMaterial3: true).textTheme
        : ThemeData.dark(useMaterial3: true).textTheme;

    // Titres : Newsreader, serif éditoriale. Textes : Roboto, très lisible.
    TextTheme text = GoogleFonts.newsreaderTextTheme(base);
    text = GoogleFonts.robotoTextTheme(text);

    TextStyle? serif(TextStyle? s, double weight, double spacing) =>
        GoogleFonts.newsreader(
          textStyle: s?.copyWith(
            fontWeight: FontWeight.values[(weight / 100).round() - 1],
            letterSpacing: spacing,
          ),
        );

    return text.copyWith(
      displayLarge: serif(text.displayLarge, 700, -0.8),
      displayMedium: serif(text.displayMedium, 700, -0.6),
      displaySmall: serif(text.displaySmall, 700, -0.4),
      headlineLarge: serif(text.headlineLarge, 700, -0.4),
      headlineMedium: serif(text.headlineMedium, 700, -0.3),
      headlineSmall: serif(text.headlineSmall, 700, -0.2),
      titleLarge: serif(text.titleLarge, 700, -0.1),
      titleMedium: serif(text.titleMedium, 600, 0),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      bodyLarge: text.bodyLarge?.copyWith(height: 1.55),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.55),
      bodySmall: text.bodySmall?.copyWith(height: 1.45),
      labelLarge: text.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
      labelMedium: text.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      labelSmall: text.labelSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
      ),
    );
  }

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required Color background,
    required Color card,
    required Color cardBorder,
    required Color foreground,
    required Color divider,
  }) {
    final textTheme = _editorialTextTheme(brightness);
    final isLight = brightness == Brightness.light;

    OutlineInputBorder inputBorder(Color color, double width) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
          side: BorderSide(color: cardBorder),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: background,
        foregroundColor: foreground,
        titleTextStyle: GoogleFonts.newsreader(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 70,
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: isLight ? 0.12 : 0.22),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected
                ? scheme.primary
                : scheme.onSurfaceVariant.withValues(alpha: 0.9),
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.roboto(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: inputBorder(cardBorder, 1),
        enabledBorder: inputBorder(cardBorder, 1),
        focusedBorder: inputBorder(scheme.primary, 1.6),
        errorBorder: inputBorder(scheme.error, 1.2),
        focusedErrorBorder: inputBorder(scheme.error, 1.6),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: scheme.primary,
        side: BorderSide(color: cardBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        labelStyle: GoogleFonts.roboto(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
        secondaryLabelStyle: GoogleFonts.roboto(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onPrimary,
        ),
        checkmarkColor: scheme.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          textStyle: GoogleFonts.roboto(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.45)),
          textStyle: GoogleFonts.roboto(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isLight ? VeillooColors.secondaryText : scheme.secondary,
          textStyle: GoogleFonts.roboto(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isLight ? VeillooColors.primaryDeep : card,
        contentTextStyle: GoogleFonts.roboto(color: const Color(0xFFFBF7EC)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(_radiusLarge)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: divider,
        space: 1,
        thickness: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: VeillooColors.primary,
      onPrimary: VeillooColors.onPrimary,
      primaryContainer: Color(0xFFDCE8DF),
      onPrimaryContainer: VeillooColors.primaryDeep,
      secondary: VeillooColors.secondary,
      onSecondary: VeillooColors.onSecondary,
      secondaryContainer: Color(0xFFF3DFD4),
      onSecondaryContainer: Color(0xFF5C2A14),
      tertiary: VeillooColors.ochre,
      onTertiary: VeillooColors.onPrimary,
      error: VeillooColors.destructive,
      onError: Colors.white,
      errorContainer: Color(0xFFF5DAD5),
      onErrorContainer: Color(0xFF5C1A13),
      surface: VeillooColors.cardLight,
      onSurface: VeillooColors.foregroundLight,
      onSurfaceVariant: VeillooColors.mutedForeground,
      outline: Color(0xFF8D9289),
      outlineVariant: VeillooColors.borderLight,
      surfaceContainerHighest: VeillooColors.surfaceMutedLight,
      surfaceContainerHigh: Color(0xFFF2EBDB),
      surfaceContainer: Color(0xFFF9F4EA),
      surfaceContainerLow: Color(0xFFFCF8F0),
    );

    return _build(
      brightness: Brightness.light,
      scheme: scheme,
      background: VeillooColors.backgroundLight,
      card: VeillooColors.cardLight,
      cardBorder: VeillooColors.borderLight,
      foreground: VeillooColors.foregroundLight,
      divider: VeillooColors.borderLight,
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF9AC4A9),
      onPrimary: VeillooColors.onDarkPrimary,
      primaryContainer: Color(0xFF21402F),
      onPrimaryContainer: Color(0xFFD7EBDD),
      secondary: Color(0xFFE08A60),
      onSecondary: Color(0xFF3A1809),
      secondaryContainer: Color(0xFF4A2A1C),
      onSecondaryContainer: Color(0xFFF6DDD0),
      tertiary: Color(0xFFD9A857),
      onTertiary: Color(0xFF3A2606),
      error: Color(0xFFE58A7E),
      onError: Color(0xFF3A0B06),
      errorContainer: Color(0xFF4D1F19),
      onErrorContainer: Color(0xFFF7D7D2),
      surface: VeillooColors.cardDark,
      onSurface: VeillooColors.foregroundDark,
      onSurfaceVariant: Color(0xFFB9C3BA),
      outline: Color(0xFF8A988F),
      outlineVariant: VeillooColors.borderDark,
      surfaceContainerHighest: VeillooColors.surfaceDark,
      surfaceContainerHigh: Color(0xFF22362B),
      surfaceContainer: Color(0xFF1A2A22),
      surfaceContainerLow: Color(0xFF15231C),
    );

    return _build(
      brightness: Brightness.dark,
      scheme: scheme,
      background: VeillooColors.backgroundDark,
      card: VeillooColors.cardDark,
      cardBorder: VeillooColors.borderDark,
      foreground: VeillooColors.foregroundDark,
      divider: VeillooColors.borderDark,
    );
  }
}
