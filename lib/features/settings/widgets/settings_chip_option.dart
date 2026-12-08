import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';

/// 设置页胶囊单选芯片组件。
class SettingsChipOption extends StatelessWidget {
  /// 创建一个单选芯片。
  const SettingsChipOption({
    required this.label,
    required this.isSelected,
    super.key,
    required this.onTap,
  });

  /// 展示文案。
  final String label;

  /// 当前是否处于选中状态。
  final bool isSelected;

  /// 点击触发回调。
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor = isSelected
        ? AppColors.relivePrimary
        : colorScheme.surfaceContainerHighest;
    final labelColor =
        isSelected ? AppColors.reliveWhite : colorScheme.onSurface;

    return ReliveBounceTap(
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: labelColor,
          ),
        ),
      ),
    );
  }
}
