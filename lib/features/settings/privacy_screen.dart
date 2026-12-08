import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/relive_back_button.dart';
import '../../core/ui/relive_staggered_reveal.dart';
import 'widgets/privacy_card.dart';

/// 隐私说明与数据本地化声明页面。
class PrivacyScreen extends StatelessWidget {
  /// 创建一个隐私说明页面。
  const PrivacyScreen({
    super.key,
    required this.onBack,
    required this.onOpenUrl,
  });

  /// 返回上一页的回调。
  final VoidCallback onBack;

  /// 打开外部链接回调。
  final ValueChanged<String> onOpenUrl;

  static const String _repoUrl = 'https://github.com/xigua222/photoo';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Column(
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(
                top: 12,
                left: 16,
                right: 16,
                bottom: 16,
              ),
              child: SizedBox(
                height: 40,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ReliveBackButton(
                        tooltip: l10n.settingsBack,
                        onTap: onBack,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 56),
                      child: Text(
                        l10n.settingsPrivacyPolicy,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 48 + bottomInset),
              child: Column(
                children: <Widget>[
                  ReliveStaggeredReveal(
                    index: 0,
                    child: PrivacyCard(
                      title: l10n.settingsPrivacySec1Title,
                      content: l10n.settingsPrivacySec1Content,
                      icon: Icons.storage_outlined,
                      backgroundColor: AppColors.reliveGray100,
                      iconColor: AppColors.reliveGray600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ReliveStaggeredReveal(
                    index: 1,
                    child: PrivacyCard(
                      title: l10n.settingsPrivacySec2Title,
                      content: l10n.settingsPrivacySec2Content,
                      icon: Icons.security_outlined,
                      backgroundColor: AppColors.reliveGreen100,
                      iconColor: AppColors.reliveGreen600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ReliveStaggeredReveal(
                    index: 2,
                    child: PrivacyCard(
                      title: l10n.settingsPrivacySec3Title,
                      content: l10n.settingsPrivacySec3Content,
                      icon: Icons.lock_outline,
                      backgroundColor: AppColors.reliveBlue100,
                      iconColor: AppColors.reliveBlueSky600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ReliveStaggeredReveal(
                    index: 3,
                    child: PrivacyCard(
                      title: l10n.settingsPrivacySec4Title,
                      content: l10n.settingsPrivacySec4Content,
                      icon: Icons.code,
                      backgroundColor: AppColors.reliveIndigo100,
                      iconColor: AppColors.reliveIndigo700,
                      onTap: () => onOpenUrl(_repoUrl),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
