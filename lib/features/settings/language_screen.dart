import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/common/context_extensions.dart';
import '../../core/l10n/app_language.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/ui/relive_bounce_tap.dart';
import '../../core/ui/relive_responsive_scaffold.dart';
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;

        return Scaffold(
          backgroundColor: semantic.canvas,
          body: Column(
            children: <Widget>[
              RelivePageHeader(
                title: l10n.settingsSelectLanguage,
                backTooltip: l10n.settingsBack,
                onBack: onBack,
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.only(
                    top: AppSpacing.xs,
                    bottom: AppSpacing.xxl + bottomInset,
                  ),
                  children: <Widget>[
                    ReliveResponsiveContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final useTwoColumns =
                              constraints.maxWidth >= 520;
                          if (!useTwoColumns) {
                            return Column(
                              children: List<Widget>.generate(
                                AppLanguage.values.length,
                                (index) => Padding(
                                  padding: EdgeInsets.only(
                                    bottom:
                                        index == AppLanguage.values.length - 1
                                            ? 0
                                            : AppSpacing.sm,
                                  ),
                                  child: _LanguageOptionCard(
                                    index: index,
                                    language: AppLanguage.values[index],
                                    isSelected: AppLanguage.values[index] ==
                                        state.language,
                                    textTheme: textTheme,
                                    onTap: () => _selectLanguage(
                                      state.isHapticsEnabled,
                                      AppLanguage.values[index],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }

                          final rows = <Widget>[];
                          for (var i = 0;
                              i < AppLanguage.values.length;
                              i += 2) {
                            final first = AppLanguage.values[i];
                            final second = i + 1 < AppLanguage.values.length
                                ? AppLanguage.values[i + 1]
                                : null;
                            rows.add(
                              Padding(
                                padding: EdgeInsets.only(
                                  bottom: i + 2 >= AppLanguage.values.length
                                      ? 0
                                      : AppSpacing.sm,
                                ),
                                child: IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      Expanded(
                                        child: _LanguageOptionCard(
                                          index: i,
                                          language: first,
                                          isSelected: first == state.language,
                                          textTheme: textTheme,
                                          onTap: () => _selectLanguage(
                                            state.isHapticsEnabled,
                                            first,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: second != null
                                            ? _LanguageOptionCard(
                                                index: i + 1,
                                                language: second,
                                                isSelected:
                                                    second == state.language,
                                                textTheme: textTheme,
                                                onTap: () => _selectLanguage(
                                                  state.isHapticsEnabled,
                                                  second,
                                                ),
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }
                          return Column(children: rows);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _selectLanguage(bool hapticsEnabled, AppLanguage lang) async {
    if (hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    await controller.setLanguage(lang);
    onBack();
  }
}

class _LanguageOptionCard extends StatelessWidget {
  const _LanguageOptionCard({
    required this.index,
    required this.language,
    required this.isSelected,
    required this.textTheme,
    required this.onTap,
  });

  final int index;
  final AppLanguage language;
  final bool isSelected;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final bgColor = isSelected ? semantic.accentSoft : semantic.surface;
    final borderColor =
        isSelected ? semantic.accent : semantic.borderSubtle;
    final titleColor =
        isSelected ? semantic.onAccentSoft : semantic.textPrimary;

    return ReliveStaggeredReveal(
      key: ValueKey<String>(language.code),
      index: index,
      skipAnimation: index > 8,
      child: ReliveBounceTap(
        semanticsButton: true,
        semanticsSelected: isSelected,
        semanticsLabel: language.displayName,
        focusBorderRadius: AppRadius.mdAll,
        onTap: onTap,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: borderColor,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  language.displayName,
                  style: textTheme.titleMedium?.copyWith(
                    color: titleColor,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (isSelected)
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: semantic.accent,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.check,
                    size: 16,
                    color: semantic.onAccent,
                  ),
                )
              else
                const SizedBox(width: 24),
            ],
          ),
        ),
      ),
    );
  }
}
