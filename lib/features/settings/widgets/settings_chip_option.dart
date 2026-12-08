import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final backgroundColor =
        isSelected ? semantic.accent : semantic.surfaceMuted;
    final labelColor =
        isSelected ? semantic.onAccent : semantic.textPrimary;
    final borderColor =
        isSelected ? semantic.accent : semantic.borderSubtle;

    return ReliveBounceTap(
      semanticsButton: true,
      semanticsSelected: isSelected,
      semanticsLabel: label,
      focusBorderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.resolveDuration(context, AppMotion.fast),
        curve: AppMotion.standardCurve,
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (isSelected) ...<Widget>[
              Icon(Icons.check, size: 16, color: labelColor),
              const SizedBox(width: AppSpacing.xxs),
            ],
            Flexible(
              child: Text(
                label,
                style: (textTheme.labelLarge ?? const TextStyle()).copyWith(
                  color: labelColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
