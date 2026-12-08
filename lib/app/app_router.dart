import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/common/context_extensions.dart';
import '../features/clean/clean_controller.dart';
import '../features/clean/clean_screen.dart';
import '../features/clean/model/clean_models.dart';
import '../features/compress/compress_controller.dart';
import '../features/compress/compress_screen.dart';
import '../features/compress/model/compress_models.dart';
import '../features/feed/feed_controller.dart';
import '../features/feed/feed_screen.dart';
import '../features/feed/likes_screen.dart';
import '../features/organize/model/organize_models.dart';
import '../features/organize/organize_controller.dart';
import '../features/organize/organize_screen.dart';
import '../features/organize/widgets/deep_organize_modal.dart';
import '../features/settings/language_screen.dart';
import '../features/settings/open_source_licenses_screen.dart';
import '../features/settings/privacy_screen.dart';
import '../features/settings/settings_controller.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/welcome_screen.dart';
import '../features/stats/stats_controller.dart';
import '../features/stats/stats_screen.dart';
import 'app_dependencies.dart';
import 'app_shell_screen.dart';
import 'splash_screen.dart';

/// 应用级路由路径常量。
abstract final class AppRoutes {
  /// 冷启动过渡页路由。
  static const String splash = '/splash';

  /// 首次启动多步骤引导路由。
  static const String welcome = '/welcome';

  /// 滑卡整理主标签路由。
  static const String organize = '/organize';

  /// 清理与压缩工具中心主标签路由。
  static const String tools = '/tools';

  /// 实况与视频流回顾主标签路由。
  static const String feed = '/feed';

  /// 全屏喜欢列表沉浸浏览路由。
  static const String likes = '/likes';

  /// 拍摄统计主标签路由。
  static const String stats = '/stats';

  /// 设置主标签路由。
  static const String settings = '/settings';

  /// 语言选择子页面路由。
  static const String language = '/settings/language';

  /// 隐私声明子页面路由。
  static const String privacy = '/settings/privacy';

  /// 开源协议声明子页面路由。
  static const String licenses = '/settings/licenses';

  /// 相似与低质照片清理路由。
  static const String clean = '/clean';

  /// 图片与视频压缩路由。
  static const String compress = '/compress';
}

