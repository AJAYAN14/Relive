# Phase 1 交接文档：核心领域模型、多语言全量收编与偏好持久化

> **阶段编号**：Phase 1  
> **前置交接**：[phase-0-ios-and-docs.md](file:///e:/Android/Relive/docs/handovers/phase-0-ios-and-docs.md)  
> **参考基线**：`原项目/Relive/core/model`、`原项目/Relive/core/common` 及各模块 `res/values*/strings.xml`  
> **当前状态**：Phase 1 已全部完成，所有模型、工具、289 条中英文 ARB 文案与偏好持久化服务均已实现并通过测试验证。

---

## 一、本次完成的工作内容

1. **纯 Dart 领域模型迁移（`lib/core/model/`，零 Flutter UI 依赖）**
   - [media_item.dart](file:///e:/Android/Relive/lib/core/model/media_item.dart)：迁移 `MediaItem`，完整保留 22 个核心属性、`isVideo` / `isPhoto` 派生 getter、值相等实现及原生通道映射转换方法（`fromMap` / `toMap`）。
   - [app_stats.dart](file:///e:/Android/Relive/lib/core/model/app_stats.dart)：迁移 `AppStats` 及 JSON 序列化。
   - [compression_resume_state.dart](file:///e:/Android/Relive/lib/core/model/compression_resume_state.dart)：迁移 `CompressionResumeState` 及 JSON 序列化。
   - [swipe_direction.dart](file:///e:/Android/Relive/lib/core/model/swipe_direction.dart)：迁移 `SwipeDirection` 枚举（`left`、`right`、`up`、`down`）。
   - [undo_action.dart](file:///e:/Android/Relive/lib/core/model/undo_action.dart)：使用 Dart 3 `sealed class UndoAction` 迁移 `UndoTrash`、`UndoLike`、`UndoKeep`、`UndoMove`。
   - [undo_animation_target.dart](file:///e:/Android/Relive/lib/core/model/undo_animation_target.dart)：迁移 `UndoAnimationTarget`。
   - [smart_album_definition.dart](file:///e:/Android/Relive/lib/core/model/smart_album_definition.dart)：迁移 `DateRange`、`AlbumRules`、`SmartAlbumDefinition` 及 JSON 序列化。
   - [relive_result.dart](file:///e:/Android/Relive/lib/core/model/relive_result.dart)：实现跨层统一密封结果 `ReliveResult<T>`（`ReliveSuccess`、`ReliveFailure`）与结构化异常 `ReliveException`。

2. **多语言体系与全量 ARB 词条收编**
   - [app_language.dart](file:///e:/Android/Relive/lib/core/l10n/app_language.dart)：迁移 `AppLanguage` 15 种语言枚举及其原生自称名，支持历史中文编码（`zh-CN` / `zh-TW`）兼容迁移、系统语言推断及当前已收编 ARB 语种的安全回退映射。
   - 全量解析 `原项目/Relive` 所有模块下的 `strings.xml`，完整收编 **289 条英文词条与 289 条简体中文词条**至 [app_en.arb](file:///e:/Android/Relive/lib/l10n/app_en.arb) 与 [app_zh.arb](file:///e:/Android/Relive/lib/l10n/app_zh.arb)，保留全部占位符语义并重新生成 `app_localizations*.dart`。

3. **公共工具与偏好持久化服务**
   - [lunar_calendar.dart](file:///e:/Android/Relive/lib/core/common/lunar_calendar.dart) 与 [holiday_calculator.dart](file:///e:/Android/Relive/lib/core/common/holiday_calculator.dart)：使用纯 Dart 1900–2100 年农历码表实现与原工程一致的公历/农历节日识别（含春节、端午、中秋与闰月忽略逻辑）。
   - [media_format_extensions.dart](file:///e:/Android/Relive/lib/core/common/media_format_extensions.dart)：迁移快门速度与文件体积格式化扩展方法。
   - [context_extensions.dart](file:///e:/Android/Relive/lib/core/common/context_extensions.dart)：提供 `context.l10n` 便捷访问扩展。
   - 引入官方持久化依赖 `shared_preferences`（[pubspec.yaml](file:///e:/Android/Relive/pubspec.yaml)），实现 [preferences_service.dart](file:///e:/Android/Relive/lib/core/preferences/preferences_service.dart)，完整保留原 `PreferencesManager` 的全部持久化键名、默认值、JSON 异常安全降级与状态通知机制。

4. **应用依赖装配与动态主题/语言联动**
   - 新增 [app_dependencies.dart](file:///e:/Android/Relive/lib/app/app_dependencies.dart)，统一管理应用启动初始化依赖。
   - 更新 [relive_app.dart](file:///e:/Android/Relive/lib/app/relive_app.dart)、[main.dart](file:///e:/Android/Relive/lib/main.dart) 与 [app_router.dart](file:///e:/Android/Relive/lib/app/app_router.dart)，接入 `PreferencesService` 驱动的实时语言环境切换与深/浅色静态主题切换。

---

## 二、验证记录（均在最后一次代码改动后实测通过）

| 检查项 | 命令 | 结果 | 覆盖范围 |
|---|---|---|---|
| 多语言代码生成 | `flutter gen-l10n` | 通过 | 289 条 EN + 289 条 ZH ARB 词条 |
| 静态分析 | `flutter analyze` | 通过（`No issues found!`） | 全仓库 Dart 代码 |
| 全量测试 | `flutter test` | 通过（20/20 用例全绿） | 领域模型序列化、农历与节日/闰月判断、格式化、15 语言映射、偏好持久化与动态主题语言切换 |

测试文件清单：
- [core_models_test.dart](file:///e:/Android/Relive/test/core/model/core_models_test.dart)
- [holiday_and_format_test.dart](file:///e:/Android/Relive/test/core/common/holiday_and_format_test.dart)
- [app_language_test.dart](file:///e:/Android/Relive/test/core/l10n/app_language_test.dart)
- [preferences_service_test.dart](file:///e:/Android/Relive/test/core/preferences/preferences_service_test.dart)
- [widget_test.dart](file:///e:/Android/Relive/test/widget_test.dart)

---

## 三、发现与接手须知

1. **多语言译文覆盖现状**：
   - 原项目 289 条业务文案目前在 `原项目/Relive` 中仅存在英文与简体中文 `strings.xml`；另有早期 `FeedNavStrings.kt` 包含部分实况流词条的繁体/日/韩译文（已在 [migration-notes.md](file:///e:/Android/Relive/docs/migration-notes.md) 登记）。当选择其余 13 种语言时，当前架构会安全回退为英文展示，后续可随时追加对应 `app_<lang>.arb` 而无需修改业务代码。
2. **公历与农历节日优先级**：
   - 严格沿用原项目逻辑：先匹配公历节日（元旦、情人节、五一、儿童节、十一国庆），未命中再匹配农历非闰月节日（春节、端午、中秋）。例如 2025 年 10 月 6 日（国庆假期兼中秋）优先返回 `"National Day Holiday"`。
3. **下一步衔接（Phase 2）**：
   - 进入双端原生平台通道与媒体底座开发（`lib/core/platform/`、`lib/core/media/`、`android/.../bridge/`、`ios/Runner/Bridge/`）。
