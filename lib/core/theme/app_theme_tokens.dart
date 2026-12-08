import 'package:flutter/material.dart';
import 'app_theme_type.dart';
import 'theme_glass.dart';

@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.themeType,
    required this.bgPrimary,
    required this.bgSecondary,
    required this.blobPrimary,
    required this.blobSecondary,
    required this.surface,
    required this.surfaceElevated,
    required this.cardBorder,
    required this.accentPrimary,
    required this.accentSecondary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.textPrimary,
    required this.textSecondary,
    required this.cardRadius,
    required this.buttonRadius,
    required this.glowBlur,
    required this.glowSpread,
    required this.useGlassBlur,
  });

  final AppThemeType themeType;
  final Color bgPrimary;
  final Color bgSecondary;
  final Color blobPrimary;
  final Color blobSecondary;
  final Color surface;
  final Color surfaceElevated;
  final Color cardBorder;
  final Color accentPrimary;
  final Color accentSecondary;
  final Color success;
  final Color warning;
  final Color danger;
  final Color textPrimary;
  final Color textSecondary;
  final double cardRadius;
  final double buttonRadius;
  final double glowBlur;
  final double glowSpread;
  final bool useGlassBlur;

  LinearGradient get accentGradient => LinearGradient(
        colors: [accentPrimary, accentSecondary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  List<BoxShadow> get accentShadow => [
        BoxShadow(
          color: accentPrimary.withValues(alpha: 0.28),
          blurRadius: glowBlur,
          spreadRadius: glowSpread,
        ),
      ];

  static AppThemeTokens of(BuildContext context) {
    return Theme.of(context).extension<AppThemeTokens>() ?? glassThemeTokens;
  }

  @override
  AppThemeTokens copyWith({
    AppThemeType? themeType,
    Color? bgPrimary,
    Color? bgSecondary,
    Color? blobPrimary,
    Color? blobSecondary,
    Color? surface,
    Color? surfaceElevated,
    Color? cardBorder,
    Color? accentPrimary,
    Color? accentSecondary,
    Color? success,
    Color? warning,
    Color? danger,
    Color? textPrimary,
    Color? textSecondary,
    double? cardRadius,
    double? buttonRadius,
    double? glowBlur,
    double? glowSpread,
    bool? useGlassBlur,
  }) {
    return AppThemeTokens(
      themeType: themeType ?? this.themeType,
      bgPrimary: bgPrimary ?? this.bgPrimary,
      bgSecondary: bgSecondary ?? this.bgSecondary,
      blobPrimary: blobPrimary ?? this.blobPrimary,
      blobSecondary: blobSecondary ?? this.blobSecondary,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      cardBorder: cardBorder ?? this.cardBorder,
      accentPrimary: accentPrimary ?? this.accentPrimary,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      cardRadius: cardRadius ?? this.cardRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      glowBlur: glowBlur ?? this.glowBlur,
      glowSpread: glowSpread ?? this.glowSpread,
      useGlassBlur: useGlassBlur ?? this.useGlassBlur,
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      themeType: t < 0.5 ? themeType : other.themeType,
      bgPrimary: Color.lerp(bgPrimary, other.bgPrimary, t)!,
      bgSecondary: Color.lerp(bgSecondary, other.bgSecondary, t)!,
      blobPrimary: Color.lerp(blobPrimary, other.blobPrimary, t)!,
      blobSecondary: Color.lerp(blobSecondary, other.blobSecondary, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      accentPrimary: Color.lerp(accentPrimary, other.accentPrimary, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
      buttonRadius: buttonRadius + (other.buttonRadius - buttonRadius) * t,
      glowBlur: glowBlur + (other.glowBlur - glowBlur) * t,
      glowSpread: glowSpread + (other.glowSpread - glowSpread) * t,
      useGlassBlur: t < 0.5 ? useGlassBlur : other.useGlassBlur,
    );
  }
}
