class AppConfig {
  AppConfig._();

  static const String appName = 'MeloMania';
  static const String duelName = 'MeloDuel';
  static const String slogan = 'Угадай с первой секунды';
  static const String appVersion = '0.0.13';

  static const String githubOwner = 'pskovland007';
  static const String githubRepo = 'MeloMania';
  static const String githubRepoUrl =
      'https://github.com/$githubOwner/$githubRepo';
  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  static const String logFileName = 'melomania.log';
  static const int maxLogLines = 600;
  static const String windowsExeName = 'melomania.exe';
}
