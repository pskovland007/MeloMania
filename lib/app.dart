import 'package:flutter/material.dart';
import 'core/config/app_config.dart';
import 'core/storage/settings_store.dart';
import 'core/theme/theme_manager.dart';
import 'core/updater/github_release_api.dart';
import 'data/providers/provider_registry.dart';
import 'ui/screens/home_screen.dart';
import 'ui/widgets/update_dialog.dart';

class MeloManiaApp extends StatefulWidget {
  const MeloManiaApp({
    super.key,
    required this.settings,
    required this.themeManager,
  });

  final SettingsStore settings;
  final ThemeManager themeManager;

  @override
  State<MeloManiaApp> createState() => _MeloManiaAppState();
}

class _MeloManiaAppState extends State<MeloManiaApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _releaseApi = GitHubReleaseApi();
  late final ProviderRegistry _registry;

  @override
  void initState() {
    super.initState();
    _registry = ProviderRegistry(widget.settings);
    if (widget.settings.autoCheckUpdates) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _silentUpdateCheck());
    }
  }

  Future<void> _silentUpdateCheck() async {
    final result = await _releaseApi.checkForUpdates();
    if (result.status != UpdateCheckStatus.updateAvailable || result.release == null) {
      return;
    }
    final navContext = _navigatorKey.currentContext;
    if (navContext == null || !navContext.mounted) return;
    await UpdateDialog.show(navContext, result.release!);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.themeManager,
      builder: (context, _) {
        final theme = widget.themeManager.themeData;
        return MaterialApp(
          navigatorKey: _navigatorKey,
          debugShowCheckedModeBanner: false,
          title: AppConfig.appName,
          theme: theme,
          darkTheme: theme,
          themeMode: ThemeMode.dark,
          home: HomeScreen(
            settings: widget.settings,
            themeManager: widget.themeManager,
            registry: _registry,
          ),
        );
      },
    );
  }
}
