import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/common/context_extensions.dart';
import '../core/theme/app_theme.dart';
import '../features/feed/feed_controller.dart';
import '../features/organize/organize_controller.dart';
import '../features/settings/settings_controller.dart';
import '../features/stats/stats_controller.dart';
import '../l10n/app_localizations.dart';
import 'app_dependencies.dart';
import 'app_router.dart';

/// Relive 应用根组件。
class ReliveApp extends StatefulWidget {
  /// 创建应用根组件。
  const ReliveApp({
    super.key,
    this.dependencies,
    this.locale,
    this.themeMode,
    this.initialLocation = AppRoutes.splash,
    this.splashDuration = const Duration(milliseconds: 1100),
  });

  /// 可选全局依赖容器；接入后可随偏好设置实时刷新主题与语言。
  final AppDependencies? dependencies;

  /// 可选外部指定语言环境，用于测试或局部覆盖。
  final Locale? locale;

  /// 可选外部指定主题模式，用于测试或局部覆盖。
  final ThemeMode? themeMode;

  /// 初始路由路径，默认从冷启动页进入。
  final String initialLocation;

  /// 冷启动过渡停留时长。
  final Duration splashDuration;

  @override
  State<ReliveApp> createState() => _ReliveAppState();
}

class _ReliveAppState extends State<ReliveApp> {
  late final GoRouter _router;
  SettingsController? _settingsController;
  StatsController? _statsController;
  FeedController? _feedController;
  OrganizeController? _organizeController;

  @override
  void initState() {
    super.initState();
    final deps = widget.dependencies;
    if (deps != null) {
      _settingsController = SettingsController(
        deps.preferences,
        mediaRepository: deps.mediaRepository,
      );
      _statsController = StatsController(
        mediaRepository: deps.mediaRepository,
        preferences: deps.preferences,
      );
      _feedController = FeedController(
        mediaRepository: deps.mediaRepository,
        fileOperationService: deps.fileOperationService,
        preferences: deps.preferences,
        soundEffectPlayer: deps.soundEffectPlayer,
      );
      _organizeController = OrganizeController(
        mediaRepository: deps.mediaRepository,
        fileOperationService: deps.fileOperationService,
        analysisService: deps.mediaAnalysisService,
        preferences: deps.preferences,
        soundEffectPlayer: deps.soundEffectPlayer,
      );
    }
    _router = createAppRouter(
      dependencies: deps,
      settingsController: _settingsController,
      statsController: _statsController,
      feedController: _feedController,
      organizeController: _organizeController,
      initialLocation: widget.initialLocation,
      splashDuration: widget.splashDuration,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _settingsController?.dispose();
    _statsController?.dispose();
    _feedController?.dispose();
    _organizeController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preferences = widget.dependencies?.preferences;
    if (preferences == null) {
      return _buildMaterialApp(
        locale: widget.locale,
        themeMode: widget.themeMode ?? ThemeMode.light,
      );
    }

    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) {
        final effectiveLocale = widget.locale ??
            preferences.language.toSupportedLocale(
              AppLocalizations.supportedLocales,
            );
        final effectiveThemeMode = widget.themeMode ??
            (preferences.isDarkThemeEnabled ? ThemeMode.dark : ThemeMode.light);
        return _buildMaterialApp(
          locale: effectiveLocale,
          themeMode: effectiveThemeMode,
        );
      },
    );
  }

  Widget _buildMaterialApp({
    required Locale? locale,
    required ThemeMode themeMode,
  }) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appName,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
