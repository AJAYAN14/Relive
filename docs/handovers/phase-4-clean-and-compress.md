# Phase 4 交接文档：相似/低质清理与图片/视频压缩迁移

> **阶段编号**：Phase 4  
> **前置交接**：[phase-3-ui-settings-stats.md](file:///e:/Android/Relive/docs/handovers/phase-3-ui-settings-stats.md)  
> **参考基线**：`原项目/Relive/feature/clean`、`原项目/Relive/feature/compress`  
> **当前状态**：Phase 4 已完成，`ReliveThumbnail`、`clean` 清理特性与 `compress` 压缩特性均已迁移落地，并通过静态分析、全量测试与合规审计。

---

## 一、本次完成的工作内容

1. **通用异步缩略图组件（`lib/core/ui/`）**
   - [relive_thumbnail.dart](file:///e:/Android/Relive/lib/core/ui/relive_thumbnail.dart)：实现纯 UI 异步缩略图组件，内置上限 120 条目的 LRU 内存缓存、骨架屏占位与 `cacheWidth` / `cacheHeight` 解码分辨率限制，不反向依赖 `core/media`。

2. **`clean` 清理特性迁移（`lib/features/clean/`）**
   - [clean_models.dart](file:///e:/Android/Relive/lib/features/clean/model/clean_models.dart)：迁移 `CleanTab`、`LowQualityReason`（7 种判定原因）、`SimilarPhotoGroup`、`LowQualityItem`、`UndoCleanAction` 密封类与 `CleanState`。
   - [clean_controller.dart](file:///e:/Android/Relive/lib/features/clean/clean_controller.dart)：联动 `MediaRepository`、`MediaAnalysisService` 与 `FileOperationService`，通过 `Isolate.run` 在后台线程执行 dHash 相似照片聚类（汉明距离 `<= 7`、`120` 秒时间窗、同 2 秒实况与静态防误判）及低质照片筛选（小文件、低分辨率、纯色、过暗、过曝、模糊、闭眼），并实现单步撤销与系统回收站确认删除。
   - 界面层：[clean_screen.dart](file:///e:/Android/Relive/lib/features/clean/clean_screen.dart)、[clean_shared_components.dart](file:///e:/Android/Relive/lib/features/clean/widgets/clean_shared_components.dart)、[similar_photos_section.dart](file:///e:/Android/Relive/lib/features/clean/widgets/similar_photos_section.dart)、[low_quality_section.dart](file:///e:/Android/Relive/lib/features/clean/widgets/low_quality_section.dart)（含 3 层叠卡片手势拖拽、印章角标、弹簧回弹与浮动撤销按钮）。

3. **`compress` 压缩特性迁移（`lib/features/compress/`）**
   - [compress_models.dart](file:///e:/Android/Relive/lib/features/compress/model/compress_models.dart)：迁移图片画质档位（`small` / `balanced` / `sharp` / `original`）、视频码率档位（`low` / `balanced` / `high`）、月度分组、`VisibleVideoEntry`、`CompressionSummary` 与 `CompressState`。
   - [compress_controller.dart](file:///e:/Android/Relive/lib/features/compress/compress_controller.dart)：实现图片与视频批量压缩流程、实时进度事件流汇总、基于 `PreferencesService` 的断点续传队列持久化（`imageCompressResume` / `videoCompressResume`）与 `AppStats.savedSize` 累加、前 40 条可见视频时长预热及压缩前体积估算、以及压缩后原文件移入系统废纸篓操作。
   - 界面层：[compress_screen.dart](file:///e:/Android/Relive/lib/features/compress/compress_screen.dart)、[compress_shared_components.dart](file:///e:/Android/Relive/lib/features/compress/widgets/compress_shared_components.dart)、[image_compression_section.dart](file:///e:/Android/Relive/lib/features/compress/widgets/image_compression_section.dart)（5 列月度网格 + 横向滑动连选 + 整月全选）、[video_compression_section.dart](file:///e:/Android/Relive/lib/features/compress/widgets/video_compression_section.dart) 及内嵌 `ReliveConfetti` 的结果汇总页面。

4. **路由表接入（`lib/app/`）**
   - 更新 [app_router.dart](file:///e:/Android/Relive/lib/app/app_router.dart)：注册 `/clean`（`AppRoutes.clean`）与 `/compress`（`AppRoutes.compress`）全屏路由，并采用作用域路由宿主确保离开页面时严格释放控制器。

---

## 二、验证记录（均在最后一次修改后实测通过）

| 检查项 | 命令 | 结果 | 覆盖范围 |
|---|---|---|---|
| 静态分析 | `flutter analyze` | 通过（`No issues found!`） | 全仓库 Dart 代码 |
| 全量测试 | `flutter test` | 通过（42/42 用例全绿） | 覆盖 Phase 1–3 全部用例及新增 `clean` 聚类/低质/撤销/删图与 `compress` 续传/估算/网格交互测试 |
| 合规与隔离审计 | PowerShell 全量规则扫描 | 零违规 | 无色值泄漏、无动态取色、无模板残留、无 `core/` 反向依赖或 `features/` 交叉导入、`原项目/` 零修改 |

新增测试文件：
- [clean_controller_and_screen_test.dart](file:///e:/Android/Relive/test/features/clean/clean_controller_and_screen_test.dart)
- [compress_controller_and_screen_test.dart](file:///e:/Android/Relive/test/features/compress/compress_controller_and_screen_test.dart)

---

## 三、技术细节与接手须知

1. **低质照片判定阈值对齐**：
   - Phase 2 在通道模型 `MediaAnalysisResult.isLowQuality` 上提供了通用快捷属性（`solidColorStdDev < 10.0`），而 `CleanController` 严格对齐原工程 `CleanViewModel.kt` 阈值（纯色 `< 5.0`、截屏排除曝光/模糊判定等），二者互不冲突。
2. **控制器生命周期与全局服务**：
   - `CleanController` 与 `CompressController` 通过路由宿主组件在进入 `/clean` 或 `/compress` 时按需创建并在退出时释放，避免常驻后台扫描消耗内存。
3. **下一步衔接（Phase 5）**：
   - 迁移 `feed`（喜欢列表、随记评论与弹幕、沉浸式视频/实况播放流）与 `organize`（滑卡整理主流程、过滤器、月份视图、相册拖放、撤销队列、深度整理导航入口与双端音效通道 `SoundEffectHelper`）。
