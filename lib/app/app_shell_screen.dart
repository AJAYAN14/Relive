import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../core/common/context_extensions.dart';
import '../core/preferences/preferences_service.dart';
import '../core/theme/app_design_tokens.dart';
import '../core/ui/relive_bounce_tap.dart';

/// 主界面底部浮空胶囊导航容器。
class AppShellScreen extends StatelessWidget {
  /// 创建一个主界面底部导航容器。
  const AppShellScreen({
    required this.navigationShell,
    super.key,
    this.preferences,
    this.hideBottomBarListenable,
  });

  /// `go_router` 多分支导航壳控制器。
  final StatefulNavigationShell navigationShell;

  /// 用于读取实时触觉反馈开关的可选偏好服务。
  final PreferencesService? preferences;

  /// 为 true 时隐藏底部浮空导航栏（例如整理页全屏浮层或大图预览激活时）。
  final ValueListenable<bool>? hideBottomBarListenable;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final tabs = <({IconData icon, IconData activeIcon, String label})>[
      (
        icon: Icons.layers_outlined,
        activeIcon: Icons.layers_rounded,
        label: l10n.navOrganize,
      ),
      (
        icon: Icons.cleaning_services_outlined,
        activeIcon: Icons.cleaning_services_rounded,
        label: l10n.navTools,
      ),
      (
        icon: Icons.motion_photos_on_outlined,
        activeIcon: Icons.motion_photos_on_rounded,
        label: l10n.navLiveFeed,
      ),
      (
        icon: Icons.bar_chart_outlined,
        activeIcon: Icons.bar_chart_rounded,
        label: l10n.navStats,
      ),
      (
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings_rounded,
        label: l10n.navSettings,
      ),
    ];

    final isDarkCanvas =
        Theme.of(context).brightness == Brightness.dark ||
            navigationShell.currentIndex == 2;
    final overlayStyle = (isDarkCanvas
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(statusBarColor: Colors.transparent);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        body: Stack(
          children: <Widget>[
            Positioned.fill(child: navigationShell),
            if (hideBottomBarListenable == null)
              _buildFloatingBarOverlay(
                context,
                bottomPadding: bottomPadding,
                tabs: tabs,
                isHidden: false,
              )
            else
              ValueListenableBuilder<bool>(
                valueListenable: hideBottomBarListenable!,
                builder: (context, hideRequested, _) {
                  return _buildFloatingBarOverlay(
                    context,
                    bottomPadding: bottomPadding,
                    tabs: tabs,
                    isHidden:
                        hideRequested && navigationShell.currentIndex == 0,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingBarOverlay(
    BuildContext context, {
    required double bottomPadding,
    required List<({IconData icon, IconData activeIcon, String label})> tabs,
    required bool isHidden,
  }) {
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);
    return Positioned(
      left: AppSpacing.md,
      right: AppSpacing.md,
      bottom: AppSpacing.xs + bottomPadding,
      child: IgnorePointer(
        ignoring: isHidden,
        child: ExcludeSemantics(
          excluding: isHidden,
          child: AnimatedSlide(
            offset: isHidden ? const Offset(0, 1.5) : Offset.zero,
            duration: animDuration,
            curve: AppMotion.standardCurve,
            child: AnimatedOpacity(
              opacity: isHidden ? 0.0 : 1.0,
              duration: animDuration,
              curve: AppMotion.standardCurve,
              child: SafeArea(
                top: false,
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppBreakpoints.floatingNavMaxWidth,
                    ),
                    child: _FloatingBottomBar(
                      currentIndex: navigationShell.currentIndex,
                      tabs: tabs,
                      onTabSelected: (index) {
                        if (preferences?.isHapticsEnabled ?? true) {
                          HapticFeedback.mediumImpact();
                        }
                        navigationShell.goBranch(
                          index,
                          initialLocation:
                              index == navigationShell.currentIndex,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingBottomBar extends StatelessWidget {
  const _FloatingBottomBar({
    required this.currentIndex,
    required this.tabs,
    required this.onTabSelected,
  });

  final int currentIndex;
  final List<({IconData icon, IconData activeIcon, String label})> tabs;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final containerColor = semantic.navSurface.withValues(alpha: 0.96);
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Material(
      color: containerColor,
      elevation: isDark ? 6 : 8,
      shadowColor: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
      shape: StadiumBorder(
        side: BorderSide(color: semantic.borderSubtle, width: 1),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xxs,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List<Widget>.generate(tabs.length, (index) {
              final tab = tabs[index];
              final isSelected = currentIndex == index;
              final contentColor =
                  isSelected ? semantic.accent : semantic.navUnselected;
              final activeBgColor = semantic.accentSoft;

              return Expanded(
                child: ReliveBounceTap(
                  semanticsButton: true,
                  semanticsSelected: isSelected,
                  semanticsLabel: tab.label,
                  focusBorderRadius:
                      const BorderRadius.all(Radius.circular(AppRadius.pill)),
                  onTap: () => onTabSelected(index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        AnimatedContainer(
                          duration: animDuration,
                          curve: AppMotion.standardCurve,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? activeBgColor
                                : Colors.transparent,
                            borderRadius:
                                BorderRadius.circular(AppRadius.pill),
                          ),
                          child: AnimatedScale(
                            scale: isSelected ? 1.06 : 1.0,
                            duration: animDuration,
                            curve: AppMotion.emphasizeCurve,
                            child: Icon(
                              isSelected ? tab.activeIcon : tab.icon,
                              size: 22,
                              color: contentColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tab.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: (textTheme.labelSmall ?? const TextStyle())
                              .copyWith(
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: contentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
