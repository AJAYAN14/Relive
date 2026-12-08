import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/ui/relive_responsive_scaffold.dart';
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
    final semantic = context.semanticColors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: semantic.canvas,
      body: Column(
        children: <Widget>[
          RelivePageHeader(
            title: l10n.settingsPrivacyPolicy,
            backTooltip: l10n.settingsBack,
            onBack: onBack,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                top: AppSpacing.xs,
                bottom: AppSpacing.xxl + bottomInset,
              ),
              child: ReliveResponsiveContainer(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: <Widget>[
                    ReliveStaggeredReveal(
                      index: 0,
                      child: PrivacyCard(
                        title: l10n.settingsPrivacySec1Title,
                        content: l10n.settingsPrivacySec1Content,
                        icon: Icons.storage_outlined,
                        backgroundColor: semantic.surfaceMuted,
                        iconColor: semantic.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ReliveStaggeredReveal(
                      index: 1,
                      child: PrivacyCard(
                        title: l10n.settingsPrivacySec2Title,
                        content: l10n.settingsPrivacySec2Content,
                        icon: Icons.security_outlined,
                        backgroundColor: semantic.successSoft,
                        iconColor: semantic.onSuccessSoft,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ReliveStaggeredReveal(
                      index: 2,
                      child: PrivacyCard(
                        title: l10n.settingsPrivacySec3Title,
                        content: l10n.settingsPrivacySec3Content,
                        icon: Icons.lock_outline,
                        backgroundColor: semantic.infoSoft,
                        iconColor: semantic.onInfoSoft,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ReliveStaggeredReveal(
                      index: 3,
                      child: PrivacyCard(
                        title: l10n.settingsPrivacySec4Title,
                        content: l10n.settingsPrivacySec4Content,
                        icon: Icons.code,
                        backgroundColor: semantic.accentSoft,
                        iconColor: semantic.onAccentSoft,
                        onTap: () => onOpenUrl(_repoUrl),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
