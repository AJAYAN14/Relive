# Phase 3 交接文档：通用 UI 组件、设置与拍摄统计特性迁移

> **阶段编号**：Phase 3  
> **前置交接**：[phase-2-media-and-platform.md](file:///e:/Android/Relive/docs/handovers/phase-2-media-and-platform.md)  
> **参考基线**：`原项目/Relive/core/ui`、`原项目/Relive/feature/settings`、`原项目/Relive/feature/stats`、`原项目/Relive/app`  
> **当前状态**：Phase 3 已完成，`lib/core/ui` 通用组件、`settings`（含欢迎引导、语言、隐私、开源许可）、`stats`（含统计卡片与热力图）及应用启动/底栏导航壳均已迁移落地，并通过静态分析、全量测试与合规审计。

---

## 一、本次完成的工作内容

1. **主题常量、启动图标资源与轻量外链原生支持**
   - 更新 [app_colors.dart](file:///e:/Android/Relive/lib/core/theme/app_colors.dart)：补充 `reliveLiquidTrack`（`Color(0xFF787880)`）供开关与滑块轨道复用，保持全工程其他文件零 `Color(0x` 字面量。
   - 同步启动页图标资源至 [app_icon.png](file:///e:/Android/Relive/assets/images/app_icon.png)，并于 [pubspec.yaml](file:///e:/Android/Relive/pubspec.yaml) 注册资产声明。
   - 在 [permissions_channel.dart](file:///e:/Android/Relive/lib/core/platform/permissions_channel.dart)、[PermissionsBridge.kt](file:///e:/Android/Relive/android/app/src/main/kotlin/com/jian/relive/bridge/PermissionsBridge.kt) 与 [PermissionsBridge.swift](file:///e:/Android/Relive/ios/Runner/Bridge/PermissionsBridge.swift) 新增 `openUrl` 双端桥接能力（零新增三方依赖），用于安全打开服务协议、隐私政策、项目仓库与开源许可链接。

2. **纯 Flutter 通用组件底座（`lib/core/ui/`，严格零 `core/media` 与 `features/` 依赖）**
   - 动效与反馈：[relive_bounce_tap.dart](file:///e:/Android/Relive/lib/core/ui/relive_bounce_tap.dart)、[relive_staggered_reveal.dart](file:///e:/Android/Relive/lib/core/ui/relive_staggered_reveal.dart)、[relive_skeleton_loader.dart](file:///e:/Android/Relive/lib/core/ui/relive_skeleton_loader.dart)、[relive_rolling_text.dart](file:///e:/Android/Relive/lib/core/ui/relive_rolling_text.dart)、[relive_slide_text.dart](file:///e:/Android/Relive/lib/core/ui/relive_slide_text.dart)、[relive_confetti.dart](file:///e:/Android/Relive/lib/core/ui/relive_confetti.dart)。
   - 交互控件与查看器：[relive_toggle.dart](file:///e:/Android/Relive/lib/core/ui/relive_toggle.dart)、[relive_slider.dart](file:///e:/Android/Relive/lib/core/ui/relive_slider.dart)、[relive_button.dart](file:///e:/Android/Relive/lib/core/ui/relive_button.dart)、[relive_back_button.dart](file:///e:/Android/Relive/lib/core/ui/relive_back_button.dart)、[full_screen_image_viewer.dart](file:///e:/Android/Relive/lib/core/ui/full_screen_image_viewer.dart)（已放弃液态玻璃折射管线，保留原布局尺寸、圆角、配色与弹簧阻尼交互手感）。

3. **`settings` 特性模块迁移（`lib/features/settings/`）**
   - [settings_controller.dart](file:///e:/Android/Relive/lib/features/settings/settings_controller.dart)：迁移批次大小（`10..30` 约束）、自动连续批次、队列排序、默认静音、音效/触觉/深色主题开关、助手头像、15 语言切换、`completeOnboarding()` 与 `releaseKeptPhotos()`（仅清除未喜欢/未待删/未移动的保留标记并同步扣减 `AppStats`）。
   - [settings_screen.dart](file:///e:/Android/Relive/lib/features/settings/settings_screen.dart)、[settings_chip_option.dart](file:///e:/Android/Relive/lib/features/settings/widgets/settings_chip_option.dart)：完整还原主设置界面、阿拉伯语自动隐藏头像并锁定 `boy` 逻辑及释放确认弹窗。
   - [language_screen.dart](file:///e:/Android/Relive/lib/features/settings/language_screen.dart)、[privacy_screen.dart](file:///e:/Android/Relive/lib/features/settings/privacy_screen.dart)、[privacy_card.dart](file:///e:/Android/Relive/lib/features/settings/widgets/privacy_card.dart)、[open_source_licenses_screen.dart](file:///e:/Android/Relive/lib/features/settings/open_source_licenses_screen.dart)。
   - [welcome_screen.dart](file:///e:/Android/Relive/lib/features/settings/welcome_screen.dart)：实现 5 步首次启动引导流（介绍、语言置顶选择、协议勾选门禁、相册与 Android 文件管理两阶段权限引导含切回前台自动刷新、准备开始）。

4. **`stats` 特性模块迁移（`lib/features/stats/`）**
   - [stats_models.dart](file:///e:/Android/Relive/lib/features/stats/model/stats_models.dart) 与 [stats_controller.dart](file:///e:/Android/Relive/lib/features/stats/stats_controller.dart)：监听 `MediaRepository` 与 `PreferencesService` 变更，使用 `Isolate.run` 在后台线程聚合年度/月度照片、视频、截屏、总录制时长、影视片长对比、地点数、最活跃单日与热力图矩阵，并带过期计算令牌防竞态。
   - [stats_screen.dart](file:///e:/Android/Relive/lib/features/stats/stats_screen.dart) 与拆分子组件：[stats_period_segmented_control.dart](file:///e:/Android/Relive/lib/features/stats/widgets/stats_period_segmented_control.dart)、[stats_summary_banner.dart](file:///e:/Android/Relive/lib/features/stats/widgets/stats_summary_banner.dart)、[stats_metric_grid.dart](file:///e:/Android/Relive/lib/features/stats/widgets/stats_metric_grid.dart)、[stats_contribution_heatmap.dart](file:///e:/Android/Relive/lib/features/stats/widgets/stats_contribution_heatmap.dart)（支持月度 `6 x 7` 日历矩阵与年度 `53` 周横向滚动矩阵 + 月份刻度）。

5. **应用壳层、冷启动页与完整路由表（`lib/app/`）**
   - [splash_screen.dart](file:///e:/Android/Relive/lib/app/splash_screen.dart)、[app_shell_screen.dart](file:///e:/Android/Relive/lib/app/app_shell_screen.dart)、[app_router.dart](file:///e:/Android/Relive/lib/app/app_router.dart)、[relive_app.dart](file:///e:/Android/Relive/lib/app/relive_app.dart)：建立 `go_router` `StatefulShellRoute` 底部 4 Tab 浮空胶囊导航壳（当前 `Organize` 与 `Live Feed` 为轻量占位，`Stats` 与 `Settings` 已实装）及全屏引导/子页面路由。

---

## 二、验证记录（均在最后一次代码修改后实测通过）

| 检查项 | 命令 | 结果 | 覆盖范围 |
|---|---|---|---|
| 静态分析 | `flutter analyze` | 通过（`No issues found!`） | 全仓库 Dart 代码 |
| 全量测试 | `flutter test` | 通过（36/36 用例全绿） | 覆盖 Phase 1/2 底座、原生 `openUrl`、通用 UI 控件、`settings` 控制器与 4 个界面、`stats` Isolate 聚合与界面、启动页与底部导航切换 |
| 合规与隔离审计 | PowerShell 全量规则扫描 | 零违规 | 无 `Color(0x` 泄漏、无 `ColorScheme.fromSeed`/`dynamic_color`、无模板残留、无 `core/` 反向依赖、无 `features/` 横向交叉导入、无 `SDK_INT`/`#available`、`原项目/` 零修改 |

新增与更新测试文件：
- [platform_channels_test.dart](file:///e:/Android/Relive/test/core/platform/platform_channels_test.dart)
- [core_ui_widgets_test.dart](file:///e:/Android/Relive/test/core/ui/core_ui_widgets_test.dart)
- [settings_controller_and_screen_test.dart](file:///e:/Android/Relive/test/features/settings/settings_controller_and_screen_test.dart)
- [stats_controller_and_screen_test.dart](file:///e:/Android/Relive/test/features/stats/stats_controller_and_screen_test.dart)
- [widget_test.dart](file:///e:/Android/Relive/test/widget_test.dart)

---

## 三、技术细节与接手须知

1. **交互音效组件（`SoundEffectHelper`）安排**：
   - 本阶段暂未引入音频播放通道或依赖，`core/ui` 音效组件与 `cards.mp3` / `delete_sound.mp3` / `magic.mp3` / `start.mp3` 资产将于 **Phase 5（迁移 `organize` 滑卡整理）** 时按双端通道（Android `SoundPool` / iOS `AVAudioPlayer`）一并接入。
2. **隐私政策与开源许可路由状态**：
   - `PrivacyScreen` 与 `OpenSourceLicensesScreen` 及对应路由 `/settings/privacy`、`/settings/licenses` 已完整迁移；严格遵循原工程 `SettingsScreen.kt` 界面结构，主设置页暂未自行添加额外跳转按钮（回调参数已预留）。
3. **下一步衔接（Phase 4）**：
   - 进入 `lib/features/clean/`（相似照片分组清理、低画质照片清理与待删废纸篓队列）与 `lib/features/compress/`（图片与视频压缩及断点续传状态管理）迁移。
