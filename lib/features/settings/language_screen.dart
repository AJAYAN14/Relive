import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/common/context_extensions.dart';
import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/relive_back_button.dart';
import '../../core/ui/relive_bounce_tap.dart';
import '../../core/ui/relive_staggered_reveal.dart';
import 'settings_controller.dart';

/// 应用显示语言选择页面。
class LanguageScreen extends StatelessWidget {
  /// 创建一个语言选择页面。
  const LanguageScreen({
    required this.controller,
    super.key,
    required this.onBack,
  });

  /// 设置模块控制器。
  final SettingsController controller;

  /// 返回上一页的回调。
  final VoidCallback onBack;

  static const List<Color> _languagePalette = <Color>[
    AppColors.reliveParticleGold,
    AppColors.reliveParticleRed,
    AppColors.reliveParticleTeal,
    AppColors.reliveParticleBlue,
    AppColors.reliveParticleGreen,
    AppColors.reliveParticleOrange,
    AppColors.reliveParticleLightBlue,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;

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
                            l10n.settingsSelectLanguage,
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
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, 32 + bottomInset),
                  itemCount: AppLanguage.values.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final lang = AppLanguage.values[index];
                    final isSelected = lang == state.language;
                    final cardColor =
                        _languagePalette[lang.index % _languagePalette.length];

                    return ReliveStaggeredReveal(
                      key: ValueKey<String>(lang.code),
                      index: index,
                      skipAnimation: index > 8,
                      child: ReliveBounceTap(
                        onTap: () async {
                          if (state.isHapticsEnabled) {
                            HapticFeedback.mediumImpact();
                          }
                          await controller.setLanguage(lang);
                          onBack();
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 18,
                          ),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  lang.displayName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.reliveBlack,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.reliveWhite,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.check,
                                    size: 18,
                                    color: AppColors.reliveBlack,
                                  ),
                                )
                              else
                                const SizedBox(width: 28),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
