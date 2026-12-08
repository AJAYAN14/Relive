import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/ui/relive_bounce_tap.dart';

/// 隐私说明与数据本地化声明卡片组件。
class PrivacyCard extends StatelessWidget {
  /// 创建一个隐私说明卡片。
  const PrivacyCard({
    required this.title,
    required this.content,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    super.key,
    this.onTap,
  });

  /// 卡片标题。
  final String title;

  /// 卡片正文。
  final String content;

  /// 标题左侧图标。
  final IconData icon;

  /// 图标徽章柔和背景色。
  final Color backgroundColor;

  /// 图标前景色。
  final Color iconColor;

  /// 可选点击回调。
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    final cardContent = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: semantic.borderSubtle, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: AppRadius.smAll,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
              ),
              if (onTap != null) ...<Widget>[
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Icons.open_in_new,
                  size: 18,
                  color: semantic.textSecondary,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            content,
            style: textTheme.bodyMedium?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return cardContent;
    }

    return ReliveBounceTap(
      semanticsButton: true,
      semanticsLabel: title,
      focusBorderRadius: AppRadius.mdAll,
      onTap: onTap,
      child: cardContent,
    );
  }
}
