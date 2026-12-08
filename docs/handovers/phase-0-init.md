# Phase 0 交接文档：Flutter 工程初始化与 Android 15 宿主基线

> **阶段编号**：Phase 0（初版）  
> **参考基线**：`原项目/Relive`  
> **当前状态**：已完成 Android 宿主初始化、核心静态主题、多语言（ARB）生成与基础测试验证；因新增“多平台支持”需求，等待确认目标平台清单后补充其余平台目录并同步修订架构文档。

---

## 一、本次完成的工作内容

1. **Flutter 工程初始化与依赖配置**
   - 在根目录生成 Flutter 工程，包名 `com.jian.relive`，项目名 `relive`。
   - 配置 [pubspec.yaml](file:///e:/Android/Relive/pubspec.yaml)：引入 `flutter_localizations`、`intl`、`go_router`（`18.2.0`），启用 `generate: true`，移除未使用的 `cupertino_icons`。
   - 配置 [l10n.yaml](file:///e:/Android/Relive/l10n.yaml) 并建立英文与简体中文初始 ARB 文件 [app_en.arb](file:///e:/Android/Relive/lib/l10n/app_en.arb)、[app_zh.arb](file:///e:/Android/Relive/lib/l10n/app_zh.arb)，成功运行 `flutter gen-l10n` 生成本地化访问类。
   - 配置 [analysis_options.yaml](file:///e:/Android/Relive/analysis_options.yaml)：开启 `prefer_const_constructors`、`prefer_single_quotes`、`empty_catches`、`avoid_print` 等静态约束。
   - 更新 [.gitignore](file:///e:/Android/Relive/.gitignore)：恢复 `原项目/`、`key/`、`*.apk`、`*.aab` 等忽略项，保护只读基线与密钥。

2. **Android 15 宿主与签名对齐**
   - 配置 [build.gradle.kts](file:///e:/Android/Relive/android/app/build.gradle.kts)：锁定 `minSdk = 35`、`targetSdk = 36`、`compileSdk = 36`、Java/Kotlin 17，并接入只读路径 `../原项目/Relive/key/relive_key` 的 Release 正式签名配置。
   - 配置 [AndroidManifest.xml](file:///e:/Android/Relive/android/app/src/main/AndroidManifest.xml)：对齐 `READ_MEDIA_IMAGES`、`READ_MEDIA_VIDEO`、`READ_MEDIA_VISUAL_USER_SELECTED`、`ACCESS_MEDIA_LOCATION`、`MANAGE_EXTERNAL_STORAGE` 权限、应用名称 `Relive`、`largeHeap="true"`、`supportsRtl="true"` 与预测性返回配置。
   - 从 `原项目/Relive/app/src/main/res/` 同步全分辨率 `.webp` 应用图标、`mipmap-anydpi-v26` 自适应图标及 `xml/` 备份规则，并清理模板默认 PNG 图标，更新 [colors.xml](file:///e:/Android/Relive/android/app/src/main/res/values/colors.xml)。

3. **清理模板代码并搭建静态主题与路由入口**
   - 彻底移除默认计数器与紫色 `ColorScheme.fromSeed` 模板残留。
   - 提取 `原项目/Relive` 完整色彩与基础排版，建立 [app_colors.dart](file:///e:/Android/Relive/lib/core/theme/app_colors.dart)、[app_typography.dart](file:///e:/Android/Relive/lib/core/theme/app_typography.dart) 与 [app_theme.dart](file:///e:/Android/Relive/lib/core/theme/app_theme.dart)。
   - 建立应用根组件与路由骨架：[main.dart](file:///e:/Android/Relive/lib/main.dart)、[relive_app.dart](file:///e:/Android/Relive/lib/app/relive_app.dart)、[app_router.dart](file:///e:/Android/Relive/lib/app/app_router.dart)。
   - 更新 [widget_test.dart](file:///e:/Android/Relive/test/widget_test.dart)，覆盖英文与简体中文两种语言环境的启动占位页渲染验证。

---

## 二、验证记录（均在最后一次代码改动后实测通过）

| 检查项 | 命令 | 结果 |
|---|---|---|
| 静态分析 | `flutter analyze` | 通过（`No issues found!`） |
| 单元测试 / 组件测试 | `flutter test` | 通过（2 个用例全部通过：`en` 与 `zh` 本地化渲染） |
| 多语言代码生成 | `flutter gen-l10n` | 通过（生成 `app_localizations*.dart`） |

> 注：本次尚未执行 Release APK 打包；Debug 包未安装到任何设备。

---

## 三、未完成项与接手须知（待用户确认）

1. **新增需求“多平台要支持”待确认**：
   - 本次初始化仅生成了 `android/` 宿主平台；由于您明确要求“多平台要支持”，后续需要确认具体支持的平台组合（如 Android + iOS，或含桌面端/Web），然后补齐对应平台工程目录并同步更新 `docs/` 中的平台约束及 `core/platform` 抽象层设计。
2. **只读基线说明**：
   - `原项目/` 全目录未作任何修改，仅作为只读参考源与 Release 密钥引用路径。
3. **下一步衔接建议**：
   - 确认多平台目标清单后，先补齐对应平台脚手架并修订文档中的“仅面向 Android”表述，随后进入 Phase 1（`core/model` 领域模型、15 语言体系与偏好持久化）。
