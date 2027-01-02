import 'package:flutter/material.dart';

class CategoryTone {
  const CategoryTone({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

/// Bảng màu thô trích xuất trực tiếp từ thiết kế Figma / CSS.
class AppColors {
  AppColors._();

  // Brand & Accents
  static const Color heroNavy = Color(0xFF0C2C3C);
  static const Color emeraldPrimary = Color(0xFF0C956B);
  static const Color emeraldNavFab = Color(0xFF0D9C70);
  static const Color emeraldChip = Color(0xFF108864);
  static const Color emeraldActiveNav = Color(0xFF118461);
  static const Color emeraldText = Color(0xFF15946C);
  static const Color emeraldDeep = Color(0xFF097554);
  static const Color emeraldChart = Color(0xFF18A677);
  static const Color emeraldProgress = Color(0xFF1DAD7B);
  static const Color mintDot = Color(0xFF25D398);
  static const Color mintRing = Color(0xFF2BD29A);
  static const Color mintIn = Color(0xFF4DE0AE);
  static const Color mintSoftText = Color(0xFF6CE3BA);

  // Soft Mint Surfaces
  static const Color mintAvatarBg = Color(0xFFDFF5EC);
  static const Color mintAvatarRing = Color(0xFFD4E5DF);
  static const Color mintButtonBg = Color(0xFFE8F6F1);
  static const Color mintInsightBg = Color(0xFFEEF8F5);
  static const Color mintInsightBorder = Color(0xFFDFF1EB);
  static const Color mintInsightIconBg = Color(0xFFCFEEE3);
  static const Color chartBarMuted = Color(0xFFDBE6E2);

  // Semantic (Expense / Warning / Error)
  static const Color coralOnHero = Color(0xFFFF8C7E);
  static const Color coralWarning = Color(0xFFEE8269);
  static const Color coralWarningText = Color(0xFFDF735E);
  static const Color coralError = Color(0xFFD15C51);

  // Light Neutrals
  static const Color white = Color(0xFFFFFFFF);
  static const Color shellBg = Color(0xFFEDF1F3);
  static const Color lightScaffold = Color(0xFFFAFBFB);
  static const Color lightCardMuted = Color(0xFFF6F8F8);
  static const Color lightSurfaceSearch = Color(0xFFF2F5F5);
  static const Color lightSegmentedBg = Color(0xFFEBEFEF);
  static const Color lightProgressTrack = Color(0xFFE4E9E8);
  static const Color lightBorder = Color(0xFFEAEEEE);
  static const Color lightBorderSubtle = Color(0xFFEEF1F1);
  static const Color lightFieldBorder = Color(0xFFE4E9EB);
  static const Color lightNavBorder = Color(0xFFE9EDEF);
  static const Color lightDivider = Color(0xFFF0F2F3);
  static const Color lightInk = Color(0xFF0B1F34);
  static const Color lightInkSecondary = Color(0xFF334856);
  static const Color lightInkMuted = Color(0xFF7A8793);
  static const Color lightNavInactive = Color(0xFF9AA4AC);
  static const Color heroMutedText = Color(0xFFAAC0C8);

  // Dark Neutrals (mở rộng hài hòa từ heroNavy #0C2C3C)
  static const Color darkScaffold = Color(0xFF081922);
  static const Color darkHero = Color(0xFF0C2C3C);
  static const Color darkCard = Color(0xFF0F2A38);
  static const Color darkCardMuted = Color(0xFF133242);
  static const Color darkSurfaceHigh = Color(0xFF173B4D);
  static const Color darkBorder = Color(0xFF1F3B4A);
  static const Color darkFieldBorder = Color(0xFF274A5C);
  static const Color darkDivider = Color(0xFF1A3341);
  static const Color darkInk = Color(0xFFEDF3F5);
  static const Color darkInkMuted = Color(0xFF9DB5BD);

  // 8 cặp màu pastel danh mục từ CSS (.category-icon.*)
  static const CategoryTone coral = CategoryTone(
    background: Color(0xFFFFF0EB),
    foreground: Color(0xFFEF785B),
  );
  static const CategoryTone blue = CategoryTone(
    background: Color(0xFFE9F3FF),
    foreground: Color(0xFF4D8EDB),
  );
  static const CategoryTone purple = CategoryTone(
    background: Color(0xFFF0EBFF),
    foreground: Color(0xFF7C62D5),
  );
  static const CategoryTone yellow = CategoryTone(
    background: Color(0xFFFFF6D9),
    foreground: Color(0xFFD49B19),
  );
  static const CategoryTone pink = CategoryTone(
    background: Color(0xFFFFEAF0),
    foreground: Color(0xFFD96A8A),
  );
  static const CategoryTone cyan = CategoryTone(
    background: Color(0xFFE4F8F9),
    foreground: Color(0xFF29999C),
  );
  static const CategoryTone grey = CategoryTone(
    background: Color(0xFFEDF1F3),
    foreground: Color(0xFF65727D),
  );
  static const CategoryTone green = CategoryTone(
    background: Color(0xFFE2F6EF),
    foreground: Color(0xFF168B66),
  );

  /// Trả về cặp màu nền + icon khớp đúng mã hex trong thiết kế.
  /// Ở Dark Mode tự động chuyển sang nền trong suốt dịu mắt.
  static CategoryTone categoryToneFor(Color foreground, {bool isDark = false}) {
    if (isDark) {
      return CategoryTone(
        background: foreground.withValues(alpha: 0.18),
        foreground: foreground,
      );
    }

    final map = <int, Color>{
      0xFFEF785B: coral.background,
      0xFFEF755B: coral.background,
      0xFF4D8EDB: blue.background,
      0xFF4C90DD: blue.background,
      0xFF7C62D5: purple.background,
      0xFF805FD0: purple.background,
      0xFFD49B19: yellow.background,
      0xFFD7A126: yellow.background,
      0xFFD96A8A: pink.background,
      0xFF29999C: cyan.background,
      0xFF65727D: grey.background,
      0xFF168B66: green.background,
    };

    return CategoryTone(
      background:
          map[foreground.toARGB32()] ?? foreground.withValues(alpha: 0.14),
      foreground: foreground,
    );
  }
}

/// Token mở rộng gắn vào ThemeData để truy cập qua `context.swColors`.
@immutable
class SpendWiseColors extends ThemeExtension<SpendWiseColors> {
  const SpendWiseColors({
    required this.heroSurface,
    required this.heroOnSurface,
    required this.heroMuted,
    required this.heroDivider,
    required this.income,
    required this.incomeSoft,
    required this.incomeOnHero,
    required this.incomeOnHeroBg,
    required this.expenseOnHero,
    required this.expenseOnHeroBg,
    required this.warning,
    required this.warningText,
    required this.chartHighlight,
    required this.chartBarMuted,
    required this.progressTrack,
    required this.progressFill,
    required this.cardSurface,
    required this.cardMuted,
    required this.cardBorder,
    required this.divider,
    required this.avatarBg,
    required this.avatarFg,
    required this.avatarRing,
    required this.insightBg,
    required this.insightBorder,
    required this.insightIconBg,
    required this.notificationDot,
  });

  final Color heroSurface;
  final Color heroOnSurface;
  final Color heroMuted;
  final Color heroDivider;
  final Color income;
  final Color incomeSoft;
  final Color incomeOnHero;
  final Color incomeOnHeroBg;
  final Color expenseOnHero;
  final Color expenseOnHeroBg;
  final Color warning;
  final Color warningText;
  final Color chartHighlight;
  final Color chartBarMuted;
  final Color progressTrack;
  final Color progressFill;
  final Color cardSurface;
  final Color cardMuted;
  final Color cardBorder;
  final Color divider;
  final Color avatarBg;
  final Color avatarFg;
  final Color avatarRing;
  final Color insightBg;
  final Color insightBorder;
  final Color insightIconBg;
  final Color notificationDot;

  static const SpendWiseColors light = SpendWiseColors(
    heroSurface: AppColors.heroNavy,
    heroOnSurface: AppColors.white,
    heroMuted: AppColors.heroMutedText,
    heroDivider: Color(0x1FFFFFFF), // rgba(255,255,255,0.12)
    income: AppColors.emeraldText,
    incomeSoft: Color(0xFFE2F6EF),
    incomeOnHero: AppColors.mintIn,
    incomeOnHeroBg: Color(0x2125D398), // rgba(37,211,152,0.13)
    expenseOnHero: AppColors.coralOnHero,
    expenseOnHeroBg: Color(0x21FF7665), // rgba(255,118,101,0.13)
    warning: AppColors.coralWarning,
    warningText: AppColors.coralWarningText,
    chartHighlight: AppColors.emeraldChart,
    chartBarMuted: AppColors.chartBarMuted,
    progressTrack: AppColors.lightProgressTrack,
    progressFill: AppColors.emeraldProgress,
    cardSurface: AppColors.white,
    cardMuted: AppColors.lightCardMuted,
    cardBorder: AppColors.lightBorder,
    divider: AppColors.lightDivider,
    avatarBg: AppColors.mintAvatarBg,
    avatarFg: AppColors.emeraldDeep,
    avatarRing: AppColors.mintAvatarRing,
    insightBg: AppColors.mintInsightBg,
    insightBorder: AppColors.mintInsightBorder,
    insightIconBg: AppColors.mintInsightIconBg,
    notificationDot: AppColors.mintDot,
  );

  static const SpendWiseColors dark = SpendWiseColors(
    heroSurface: AppColors.darkHero,
    heroOnSurface: AppColors.white,
    heroMuted: AppColors.darkInkMuted,
    heroDivider: Color(0x24FFFFFF),
    income: AppColors.mintIn,
    incomeSoft: Color(0xFF123A30),
    incomeOnHero: AppColors.mintIn,
    incomeOnHeroBg: Color(0x2625D398),
    expenseOnHero: AppColors.coralOnHero,
    expenseOnHeroBg: Color(0x26FF7665),
    warning: Color(0xFFFF947D),
    warningText: Color(0xFFFFA391),
    chartHighlight: AppColors.mintRing,
    chartBarMuted: Color(0xFF213B47),
    progressTrack: Color(0xFF1D3542),
    progressFill: AppColors.mintRing,
    cardSurface: AppColors.darkCard,
    cardMuted: AppColors.darkCardMuted,
    cardBorder: AppColors.darkBorder,
    divider: AppColors.darkDivider,
    avatarBg: Color(0xFF143B32),
    avatarFg: AppColors.mintIn,
    avatarRing: Color(0xFF245348),
    insightBg: Color(0xFF10322C),
    insightBorder: Color(0xFF1F4A41),
    insightIconBg: Color(0xFF18443A),
    notificationDot: AppColors.mintDot,
  );

  @override
  SpendWiseColors copyWith({
    Color? heroSurface,
    Color? heroOnSurface,
    Color? heroMuted,
    Color? heroDivider,
    Color? income,
    Color? incomeSoft,
    Color? incomeOnHero,
    Color? incomeOnHeroBg,
    Color? expenseOnHero,
    Color? expenseOnHeroBg,
    Color? warning,
    Color? warningText,
    Color? chartHighlight,
    Color? chartBarMuted,
    Color? progressTrack,
    Color? progressFill,
    Color? cardSurface,
    Color? cardMuted,
    Color? cardBorder,
    Color? divider,
    Color? avatarBg,
    Color? avatarFg,
    Color? avatarRing,
    Color? insightBg,
    Color? insightBorder,
    Color? insightIconBg,
    Color? notificationDot,
  }) {
    return SpendWiseColors(
      heroSurface: heroSurface ?? this.heroSurface,
      heroOnSurface: heroOnSurface ?? this.heroOnSurface,
      heroMuted: heroMuted ?? this.heroMuted,
      heroDivider: heroDivider ?? this.heroDivider,
      income: income ?? this.income,
      incomeSoft: incomeSoft ?? this.incomeSoft,
      incomeOnHero: incomeOnHero ?? this.incomeOnHero,
      incomeOnHeroBg: incomeOnHeroBg ?? this.incomeOnHeroBg,
      expenseOnHero: expenseOnHero ?? this.expenseOnHero,
      expenseOnHeroBg: expenseOnHeroBg ?? this.expenseOnHeroBg,
      warning: warning ?? this.warning,
      warningText: warningText ?? this.warningText,
      chartHighlight: chartHighlight ?? this.chartHighlight,
      chartBarMuted: chartBarMuted ?? this.chartBarMuted,
      progressTrack: progressTrack ?? this.progressTrack,
      progressFill: progressFill ?? this.progressFill,
      cardSurface: cardSurface ?? this.cardSurface,
      cardMuted: cardMuted ?? this.cardMuted,
      cardBorder: cardBorder ?? this.cardBorder,
      divider: divider ?? this.divider,
      avatarBg: avatarBg ?? this.avatarBg,
      avatarFg: avatarFg ?? this.avatarFg,
      avatarRing: avatarRing ?? this.avatarRing,
      insightBg: insightBg ?? this.insightBg,
      insightBorder: insightBorder ?? this.insightBorder,
      insightIconBg: insightIconBg ?? this.insightIconBg,
      notificationDot: notificationDot ?? this.notificationDot,
    );
  }

  @override
  SpendWiseColors lerp(
    covariant ThemeExtension<SpendWiseColors>? other,
    double t,
  ) {
    if (other is! SpendWiseColors) return this;
    return SpendWiseColors(
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      heroOnSurface: Color.lerp(heroOnSurface, other.heroOnSurface, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      heroDivider: Color.lerp(heroDivider, other.heroDivider, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeSoft: Color.lerp(incomeSoft, other.incomeSoft, t)!,
      incomeOnHero: Color.lerp(incomeOnHero, other.incomeOnHero, t)!,
      incomeOnHeroBg: Color.lerp(incomeOnHeroBg, other.incomeOnHeroBg, t)!,
      expenseOnHero: Color.lerp(expenseOnHero, other.expenseOnHero, t)!,
      expenseOnHeroBg: Color.lerp(expenseOnHeroBg, other.expenseOnHeroBg, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      chartHighlight: Color.lerp(chartHighlight, other.chartHighlight, t)!,
      chartBarMuted: Color.lerp(chartBarMuted, other.chartBarMuted, t)!,
      progressTrack: Color.lerp(progressTrack, other.progressTrack, t)!,
      progressFill: Color.lerp(progressFill, other.progressFill, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      cardMuted: Color.lerp(cardMuted, other.cardMuted, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      avatarBg: Color.lerp(avatarBg, other.avatarBg, t)!,
      avatarFg: Color.lerp(avatarFg, other.avatarFg, t)!,
      avatarRing: Color.lerp(avatarRing, other.avatarRing, t)!,
      insightBg: Color.lerp(insightBg, other.insightBg, t)!,
      insightBorder: Color.lerp(insightBorder, other.insightBorder, t)!,
      insightIconBg: Color.lerp(insightIconBg, other.insightIconBg, t)!,
      notificationDot: Color.lerp(notificationDot, other.notificationDot, t)!,
    );
  }
}

/// Extension an toàn kể cả trong widget test không bọc `AppTheme`.
extension SpendWiseThemeContext on BuildContext {
  SpendWiseColors get swColors {
    final theme = Theme.of(this);
    return theme.extension<SpendWiseColors>() ??
        (theme.brightness == Brightness.dark
            ? SpendWiseColors.dark
            : SpendWiseColors.light);
  }
}
