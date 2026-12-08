import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// 隐私说明彩色大卡片组件。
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

  /// 卡片背景色。
  final Color backgroundColor;

  /// 图标颜色。
  final Color iconColor;

  /// 可选点击回调。
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cardContent = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 28, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.reliveBlack.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: TextStyle(
              fontSize: 14,
              height: 22 / 14,
              color: AppColors.reliveBlack.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return cardContent;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: cardContent,
        ),
      ),
    );
  }
}
