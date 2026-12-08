# Relive Flutter 架构与迁移设计方案

> 版本：v2.0（Flutter 重写版）  
> 参考基线：`原项目/Relive`（原生 Android Kotlin + Jetpack Compose 工程）  
> 目标环境：Flutter 3.44+ / Dart 3.12+，面向 **Android 15+（`minSdk = 35`）与 iOS 16.0+** 双端，应用标识符统一为 `com.jian.relive`

---

## 一、重写背景与技术选型决策

### 1.1 原项目资产盘点

位于 `原项目/Relive` 的工程已完成功能模块化，涵盖：
- **壳工程 (`app`)**：应用入口、底部导航容器、启动页、权限与 `key/relive_key` 正式签名配置。
- **核心底座 (`core`)**：
  - `model`：`MediaItem`、`AppStats`、`CompressionResumeState`、`SwipeDirection`、`UndoAction`、`UndoAnimationTarget`
  - `common`：`AppLanguage`（15 种语言枚举）、`PreferencesManager`、`HolidayUtils`、`MediaFormatUtils`、导航抽象
  - `ui`：静态配色与排版主题（`Color.kt`、`Type.kt`、`Theme.kt`）、通用组件（全屏查看、文本滚动/滑动、骨架屏、粒子撒花）、液态玻璃特效组件（已确认在 Flutter 版中放弃）
  - `media`：`MediaRepository`、`FileOperationManager`、`MediaAnalysisManager`、`ImageAnalyzer`（Google ML Kit 图像标注与人脸检测）、`MotionPhotoHelper`、`VideoPlayerCache`、`MediaShareHelper`
- **六大业务特性 (`feature`)**：
  1. `organize`：滑卡整理、深度整理、文件夹拖放、过滤器、月份视图、撤销队列、删除复核弹窗
  2. `feed`：喜欢列表与沉浸式视频/动图流回顾
  3. `stats`：相册统计、热力图与摄影画像
  4. `clean`：相似照片分组清理、低画质照片识别清理
  5. `compress`：图片与视频压缩及断点续传状态管理
  6. `settings`：设置、语言切换、隐私说明、开源许可、首启欢迎页

### 1.2 Flutter 官方最佳实践选型

| 维度 | 选型方案 | 决策依据 |
|---|---|---|
| **总体架构** | 官方推荐分层架构（UI 视图层 → 特性控制器层 → Repository 仓库层 → 原生平台通道层） | 依赖严格单向向下，边界清晰，无多余模板代码 |
| **状态管理** | 原生 `ChangeNotifier` / `ValueNotifier` + 不可变状态对象 | 无第三方框架运行时或代码生成包袱，配合精确监听实现最小范围重建 |
| **依赖装配** | 显式构造注入容器 `AppDependencies` | 对应原项目 `AppGraph`，启动一次初始化，依赖关系可静态追踪、易于测试替身替换 |
| **路由导航** | `go_router`（配合 `StatefulShellRoute` 管理底部标签栈与独立全屏路由） | Flutter 官方生态标准路由，支持类型安全参数、系统返回手势与清晰路由守卫 |
| **多语言** | `flutter_localizations` + `intl` + ARB 生成代码 | 官方标准多语言流水线，支持应用内切换语言并实时刷新界面 |
| **图形与性能** | **放弃液态玻璃折射特效**，采用标准高性能 Material 组件与轻量半透明层 | 避免大面积高频离屏渲染（`saveLayer` / 多重 `BackdropFilter`），确保真机高刷流畅度 |
| **原生桥接** | 双端原生平台通道（Android Kotlin + iOS Swift，`MethodChannel` / `EventChannel`） | Android 侧复用 `原项目/Relive` 的 MediaStore、ML Kit、Media3 能力；iOS 侧原生对接 Photos、Vision、AVFoundation |

---

## 二、总体架构与目录结构

采用单一 Flutter 包配合清晰的逻辑分层与目录边界，避免多包管理带来的构建割裂，同时用结构约定与 lint/检查规则保证模块解耦：

