# Relive Flutter 迁移发现与偏离台账（Migration Notes）

> **用途**：集中记录 Flutter 重写过程中的架构偏离决策、原项目资源盘点结果、待确认事项与模块迁移状态，替代源码中的一切溯源/备忘注释。

---

## 一、已确认的架构与视觉偏离决策

| 编号 | 决策项 | 原项目形态 | Flutter 版调整说明 | 确认状态 |
|---|---|---|---|---|
| D1 | 技术栈全面切换 | Kotlin + Jetpack Compose（多 Gradle 模块） | Flutter 3.44+ / Dart 3.12+，单一包分层架构（`app` / `core` / `features`）+ Android 原生桥接 | 已确认 |
| D2 | 液态玻璃渲染特效 | `com.kyant.backdrop` 与 `liquid` 系列实时背景折射组件 | **放弃液态玻璃折射效果**，以 120Hz 高刷性能为最高优先级，使用标准高性能控件与轻量半透明表面替代 | 已确认 |
| D3 | 状态与路由框架 | `StateFlow` + `Navigation Compose` + `AppGraph` | `ChangeNotifier` / `ValueNotifier` + `AppDependencies` 容器 + `go_router` | 已确认（官方最佳实践） |
| D4 | 多语言实现方式 | 各 Gradle 模块 `res/values*/strings.xml` + `AppLanguage` | `flutter_localizations` + `intl` + ARB 生成代码，支持应用内切换语言 | 已确认 |
| D5 | 宿主与签名基线 | `minSdk = 35`、`applicationId = "com.jian.relive"`、`key/relive_key` | 扩展为 **Android（`minSdk = 35`）+ iOS（`16.0+`）双平台**，统一应用标识 `com.jian.relive`；Android 端继承 `key/relive_key` 正式签名 | 已确认 |
| D6 | 双端原生能力映射 | 仅 Android（MediaStore / ML Kit / Media3 / Motion Photo） | 统一由 `lib/core/platform/` 定义通道协议；Android 沿用原工程 Kotlin 实现，iOS 原生对接 Photos / Vision / AVFoundation / Live Photo | 已确认 |
| D7 | 阶段交接制度 | 无独立阶段交接要求 | 每次编写结束后必须输出独立阶段交接文档（存放于 `docs/handovers/`），记录已完成项、验证结果与接手须知 | 已确认 |

---

## 二、当前环境与原项目核查记录

1. **开发环境核查**：
   - 本地环境已安装 `Flutter 3.44.3`（`Dart 3.12.2`）。
2. **多语言资源现状核查（待关注）**：
   - `原项目/Relive/core/common/.../AppLanguage.kt` 中共定义了 **15 种语言**（`en`、`zh-SC`、`zh-TC`、`ko`、`ja`、`fr`、`de`、`it`、`pt`、`es`、`ru`、`th`、`vi`、`id`、`ar`）。
   - 经对 `原项目/Relive` 全部 `res/` 目录扫描，当前各模块下仅存在 `values/strings.xml`（英文）与 `values-zh-rCN/strings.xml`（简体中文）。
   - **已处理（Phase 1）**：经扫描 `原项目/Relive` 全部 `res/` 目录，共提取出 **289 条唯一键**（涵盖英文与简体中文），已全部收编至 `lib/l10n/app_en.arb` 与 `lib/l10n/app_zh.arb` 并完成代码生成。其余 13 种语言（除 `FeedNavStrings.kt` 中包含部分繁体/日/韩导航词条外）目前在原工程中无对应译文，运行时通过 `AppLanguage.toSupportedLocale()` 安全回退至英文，后续如需补齐可按标准 ARB 流程直接扩充语言文件。
3. **工作区 Git 状态核查**：
   - 原 Android 根目录文件已被移动至 `原项目/Relive/`，Git 当前存在 207 项路径删除记录（待后续确认提交策略，当前严禁私自操作或推送）。
4. **Windows 跨盘符 Kotlin 增量缓存配置**：
   - 因 Pub 缓存在 `C:` 盘而工程目录在 `E:` 盘，Kotlin 2.3.20 增量编译计算相对路径会抛出跨根盘异常；已在 `android/gradle.properties` 中设置 `kotlin.incremental=false` 解决。
5. **自定义图像标签本地化词典缺失核查**：
   - `原项目/Relive` 源码中 `ImageAnalyzer.kt` 尝试读取 `assets/imagenet_labels_localized.json`，经扫描原工程全目录不存在该资产文件，双端桥接已实现缺失安全降级为原始分类标签。
6. **iOS 平台标识映射约定**：
   - iOS `PHAsset.localIdentifier` 映射为确定性 64 位 FNV-1a 正整数作为 `MediaItem.id`，并以 `ph://<localIdentifier>` 作为 `MediaItem.uri` 在平台通道间传输，确保与持久化 ID 集合一致。
7. **Phase 3 原工程差异与实现核查记录**：
   - 原 `SettingsScreen.kt` 预留了 `onPrivacyClick` 与 `onOpenSourceClick` 参数，但界面未绘制对应入口且 `ReliveNavHost.kt` 未挂载 `PrivacyScreen` / `OpenSourceLicensesScreen`；Flutter 版完整迁移了页面并注册 `/settings/privacy`、`/settings/licenses` 路由及回调，同时保持设置主页界面布局严格对齐原工程。
   - 原 `LiquidToggle.kt` / `LiquidSlider.kt` 中使用的轨道底色 `0xFF787880` 已补充至 `app_colors.dart`（`reliveLiquidTrack`）。
   - `WelcomeScreen`、`PrivacyScreen` 与 `OpenSourceLicensesScreen` 的外部链接打开通过 `com.jian.relive/permissions` 通道新增的 `openUrl` 原生方法实现，未引入额外第三方依赖。
   - `SoundEffectHelper`（4 个 `.mp3` 音效播放）已于 Phase 5 通过原生通道 `com.jian.relive/sound_effects` 接入并启用。
