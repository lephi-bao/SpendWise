import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  /// Đổi thành 'DMSans' sau khi thêm font vào `pubspec.yaml` (xem mục 5 bên dưới).
  static const String _fontFamily = 'DMSans';

  static ThemeData get light {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.emeraldPrimary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.emeraldPrimary,
          onPrimary: AppColors.white,
          primaryContainer: AppColors.mintButtonBg,
          onPrimaryContainer: AppColors.emeraldDeep,
          secondary: AppColors.emeraldText,
          onSecondary: AppColors.white,
          secondaryContainer: AppColors.mintAvatarBg,
          onSecondaryContainer: AppColors.emeraldDeep,
          tertiary: AppColors.heroNavy,
          onTertiary: AppColors.white,
          surface: AppColors.lightScaffold,
          onSurface: AppColors.lightInk,
          onSurfaceVariant: AppColors.lightInkMuted,
          surfaceContainerLowest: AppColors.white,
          surfaceContainerLow: AppColors.white,
          surfaceContainer: AppColors.lightCardMuted,
          surfaceContainerHigh: AppColors.lightSurfaceSearch,
          surfaceContainerHighest: AppColors.lightSegmentedBg,
          outline: AppColors.lightFieldBorder,
          outlineVariant: AppColors.lightBorderSubtle,
          error: AppColors.coralWarningText,
          onError: AppColors.white,
          errorContainer: AppColors.coral.background,
          onErrorContainer: AppColors.coralError,
        );

    return _buildTheme(
      colorScheme: colorScheme,
      swColors: SpendWiseColors.light,
      isDark: false,
    );
  }

  static ThemeData get dark {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.emeraldPrimary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppColors.mintDot,
          onPrimary: const Color(0xFF05241A),
          primaryContainer: const Color(0xFF123D32),
          onPrimaryContainer: AppColors.mintSoftText,
          secondary: AppColors.mintIn,
          onSecondary: const Color(0xFF05241A),
          secondaryContainer: const Color(0xFF143A30),
          onSecondaryContainer: AppColors.mintSoftText,
          tertiary: AppColors.darkHero,
          onTertiary: AppColors.white,
          surface: AppColors.darkScaffold,
          onSurface: AppColors.darkInk,
          onSurfaceVariant: AppColors.darkInkMuted,
          surfaceContainerLowest: const Color(0xFF0B202B),
          surfaceContainerLow: AppColors.darkCard,
          surfaceContainer: AppColors.darkCardMuted,
          surfaceContainerHigh: AppColors.darkSurfaceHigh,
          surfaceContainerHighest: const Color(0xFF1D4457),
          outline: AppColors.darkFieldBorder,
          outlineVariant: AppColors.darkBorder,
          error: AppColors.coralOnHero,
          onError: const Color(0xFF3B0B06),
          errorContainer: const Color(0xFF4A1F1B),
          onErrorContainer: const Color(0xFFFFB4AA),
        );

    return _buildTheme(
      colorScheme: colorScheme,
      swColors: SpendWiseColors.dark,
      isDark: true,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required SpendWiseColors swColors,
    required bool isDark,
  }) {
    const tabular = [FontFeature.tabularFigures()];
    final ink = colorScheme.onSurface;
    final muted = colorScheme.onSurfaceVariant;

    final textTheme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 38,
        height: 1.12,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.5,
        color: ink,
        fontFeatures: tabular,
      ),
      headlineMedium: TextStyle(
        fontSize: 25,
        height: 1.15,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.7,
        color: ink,
        fontFeatures: tabular,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: ink,
        fontFeatures: tabular,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.3,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: ink,
        fontFeatures: tabular,
      ),
      titleSmall: TextStyle(
        fontSize: 13,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: ink,
        fontFeatures: tabular,
      ),
      bodyLarge: TextStyle(
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w500,
        color: ink,
        fontFeatures: tabular,
      ),
      bodyMedium: TextStyle(
        fontSize: 13,
        height: 1.4,
        fontWeight: FontWeight.w400,
        color: ink,
        fontFeatures: tabular,
      ),
      bodySmall: TextStyle(
        fontSize: 11,
        height: 1.35,
        fontWeight: FontWeight.w500,
        color: muted,
        fontFeatures: tabular,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      labelMedium: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: muted,
      ),
      labelSmall: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: muted,
      ),
    ).apply(fontFamily: _fontFamily);

    final navActiveColor = isDark
        ? AppColors.mintDot
        : AppColors.emeraldActiveNav;
    final navInactiveColor = isDark
        ? AppColors.darkInkMuted
        : AppColors.lightNavInactive;

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      fontFamily: _fontFamily,
      textTheme: textTheme,
      extensions: [swColors],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: colorScheme.surface,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.headlineMedium?.copyWith(fontSize: 23),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: swColors.cardSurface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: swColors.cardBorder, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 74,
        elevation: 0,
        backgroundColor: isDark ? AppColors.darkCard : AppColors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? navActiveColor : navInactiveColor,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: _fontFamily,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: selected ? navActiveColor : navInactiveColor,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: isDark ? AppColors.mintDot : AppColors.emeraldNavFab,
        foregroundColor: isDark ? const Color(0xFF05241A) : AppColors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          elevation: 0,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          minimumSize: const Size(64, 48),
          side: BorderSide(color: colorScheme.outline),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? AppColors.mintDot : AppColors.emeraldText,
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: colorScheme.surfaceContainerHighest),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? swColors.cardSurface
                : colorScheme.surfaceContainerHighest;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? (isDark ? AppColors.mintDot : const Color(0xFF0C7F5D))
                : muted;
          }),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: swColors.cardSurface,
        selectedColor: isDark ? AppColors.emeraldChart : AppColors.emeraldChip,
        side: BorderSide(color: colorScheme.outline),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: muted,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: swColors.cardSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: TextStyle(color: muted, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: swColors.progressFill,
        linearTrackColor: swColors.progressTrack,
        linearMinHeight: 7,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: swColors.cardSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: swColors.cardSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: DividerThemeData(
        color: swColors.divider,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
