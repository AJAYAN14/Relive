import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../core/common/context_extensions.dart';
import '../core/preferences/preferences_service.dart';
import '../core/theme/app_colors.dart';
import '../core/ui/relive_bounce_tap.dart';

/// 主界面底部浮空胶囊导航容器。
class AppShellScreen extends StatelessWidget {
  /// 创建一个主界面底部导航容器。
  const AppShellScreen({
    required this.navigationShell,
    super.key,
    this.preferences,
  });

  /// `go_router` 多分支导航壳控制器。
  final StatefulNavigationShell navigationShell;

  /// 用于读取实时触觉反馈开关的可选偏好服务。
  final PreferencesService? preferences;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final tabs = <({IconData icon, String label})>[
      (icon: Icons.layers_outlined, label: l10n.navOrganize),
      (icon: Icons.motion_photos_on_outlined, label: l10n.navLiveFeed),
      (icon: Icons.bar_chart_outlined, label: l10n.navStats),
      (icon: Icons.settings_outlined, label: l10n.navSettings),
    ];

    return Scaffold(
      body: Stack(
        children: <Widget>[
          Positioned.fill(child: navigationShell),
          Positioned(
            left: 24,
            right: 24,
            bottom: 28 + bottomPadding,
            child: _FloatingBottomBar(
              currentIndex: navigationShell.currentIndex,
              tabs: tabs,
              onTabSelected: (index) {
                if (preferences?.isHapticsEnabled ?? true) {
                  HapticFeedback.mediumImpact();
                }
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
            ),
          ),
        ],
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
  final List<({IconData icon, String label})> tabs;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final containerColor = isDark
        ? AppColors.reliveDarkNavBackground.withValues(alpha: 0.94)
        : AppColors.reliveWhite.withValues(alpha: 0.94);
    final borderColor = colorScheme.onSurface.withValues(alpha: 0.06);

    return Material(
      color: containerColor,
      elevation: 8,
      shadowColor: AppColors.reliveBlack.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(34),
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: SizedBox(
        height: 68,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List<Widget>.generate(tabs.length, (index) {
              final tab = tabs[index];
              final isSelected = currentIndex == index;
              final contentColor = isSelected
                  ? colorScheme.primary
                  : colorScheme.onSurface.withValues(alpha: 0.45);
              final activeBgColor = colorScheme.primary.withValues(alpha: 0.12);

              return Expanded(
                child: ReliveBounceTap(
                  onTap: () => onTabSelected(index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? activeBgColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: AnimatedScale(
                            scale: isSelected ? 1.08 : 1.0,
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutBack,
                            child: Icon(
                              tab.icon,
                              size: 22,
                              color: contentColor,
                              semanticLabel: tab.label,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tab.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w500,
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