8. **Phase 5 原工程差异与技术决策记录**：
   - 视频与实况视频播放采用 Flutter 官方 `video_player` 插件结合双端 `MediaLibraryBridge.resolvePlayableVideoUri`（将 iOS `ph:` 资产导出/解析为本地可播路径），并封装纯 UI 组件 `ReliveVideoPlayer` 供 `feed` 与 `organize` 共用，未产生特性横向依赖。
   - 交互音效采用零第三方依赖的原生通道 `com.jian.relive/sound_effects`（Android `SoundPool` + iOS `AVAudioPlayer`）预加载 `assets/sounds/*.mp3`。
   - 遵循决策 D2，使用小尺寸低清缩略图铺底叠加渐变暗角遮罩替代原 `LiveFeedPlayer` 的全屏高半径 `.blur(80.dp)`，保障 120Hz 流畅度。
9. **iOS 虚拟机联调编译与真机适配修复记录**：
   - **跨平台构建链路打通**：参照 `E:\Nemo\build_ios.ps1` 建立根目录 [build_ios.ps1](file:///e:/Android/Relive/build_ios.ps1)，通过 VMware `vmrun.exe` 联动本地 `macOS 26.7.3`（`x86_64`）虚拟机（`Xcode 26.6` + `Flutter 3.44.3` + `CocoaPods 1.15.2`）执行 `flutter build ios --release --no-codesign` 并导出根目录 `Relive.ipa`。
   - **Xcode 工程注册与插件接口适配**：补齐 `ios/Runner.xcodeproj/project.pbxproj` 中缺失的 `SoundEffectBridge.swift` 编译项注册；并将 `SoundEffectBridge.configure()` 改为无参方法，内部改用官方类方法 `FlutterDartProject.lookupKey(forAsset:)` 查找音效资产路径，解决 `AppDelegate.swift` 中 `FlutterApplicationRegistrar` 与 `FlutterPluginRegistrar` 类型不兼容的编译错误。
   - **iOS `ph:` URI 大小写保留与 iCloud 拉取修复**：由于 `PHAsset.localIdentifier` 包含大写 UUID，原 `ph://<id>` 经 Dart `Uri.parse` 解析后会被规范化转为小写从而导致 `PHAsset.fetchAssets` 反查全部失败（表现为页面文字元数据正常但缩略图/实况空白或黑屏）。现统一将 iOS 媒体 URI 格式调整为 `ph:<localIdentifier>`（`MediaLibraryBridge.localIdentifier(from:)` 同时兼容解析 `ph:///`、`ph://` 与 `ph:` 并还原 UUID 大写）；同时在 `MediaLibraryBridge.swift` 与 `MediaProcessingBridge.swift` 中开启 `isNetworkAccessAllowed = true`、将 `loadThumbnail` 调整为 `.aspectFit` 并增加单次回调防重入保护，确保真机可正常显示本地及 iCloud 优化存储照片。

---

## 三、模块迁移进度追踪

| 阶段 / 模块 | 原项目参考目录 | Flutter 目标路径 | 状态 | 备注 |
|---|---|---|---|---|
| Phase 0 工程初始化 | `原项目/Relive/app`、`build.gradle.kts` | 根目录双端工程（`android/` + `ios/`） | 已完成 | 见 [phase-0-init.md](file:///e:/Android/Relive/docs/handovers/phase-0-init.md) 与 [phase-0-ios-and-docs.md](file:///e:/Android/Relive/docs/handovers/phase-0-ios-and-docs.md) |
| Phase 1 模型、主题与多语言 | `core/model`、`core/ui/theme`、`core/common` | `lib/core/model`、`theme`、`l10n`、`preferences` | 已完成 | 见 [phase-1-core-foundation.md](file:///e:/Android/Relive/docs/handovers/phase-1-core-foundation.md) |
| Phase 2 原生通道与媒体底座 | `core/media` | `lib/core/platform`、`lib/core/media`、`android/.../bridge`、`ios/Runner/Bridge` | 已完成（双端均已编译验证） | 见 [phase-2-media-and-platform.md](file:///e:/Android/Relive/docs/handovers/phase-2-media-and-platform.md) |
| Phase 3 设置与统计 | `core/ui`、`feature/settings`、`feature/stats` | `lib/core/ui`、`lib/features/settings`、`lib/features/stats`、`lib/app` | 已完成 | 见 [phase-3-ui-settings-stats.md](file:///e:/Android/Relive/docs/handovers/phase-3-ui-settings-stats.md) |
| Phase 4 清理与压缩 | `feature/clean`、`feature/compress` | `lib/features/clean`、`lib/features/compress`、`lib/core/ui/relive_thumbnail.dart` | 已完成 | 见 [phase-4-clean-and-compress.md](file:///e:/Android/Relive/docs/handovers/phase-4-clean-and-compress.md) |
| Phase 5 回顾与核心整理 | `feature/feed`、`feature/organize` | `lib/features/feed`、`lib/features/organize`、`lib/core/ui/relive_video_player.dart` | 已完成 | 见 [phase-5-feed-and-organize.md](file:///e:/Android/Relive/docs/handovers/phase-5-feed-and-organize.md) |
| Phase 6 联调与 Release 验收 | 全工程 | 整包测试、Release APK 与 `Relive.ipa` | 已完成（双端均已打包导出） | 见 [phase-6-release-and-audit.md](file:///e:/Android/Relive/docs/handovers/phase-6-release-and-audit.md) 与 [README.md](file:///e:/Android/Relive/README.md) |
