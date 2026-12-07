enum AppThemeType {
  glass,
  neon,
  vinyl;

  String get id => name;

  String get title => switch (this) {
        AppThemeType.glass => 'Стекло',
        AppThemeType.neon => 'Неон',
        AppThemeType.vinyl => 'Винил',
      };

  String get subtitle => switch (this) {
        AppThemeType.glass => 'Современное стекло',
        AppThemeType.neon => 'Тёмный неон',
        AppThemeType.vinyl => 'Студийный винил',
      };

  static AppThemeType fromId(String? value) {
    return AppThemeType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AppThemeType.glass,
    );
  }
}
