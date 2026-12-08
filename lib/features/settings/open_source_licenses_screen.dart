import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/ui/relive_bounce_tap.dart';
import '../../core/ui/relive_responsive_scaffold.dart';

/// 开源软件许可条目。
@immutable
class OpenSourceLibrary {
  /// 创建一个开源软件许可条目。
  const OpenSourceLibrary({
    required this.name,
    required this.author,
    required this.license,
    required this.url,
  });

  /// 库名称。
  final String name;

  /// 作者或维护组织。
  final String author;

  /// 开源协议名称。
  final String license;

  /// 项目主页地址。
  final String url;
}

/// 开源协议声明列表页面。
class OpenSourceLicensesScreen extends StatelessWidget {
  /// 创建一个开源协议声明页面。
  const OpenSourceLicensesScreen({
    super.key,
    required this.onBack,
    required this.onOpenUrl,
  });

  /// 返回上一页的回调。
  final VoidCallback onBack;

  /// 打开外部链接回调。
  final ValueChanged<String> onOpenUrl;

  static const List<OpenSourceLibrary> _libraries = <OpenSourceLibrary>[
    OpenSourceLibrary(
      name: 'Flutter SDK',
      author: 'Google',
      license: 'BSD-3-Clause',
      url: 'https://flutter.dev/',
    ),
    OpenSourceLibrary(
      name: 'go_router',
      author: 'Flutter Team',
      license: 'BSD-3-Clause',
      url: 'https://pub.dev/packages/go_router',
    ),
    OpenSourceLibrary(
      name: 'shared_preferences',
      author: 'Flutter Team',
      license: 'BSD-3-Clause',
      url: 'https://pub.dev/packages/shared_preferences',
    ),
    OpenSourceLibrary(
      name: 'video_player',
      author: 'Flutter Team',
      license: 'BSD-3-Clause',
      url: 'https://pub.dev/packages/video_player',
    ),
    OpenSourceLibrary(
      name: 'intl',
      author: 'Dart Team',
      license: 'BSD-3-Clause',
      url: 'https://pub.dev/packages/intl',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: semantic.canvas,
      body: Column(
        children: <Widget>[
          RelivePageHeader(
            title: l10n.settingsOpenSourceLicenses,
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Container(
                    decoration: BoxDecoration(
                      color: semantic.surface,
                      borderRadius: AppRadius.mdAll,
                      border:
                          Border.all(color: semantic.borderSubtle, width: 1),
                    ),
                    child: Column(
                      children: List<Widget>.generate(_libraries.length, (index) {
                        final lib = _libraries[index];
                        final isLast = index == _libraries.length - 1;
                        return Column(
                          key: ValueKey<String>(lib.name),
                          children: <Widget>[
                            ReliveBounceTap(
                              semanticsButton: true,
                              semanticsLabel:
                                  '${lib.name}, ${lib.author}, ${lib.license}',
                              focusBorderRadius: AppRadius.smAll,
                              onTap: () => onOpenUrl(lib.url),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            lib.name,
                                            style: textTheme.titleMedium
                                                ?.copyWith(
                                              color: semantic.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: AppSpacing.xxs),
                                          Text(
                                            '${lib.author} · ${lib.license}',
                                            style: textTheme.bodySmall
                                                ?.copyWith(
                                              color: semantic.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Icon(
                                      Icons.open_in_new,
                                      size: 18,
                                      color: semantic.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (!isLast) const Divider(height: 1),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
