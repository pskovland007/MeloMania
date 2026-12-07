import 'package:flutter/material.dart';
import '../storage/settings_store.dart';
import 'app_theme_tokens.dart';
import 'app_theme_type.dart';
import 'theme_glass.dart';
import 'theme_neon.dart';
import 'theme_vinyl.dart';

class ThemeManager extends ChangeNotifier {
  ThemeManager(this._settings) {
    _currentType = _settings.themeType;
    _settings.addListener(_onSettingsChanged);
  }

  final SettingsStore _settings;
  late AppThemeType _currentType;

  AppThemeType get currentType => _currentType;
  AppThemeTokens get tokens => tokensFor(_currentType);
  ThemeData get themeData => buildThemeData(tokens);

  static AppThemeTokens tokensFor(AppThemeType type) => switch (type) {
        AppThemeType.glass => glassThemeTokens,
        AppThemeType.neon => neonThemeTokens,
        AppThemeType.vinyl => vinylThemeTokens,
      };

  Future<void> setTheme(AppThemeType type) async {
    if (_currentType == type) return;
    _currentType = type;
    notifyListeners();
    await _settings.setThemeType(type);
  }

  void _onSettingsChanged() {
    if (_settings.themeType != _currentType) {
      _currentType = _settings.themeType;
      notifyListeners();
    }
  }

  ThemeData buildThemeData(AppThemeTokens t) {
    final scheme = ColorScheme.dark(
      primary: t.accentPrimary,
      secondary: t.accentSecondary,
      surface: t.bgSecondary,
      error: t.danger,
      onPrimary: Colors.black,
      onSecondary: Colors.white,
      onSurface: t.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.bgPrimary,
      extensions: [t],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: t.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: t.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.cardRadius),
          side: BorderSide(color: t.cardBorder),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.bgSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.cardRadius),
          side: BorderSide(color: t.cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.bgPrimary.withValues(alpha: 0.55),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.buttonRadius),
          borderSide: BorderSide(color: t.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.buttonRadius),
          borderSide: BorderSide(color: t.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.buttonRadius),
          borderSide: BorderSide(color: t.accentPrimary, width: 1.6),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: t.cardBorder.withValues(alpha: 0.5),
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.bgSecondary,
        contentTextStyle: TextStyle(color: t.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: t.cardBorder),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }
}