```text
Relive/
├── lib/
│   ├── main.dart                     # 应用入口：初始化依赖并挂载 ReliveApp
│   ├── app/                          # 壳层：应用组装、路由表、底部导航壳
│   │   ├── app_dependencies.dart     # 全局仓库与服务装配容器
│   │   ├── app_router.dart           # go_router 路由配置与导航壳
│   │   ├── app_shell_screen.dart     # 底部导航栏容器（替代原液态导航）
│   │   └── relive_app.dart           # MaterialApp.router、主题与多语言绑定
│   ├── core/                         # 核心底座（禁止引用 features/）
│   │   ├── model/                    # 纯 Dart 领域模型（MediaItem 等）
│   │   ├── theme/                    # 静态颜色、排版与 ThemeData 组装
│   │   ├── l10n/                     # 多语言配置与语言元数据（AppLanguage）
│   │   ├── preferences/              # 本地偏好持久化服务
│   │   ├── platform/                 # 原生 MethodChannel / EventChannel 封装
│   │   ├── media/                    # 媒体仓库、文件操作、分析缓存、分享、格式工具
│   │   └── ui/                       # 通用纯 UI 组件、动效工具、全屏查看器、撒花动画
│   └── features/                     # 六大业务特性（彼此禁止横向依赖）
│       ├── organize/                 # 滑卡整理主流程
│       ├── feed/                     # 喜欢列表与沉浸式回顾
│       ├── stats/                    # 摄影画像与统计
│       ├── clean/                    # 相似与低质照片清理
│       ├── compress/                 # 图片与视频压缩
│       └── settings/                 # 设置、语言、隐私、开源许可、欢迎页
├── lib/l10n/                         # ARB 多语言资源模板与翻译文件
├── android/                          # Android 宿主工程（minSdk = 35）
│   └── app/src/main/kotlin/com/jian/relive/
│       ├── MainActivity.kt
│       └── bridge/                   # Android 原生媒体、ML Kit、压缩、权限与分享通道
├── ios/                              # iOS 宿主工程（iOS 16.0+）
│   └── Runner/
│       ├── AppDelegate.swift
│       └── Bridge/                   # iOS 原生 Photos、Vision、AVFoundation、权限与分享通道
├── test/                             # 单元测试与组件测试
├── docs/                             # 架构、规范文档与迁移台账
└── 原项目/                            # 原生工程只读参考基线（严禁改动）
```

### 2.1 每个 `feature` 内部标准结构

```text
lib/features/organize/
├── organize_screen.dart              # 对路由暴露的入口页面
├── organize_controller.dart          # ChangeNotifier 状态控制器与业务动作
├── model/                            # 本特性私有状态与筛选模型
└── widgets/                          # 本特性专属拆分组件
```

---

## 三、模块依赖矩阵与隔离原则

| 层级 / 目录 | 允许依赖 | 严禁依赖 |
|---|---|---|
| `lib/app/` | `features/*`、`core/*` | — |
| `lib/features/organize`、`feed`、`stats`、`clean`、`compress` | `core/model`、`core/theme`、`core/l10n`、`core/preferences`、`core/media`、`core/ui` | 其他任何 `features/*` |
| `lib/features/settings` | `core/model`、`core/theme`、`core/l10n`、`core/preferences`、`core/ui` | `core/media`、其他 `features/*` |
| `lib/core/media` | `core/model`、`core/platform`、`core/l10n` | `core/ui`、`features/*` |
| `lib/core/ui` | `core/model`、`core/theme`、`core/l10n` | `core/media`、`features/*` |
| `lib/core/model` | 仅 Dart 标准库 | Flutter UI、任何其他模块 |

**跨特性通信规则**：
1. 跨特性页面跳转统一通过 `go_router` 路由表触发，禁止一个特性直接导入另一个特性的页面或控制器。
2. 跨特性数据同步（如在整理页删除或收藏照片后同步更新统计、清理、回顾页）：统一由 `MediaRepository`（继承 `ChangeNotifier` 或暴露广播状态）驱动，任何特性通过 `FileOperationService` 完成写操作并刷新仓库后，所有监听该仓库的页面自动更新。

---

## 四、双端原生平台通道划分设计（Android + iOS）

为兼顾性能、零额外联网风险以及双端系统级相册与隐私弹窗的精确控制，`lib/core/platform/` 定义统一的平台通道协议，Android（Kotlin）与 iOS（Swift）各自对接现代原生系统能力：

