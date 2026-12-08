import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/relive_back_button.dart';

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
      name: 'Jetpack Compose',
      author: 'Google',
      license: 'Apache 2.0',
      url: 'https://developer.android.com/jetpack/compose',
    ),
    OpenSourceLibrary(
      name: 'Kotlin',
      author: 'JetBrains',
      license: 'Apache 2.0',
      url: 'https://kotlinlang.org/',
    ),
    OpenSourceLibrary(
      name: 'Coil',
      author: 'Coil Contributors',
      license: 'Apache 2.0',
      url: 'https://coil-kt.github.io/coil/',
    ),
    OpenSourceLibrary(
      name: 'AndroidX Media3',
      author: 'Google',
      license: 'Apache 2.0',
      url: 'https://developer.android.com/media/media3',
    ),
    OpenSourceLibrary(
      name: 'Google ML Kit',
      author: 'Google',
      license: 'Apache 2.0',
      url: 'https://developers.google.com/ml-kit',
    ),
    OpenSourceLibrary(
      name: 'Gson',
      author: 'Google',
      license: 'Apache 2.0',
      url: 'https://github.com/google/gson',
    ),
  ];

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
                        l10n.settingsOpenSourceLicenses,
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
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 32 + bottomInset),
              itemCount: _libraries.length,
              itemBuilder: (context, index) {
                final lib = _libraries[index];
                return Padding(
                  key: ValueKey<String>(lib.name),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Material(
                      color: colorScheme.surfaceContainerHighest,
                      child: InkWell(
                        onTap: () => onOpenUrl(lib.url),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      lib.name,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${lib.author} · ${lib.license}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.reliveGray500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.open_in_new,
                                size: 20,
                                color: AppColors.reliveGray500,
                              ),
                            ],
                          ),
                        ),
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
  }
}
