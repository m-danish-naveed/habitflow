import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_spacing.dart';
import 'app_tokens.dart';

/// Builds the app's Material 3 theme for both light and dark mode from tokens.
class AppTheme {
  const AppTheme._();

  /// Warm paper look used when the phone is in light mode.
  static ThemeData get light => _buildTheme(AppTokens.light, Brightness.light);

  /// Warm charcoal look used when the phone is in dark mode.
  static ThemeData get dark => _buildTheme(AppTokens.dark, Brightness.dark);

  /// Adds tabular figures to counts and percentages so digits do not jitter.
  static TextStyle tabular(TextStyle style) {
    return style.copyWith(
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }

  static ThemeData _buildTheme(AppTokens tokens, Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;

    // Colour scheme: explicit so no generated lavender/indigo tones sneak in.
    final ColorScheme colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.primary,
      onPrimary: tokens.onPrimary,
      secondary: tokens.inkMuted,
      onSecondary: tokens.background,
      error: tokens.error,
      onError: tokens.background,
      surface: tokens.surface,
      onSurface: tokens.ink,
      primaryContainer: tokens.primarySoft,
      onPrimaryContainer: tokens.onPrimarySoft,
      surfaceContainerLowest: tokens.surface,
      surfaceContainerLow: tokens.surface,
      surfaceContainer: tokens.surface,
      surfaceContainerHigh: tokens.surfaceMuted,
      surfaceContainerHighest: tokens.surfaceMuted,
      outline: tokens.inkMuted,
      outlineVariant: tokens.border,
      inverseSurface: tokens.ink,
      onInverseSurface: tokens.background,
    );

    // Typography: Fraunces for editorial headings, DM Sans for everything else.
    TextStyle display(double fontSize, double lineHeight) {
      return GoogleFonts.fraunces(
        fontSize: fontSize,
        height: lineHeight / fontSize,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        color: tokens.ink,
      );
    }

    final TextTheme baseText = GoogleFonts.dmSansTextTheme(
      ThemeData(brightness: brightness).textTheme,
    ).apply(bodyColor: tokens.ink, displayColor: tokens.ink);

    final TextTheme textTheme = baseText.copyWith(
      displayLarge: display(34, 40),
      displayMedium: display(30, 36),
      headlineMedium: display(26, 32),
      titleLarge: GoogleFonts.dmSans(
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w700,
        color: tokens.ink,
      ),
      titleMedium: GoogleFonts.dmSans(
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w700,
        color: tokens.ink,
      ),
      bodyLarge: GoogleFonts.dmSans(
        fontSize: 16,
        height: 24 / 16,
        color: tokens.ink,
      ),
      bodyMedium: GoogleFonts.dmSans(
        fontSize: 14,
        height: 20 / 14,
        color: tokens.ink,
      ),
      labelLarge: GoogleFonts.dmSans(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: tokens.ink,
      ),
      labelSmall: GoogleFonts.dmSans(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        color: tokens.inkMuted,
      ),
    );

    // Surfaces: flat paper, no raised cards, hairline borders.
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.background,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      splashFactory: InkRipple.splashFactory,

      // Top bars blend into the page; only the small status bar icons change.
      appBarTheme: AppBarThemeData(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: tokens.background,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),

      // Cards are flat surfaces with a 1 px border and no margin.
      cardTheme: CardThemeData(
        elevation: 0,
        color: tokens.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: BorderSide(color: tokens.border),
        ),
      ),

      // One tall primary action, one bordered secondary, quiet text buttons.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: tokens.primary,
          foregroundColor: tokens.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.button),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          backgroundColor: tokens.surface,
          foregroundColor: tokens.ink,
          side: BorderSide(color: tokens.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.button),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: tokens.ink,
          side: BorderSide(color: tokens.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.button),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.primary,
          textStyle: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Inputs: flat surface, hairline border, terracotta focus ring.
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: tokens.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Gap.x16,
          vertical: Gap.x16,
        ),
        labelStyle: GoogleFonts.dmSans(color: tokens.inkMuted),
        hintStyle: GoogleFonts.dmSans(color: tokens.inkFaint),
        prefixIconColor: tokens.inkMuted,
        suffixIconColor: tokens.inkMuted,
        errorStyle: GoogleFonts.dmSans(color: tokens.error),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.input),
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.input),
          borderSide: BorderSide(color: tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.input),
          borderSide: BorderSide(color: tokens.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.input),
          borderSide: BorderSide(color: tokens.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.input),
          borderSide: BorderSide(color: tokens.error, width: 1.5),
        ),
      ),

      // Chips identify categories; selection uses the soft terracotta pair.
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surface,
        selectedColor: tokens.primarySoft,
        checkmarkColor: tokens.onPrimarySoft,
        showCheckmark: false,
        side: BorderSide(color: tokens.border),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.x12,
          vertical: Gap.x8,
        ),
        labelStyle: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: tokens.ink,
        ),
        secondaryLabelStyle: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: tokens.onPrimarySoft,
        ),
      ),

      // Segmented controls: soft selected fill, hairline border.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>(
            (Set<WidgetState> states) => states.contains(WidgetState.selected)
                ? tokens.primarySoft
                : tokens.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith<Color>(
            (Set<WidgetState> states) => states.contains(WidgetState.selected)
                ? tokens.onPrimarySoft
                : tokens.ink,
          ),
          side: WidgetStateProperty.all<BorderSide>(
            BorderSide(color: tokens.border),
          ),
          shape: WidgetStateProperty.all<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.button),
            ),
          ),
          textStyle: WidgetStateProperty.all<TextStyle>(
            GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),

      // Switches: terracotta track when on.
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? tokens.onPrimary
              : tokens.inkMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? tokens.primary
              : tokens.surfaceMuted,
        ),
        trackOutlineColor: WidgetStateProperty.all<Color>(tokens.border),
      ),

      // Bottom navigation: page-coloured, no pill, labels always visible.
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: tokens.background,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
          (Set<WidgetState> states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? tokens.primary
                : tokens.inkMuted,
            size: 24,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
          (Set<WidgetState> states) => GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? tokens.primary
                : tokens.inkMuted,
          ),
        ),
      ),

      // Floating button: one round terracotta action.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.primary,
        foregroundColor: tokens.onPrimary,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 2,
        highlightElevation: 2,
        shape: const CircleBorder(),
      ),

      // Snackbars: ink panel, cream text, terracotta action.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.ink,
        contentTextStyle: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: tokens.background,
        ),
        actionTextColor: tokens.primarySoft,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.button),
        ),
      ),

      // Dialogs and sheets stay flat paper with the larger radii.
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.dialog),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: tokens.inkMuted,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        modalBackgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: tokens.border,
        dragHandleSize: const Size(40, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(Radii.sheet),
          ),
        ),
      ),

      // Hairlines separate rows without adding visual weight.
      dividerTheme: DividerThemeData(
        color: tokens.border,
        thickness: 1,
        space: 1,
      ),

      listTileTheme: ListTileThemeData(
        iconColor: tokens.inkMuted,
        textColor: tokens.ink,
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          color: tokens.inkMuted,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.x16),
      ),

      // Progress bars sit on a muted track and fill with terracotta.
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.primary,
        linearTrackColor: tokens.surfaceMuted,
        circularTrackColor: tokens.surfaceMuted,
      ),
    );
  }
}