| 通道名称 | 职责与双端原生实现映射 | 通信方式 |
|---|---|---|
| `com.jian.relive/permissions` | 媒体权限检查与授权引导（Android 15：`READ_MEDIA_IMAGES` / `READ_MEDIA_VIDEO` / `READ_MEDIA_VISUAL_USER_SELECTED` 等；iOS 16+：`PHPhotoLibrary.requestAuthorization` 与有限访问选择器） | `MethodChannel` |
| `com.jian.relive/media_library` | 相册媒体查询、视口尺寸缩略图、EXIF 读取、系统确认删除/移入回收站（Android：`MediaStore.createTrashRequest` / `createDeleteRequest`；iOS：`PHAssetChangeRequest.deleteAssets`）、相册/目录整理与系统分享 | `MethodChannel` |
| `com.jian.relive/media_analysis` | 纯端侧智能分析（图像标注与人脸检测、低质特征提取；Android：Google ML Kit；iOS：Apple `Vision` 框架 `VNClassifyImageRequest` / `VNDetectFaceRectanglesRequest`） | `MethodChannel` + `EventChannel`（批量进度回调） |
| `com.jian.relive/media_processing` | 视频压缩、图片压缩与实况/动态照片解析（Android：Media3 Transformer + Motion Photo；iOS：`AVFoundation` `AVAssetExportSession` + Live Photo 解析） | `MethodChannel` + `EventChannel`（压缩进度回调） |
| `com.jian.relive/video_feed` | 沉浸式回顾与卡片视频/实况流播放（优先评估官方 `video_player` 插件与原生纹理视图性能） | 官方插件 / 平台视图 |

---

## 五、分阶段迁移路线图

| 阶段 | 目标与内容 | 产出与验证标准 |
|---|---|---|
| **Phase 0：工程初始化** | 在根目录创建 Android + iOS 双端 Flutter 工程；配置 `com.jian.relive` 包名与 Bundle ID、Android `minSdk = 35` 与 `key/relive_key` Release 签名、iOS 16.0+ 与相册权限描述；清理模板残留 | `flutter analyze` 与 `flutter test` 通过；双端配置就绪 |
| **Phase 1：底座模型、主题与多语言** | 迁移 `core/model` 全量数据模型；从 `原项目/Relive` 提取 `AppColors`、`AppTypography`、`AppTheme`；搭建 `flutter_localizations` + ARB 多语言与 `PreferencesService` | 静态主题色与深浅色方案对齐；语言切换即时生效；`core/model` 单元测试通过 |
| **Phase 2：双端原生通道与媒体底座** | 实现双端（Android Kotlin + iOS Swift）权限、媒体库查询/系统删除、分享、EXIF、端侧图像分析、压缩与实况解析通道；完成 `MediaRepository` 与 `MediaAnalysisService` | 双端通道协议一致；能在真机安全加载相册、执行系统删除确认、触发端侧分析与分享 |
| **Phase 3：设置与轻量业务迁移** | 按由简到繁顺序迁移 `settings`（含欢迎页、语言、隐私、开源许可）与 `stats`（摄影画像与热力图） | 页面视觉参数对齐原工程；无硬编码文案与色值 |
| **Phase 4：清理与压缩迁移** | 迁移 `clean`（相似照片、低质照片）与 `compress`（图片压缩、视频压缩与续传状态） | 后台分析与压缩进度流畅反馈，不阻塞 UI 线程 |
| **Phase 5：回顾与核心整理迁移** | 迁移 `feed`（喜欢列表、沉浸式视频/动图流）与 `organize`（滑卡整理、过滤器、文件夹拖放、月份视图、撤销队列、撒花动效） | 核心手势跟手、滑卡与切换无明显掉帧，播放器切换释放干净 |
| **Phase 6：全量核验与打包交付** | 运行全量工程审计（色值/文案/性能红线/依赖隔离检查）；执行 `flutter analyze`、`flutter test` 与 Release APK 编译真机回归测试 | 全部审计项零阻断；Release 包核心流程端到端冒烟通过 |

---

## 六、验收标准

1. `flutter analyze` 零警告零错误，全量单元测试通过，`flutter build apk --release` 成功生成签名产物。
2. 严守目录隔离：`lib/features/` 下无交叉导入，`lib/core/` 无反向引用 `lib/features/`。
3. 严守 UI 与性能纪律：无任何模板残留，无动态取色，无源外色值与硬编码界面文案，高刷滚动与卡片拖拽流畅无卡顿。
4. 原生权限与存储完全符合 Android 15 与现代 iOS 规范，无过时低版本兼容冗余代码。