/// 创建应用级路由器实例。
GoRouter createAppRouter({
  AppDependencies? dependencies,
  SettingsController? settingsController,
  StatsController? statsController,
  FeedController? feedController,
  OrganizeController? organizeController,
  String initialLocation = AppRoutes.splash,
  Duration splashDuration = const Duration(milliseconds: 1100),
}) {
  final isOrganizeTabActiveNotifier = ValueNotifier<bool>(
    initialLocation == AppRoutes.organize,
  );
  final isFeedTabActiveNotifier = ValueNotifier<bool>(
    initialLocation == AppRoutes.feed,
  );
  final isOrganizeOverlayActiveNotifier = ValueNotifier<bool>(false);
  late final GoRouter router;
  router = GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) {
          if (dependencies == null) {
            return const _BootstrapPlaceholderScreen();
          }
          return SplashScreen(
            duration: splashDuration,
            onComplete: () {
              final target = dependencies.preferences.isOnboardingCompleted
                  ? AppRoutes.organize
                  : AppRoutes.welcome;
              context.go(target);
            },
          );
        },
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) {
          if (dependencies == null || settingsController == null) {
            return const _BootstrapPlaceholderScreen();
          }
          return WelcomeScreen(
            controller: settingsController,
            permissionsService: dependencies.permissions,
            onFinish: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.organize);
              }
            },
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShellScreen(
            navigationShell: navigationShell,
            preferences: dependencies?.preferences,
            hideBottomBarListenable: isOrganizeOverlayActiveNotifier,
          );
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.organize,
                builder: (context, state) {
                  if (organizeController == null) {
                    return _TabPlaceholderScreen(
                      titleBuilder: (ctx) => ctx.l10n.navOrganize,
                    );
                  }
                  return ValueListenableBuilder<bool>(
                    valueListenable: isOrganizeTabActiveNotifier,
                    builder: (context, isOrganizeActive, _) {
                      return OrganizeScreen(
                        controller: organizeController,
                        isActiveTab: isOrganizeActive,
                        onOverlayActiveChanged: (isActive) {
                          if (isOrganizeOverlayActiveNotifier.value !=
                              isActive) {
                            isOrganizeOverlayActiveNotifier.value = isActive;
                          }
                        },
                        onOpenLikes: () => context.push(AppRoutes.likes),
                        onOpenClean: (tabIndex) =>
                            context.push('${AppRoutes.clean}?tab=$tabIndex'),
                        onOpenCompress: (tabIndex) =>
                            context.push('${AppRoutes.compress}?tab=$tabIndex'),
                      );
                    },
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.tools,
                builder: (context, state) {
                  if (organizeController == null) {
                    return _TabPlaceholderScreen(
                      titleBuilder: (ctx) => ctx.l10n.navTools,
                    );
                  }
                  return ListenableBuilder(
                    listenable: organizeController,
                    builder: (context, _) {
                      final orgState = organizeController.state;
                      return DeepOrganizeModal(
                        isTabPage: true,
                        isScanning: orgState.isScanning,
                        scanProgress: orgState.scanProgress,
                        lowQualityCount: orgState.lowQualityCount,
                        similarCount: orgState.similarCount,
                        totalCount: orgState.allMedia.length,
                        hapticsEnabled: organizeController.isHapticsEnabled,
                        pendingTrashCount: orgState.pendingTrashIds.length,
                        onOpenTrash: () {
                          organizeController
                              .openOverlay(OrganizeOverlay.deleteReview);
                          context.go(AppRoutes.organize);
                        },
                        onBack: () => context.go(AppRoutes.organize),
                        onStartScan: organizeController.triggerDeepScan,
                        onOpenSimilar: () => context.push('${AppRoutes.clean}?tab=0'),
                        onOpenLowQuality: () =>
                            context.push('${AppRoutes.clean}?tab=1'),
                        onOpenImageCompress: () =>
                            context.push('${AppRoutes.compress}?tab=0'),
                        onOpenVideoCompress: () =>
                            context.push('${AppRoutes.compress}?tab=1'),
                      );
                    },
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.feed,
                builder: (context, state) {
                  if (feedController == null) {
                    return _TabPlaceholderScreen(
                      titleBuilder: (ctx) => ctx.l10n.navLiveFeed,
                    );
                  }
                  return ValueListenableBuilder<bool>(
                    valueListenable: isFeedTabActiveNotifier,
                    builder: (context, isFeedActive, _) {
                      return FeedScreen(
                        controller: feedController,
                        isActiveTab: isFeedActive,
                        onOpenLikes: () => context.push(AppRoutes.likes),
                        onOpenTrash: organizeController == null
                            ? null
                            : () {
                                organizeController
                                    .openOverlay(OrganizeOverlay.deleteReview);
                                context.go(AppRoutes.organize);
                              },
                      );
                    },
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.stats,
                builder: (context, state) {
                  if (statsController == null) {
                    return _TabPlaceholderScreen(
                      titleBuilder: (ctx) => ctx.l10n.navStats,
                    );
                  }
                  return StatsScreen(
                    controller: statsController,
                    onOrganizeMonth: organizeController == null
                        ? null
                        : (monthKey) {
                            organizeController.applyMonthFilter(monthKey);
                            context.go(AppRoutes.organize);
                          },
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) {
                  if (settingsController == null) {
                    return _TabPlaceholderScreen(
                      titleBuilder: (ctx) => ctx.l10n.navSettings,
                    );
                  }
                  return SettingsScreen(
                    controller: settingsController,
                    onLanguageTap: () => context.push(AppRoutes.language),
                    onPrivacyTap: () => context.push(AppRoutes.privacy),
                    onOpenSourceTap: () => context.push(AppRoutes.licenses),
                    onReplayOnboardingTap: () => context.push(AppRoutes.welcome),
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.language,
        builder: (context, state) {
          if (settingsController == null) {
            return const _BootstrapPlaceholderScreen();
          }
          return LanguageScreen(
            controller: settingsController,
            onBack: () => context.pop(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.privacy,
        builder: (context, state) {
          return PrivacyScreen(
            onBack: () => context.pop(),
            onOpenUrl: (url) => dependencies?.permissions.openUrl(url),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.licenses,
        builder: (context, state) {
          return OpenSourceLicensesScreen(
            onBack: () => context.pop(),
            onOpenUrl: (url) => dependencies?.permissions.openUrl(url),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.likes,
        builder: (context, state) {
          if (feedController == null) {
            return const _BootstrapPlaceholderScreen();
          }
          return LikesScreen(
            controller: feedController,
            onBack: () => context.pop(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.clean,
        builder: (context, state) {
          if (dependencies == null) {
            return const _BootstrapPlaceholderScreen();
          }
          final initialTab =
              int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return _CleanRouteHost(
            dependencies: dependencies,
            initialTabIndex: initialTab,
            onBack: () => context.pop(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.compress,
        builder: (context, state) {
          if (dependencies == null) {
            return const _BootstrapPlaceholderScreen();
          }
          final initialTab =
              int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return _CompressRouteHost(
            dependencies: dependencies,
            initialTabIndex: initialTab,
            onBack: () => context.pop(),
          );
        },
      ),
    ],
  );
  router.routerDelegate.addListener(() {
    final currentPath = router.routerDelegate.currentConfiguration.uri.path;
    final nextOrganizeActive = currentPath == AppRoutes.organize;
    if (isOrganizeTabActiveNotifier.value != nextOrganizeActive) {
      isOrganizeTabActiveNotifier.value = nextOrganizeActive;
    }
    final nextFeedActive = currentPath == AppRoutes.feed;
    if (isFeedTabActiveNotifier.value != nextFeedActive) {
      isFeedTabActiveNotifier.value = nextFeedActive;
    }
  });
  return router;
}

class _CleanRouteHost extends StatefulWidget {
  const _CleanRouteHost({
    required this.dependencies,
    required this.onBack,
    this.initialTabIndex = 0,
  });

  final AppDependencies dependencies;
  final VoidCallback onBack;
  final int initialTabIndex;

  @override
  State<_CleanRouteHost> createState() => _CleanRouteHostState();
}

class _CleanRouteHostState extends State<_CleanRouteHost> {
  late final CleanController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CleanController(
      mediaRepository: widget.dependencies.mediaRepository,
      analysisService: widget.dependencies.mediaAnalysisService,
      fileOperationService: widget.dependencies.fileOperationService,
      preferences: widget.dependencies.preferences,
    );
    final safeTab = widget.initialTabIndex.clamp(0, CleanTab.values.length - 1);
    _controller.selectTab(CleanTab.values[safeTab]);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CleanScreen(
      controller: _controller,
      preferences: widget.dependencies.preferences,
      onBack: widget.onBack,
    );
  }
}

class _CompressRouteHost extends StatefulWidget {
  const _CompressRouteHost({
    required this.dependencies,
    required this.onBack,
    this.initialTabIndex = 0,
  });

  final AppDependencies dependencies;
  final VoidCallback onBack;
  final int initialTabIndex;

  @override
  State<_CompressRouteHost> createState() => _CompressRouteHostState();
}

class _CompressRouteHostState extends State<_CompressRouteHost> {
  late final CompressController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CompressController(
      mediaRepository: widget.dependencies.mediaRepository,
      fileOperationService: widget.dependencies.fileOperationService,
      processingService: widget.dependencies.mediaProcessingService,
      preferences: widget.dependencies.preferences,
    );
    final safeTab =
        widget.initialTabIndex.clamp(0, CompressTab.values.length - 1);
    _controller.selectTab(CompressTab.values[safeTab]);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CompressScreen(
      controller: _controller,
      preferences: widget.dependencies.preferences,
      onBack: widget.onBack,
    );
  }
}

class _TabPlaceholderScreen extends StatelessWidget {
  const _TabPlaceholderScreen({required this.titleBuilder});

  final String Function(BuildContext context) titleBuilder;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: Text(
            titleBuilder(context),
            style: context.textTheme.titleLarge?.copyWith(
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _BootstrapPlaceholderScreen extends StatelessWidget {
  const _BootstrapPlaceholderScreen();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.appName,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.splashSlogan,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
