# Relive Flutter 工程防翻车与性能底线纪律（Rules）

> **适用对象**：本仓库的所有 AI 与人工开发工作（底层数据流、并发调度、原生桥接、UI 性能与架构评审）  
> **生效范围**：项目全局架构与技术实现（与 `rules-ui-fidelity.md` UI 纪律、`rules-code-style.md` 代码风格并列为三大底线铁律）  
> **目标环境**：Flutter 3.44+ / Dart 3.12+；双端现代宿主基线锁定为 **Android 15（API 35，`minSdk = 35`）** 与 **iOS 16.0+**  
> **配套文档**：`.agent/rules/nemorules.md`（行为硬约束）· `docs/rules-ui-fidelity.md` · `docs/rules-code-style.md`

---

## 0. 核心总纲与双端现代宿主铁律

> **“跑得通”不等于“合格”。**  
> 必须确保每一行代码都满足：**真机 120Hz 滑动与手势交互不掉帧、切到后台不发热偷跑电、双端现代系统权限与存储不闪退、模块之间不缠绕、原生异常不导致应用崩溃。**

### 0.1 零低版本兼容污染铁律（严禁历史版本分支）
- **铁律**：原生宿主仅运行在 **Android 15+（`minSdk = 35`）** 与 **iOS 16.0+** 现代环境。
- **严禁**在 `android/` 的 Kotlin 代码中编写 `if (Build.VERSION.SDK_INT >= ...)` 分支判断，**严禁**在 `ios/` 的 Swift 代码中引入老旧系统 `#available` 降级分支或已废弃框架（如 `AssetsLibrary`）。
- 所有老旧系统的兼容分支全部视为代码污染，原生侧直接且唯一地调用对应平台的现代原生 API。

---

## 1. 流畅度与高刷性能铁律（Flutter 防掉帧）

相册整理应用具有海量高清媒体、快速滑动与连续手势的特点，对帧率稳定性要求极高。凡违反以下规则的代码一律拒绝入库：

### 1.1 列表与网格强制稳定 `Key` 绑定
- `ListView.builder`、`GridView.builder`、`SliverList`、`SliverGrid` 中的动态媒体项或可增删变更的条目，**必须提供稳定且唯一的 `ValueKey`（如 `ValueKey(item.id)`）**。
- **严禁**使用列表索引 `index` 作为唯一键，防止删减、撤销或重排时导致状态错乱与整树重建。

### 1.2 精准控制重建范围，严禁在 `build()` 中执行重操作
- **严禁**在 `build()` 方法体内部执行大列表的 `sort`、`where`、`toList` 分组等高开销变换，或临时创建 `AnimationController`、`ScrollController`、`RegExp` 等对象。
- **强制规范**：
  - 列表过滤、分组与统计派生计算必须在控制器（`ChangeNotifier`）或后台计算中完成并缓存不可变结果。
  - 状态监听优先使用 `ListenableBuilder` / `ValueListenableBuilder` 包裹最小变动子树，避免整页根组件无意义重建；能使用 `const` 构造函数的静态子树一律加 `const`。

### 1.3 渲染管线克制与内存保护（放弃液态玻璃折射）
- 本项目已明确**放弃液态玻璃折射渲染特效**，严禁在常规列表卡片、底部导航或滚动容器上使用高开销的嵌套 `BackdropFilter`、`ImageFilter.blur` 或频繁触发离屏渲染的 `saveLayer`（`ShaderMask` / 半透明裁剪叠加）。
- **缩略图解码约束**：相册网格与卡片预览图必须传递合理的解码分辨率限制（如 `cacheWidth` / `cacheHeight` 或原生端按目标像素尺寸直接输出缩略图），严禁将上千万像素原图直接解码进常规列表内存导致 OOM 或滚动掉帧。
- 对高频率局部动画（如滑卡跟手位移、粒子撒花绘制），合理使用 `RepaintBoundary` 隔离重绘边界，避免连带触发底层页面重绘。

---

## 2. 异步并发、Isolate 与生命周期释放铁律

### 2.1 CPU 密集计算强制下沉到 `Isolate`
- **严禁**在主 Isolate（UI 线程）执行大批量相似图特征比对、海量媒体分组统计汇总、大体积图片压缩编码或重度 JSON 解析。
- **强制规范**：上述纯 Dart 计算统一通过 `Isolate.run(...)` 脱离 UI 线程执行；涉及图像识别（ML Kit）与视频转码（Media3）则在 Android 原生后台线程调度并通过 `EventChannel` 回传进度。

### 2.2 资源与控制器成对释放（防泄漏与后台偷跑）
- 所有 `AnimationController`、`ScrollController`、`PageController`、`TextEditingController`、视频播放控制器以及 `StreamSubscription` 必须在 `State.dispose()` 或控制器 `dispose()` 中严格释放。
- 异步操作（如网络/平台通道返回）后更新组件状态前，**必须检查 `mounted`（或控制器未销毁标记）**。
- 视频预览与沉浸式播放流在切出当前页面、切换前后台（`AppLifecycleListener` / `WidgetsBindingObserver`）或卡片滑走后，必须立即暂停并按需释放底层解码器实例，严禁后台静默解码耗电发热。

---

## 3. 相册与双端现代系统能力铁律

### 3.1 现代相册存储唯一规范
- **严禁**在 Dart 或原生代码中绕过系统相册管理机制直接按硬编码绝对路径删除或改写公有媒体文件。
- **强制规范**：
  - **Android 15 侧**：媒体查询通过 `ContentResolver.query()` 结合 `MediaStore`；批量移入回收站与永久删除必须调用 `MediaStore.createTrashRequest()`、`MediaStore.createDeleteRequest()` 或 `MediaStore.createWriteRequest()` 唤起系统原生确认弹窗。
  - **iOS 16+ 侧**：媒体查询与缩略图加载通过 `PHAsset`、`PHCachingImageManager`；删除或相册整理必须通过 `PHPhotoLibrary.shared().performChanges`（`PHAssetChangeRequest.deleteAssets`）触发系统原生授权确认。

### 3.2 纯净的现代权限模型
- **Android 宿主权限**严格对齐 `原项目/Relive` 基线（`READ_MEDIA_IMAGES`、`READ_MEDIA_VIDEO`、`READ_MEDIA_VISUAL_USER_SELECTED`、`ACCESS_MEDIA_LOCATION`、`MANAGE_EXTERNAL_STORAGE`），**严禁**引入 `READ_EXTERNAL_STORAGE` / `WRITE_EXTERNAL_STORAGE`。
- **iOS 宿主权限**声明 `NSPhotoLibraryUsageDescription` 与 `NSPhotoLibraryAddUsageDescription`，并正确处理 `PHAuthorizationStatus.authorized` 与 `limited`（用户部分选图）状态。
- 权限请求与状态响应统一下沉至 `core/platform/permissions_channel.dart` 与双端桥接层，UI 仅响应授权状态。

### 3.3 原生沉浸式安全区与返回手势
- 双端统一通过 `SafeArea`、`MediaQuery.paddingOf(context)`、`MediaQuery.viewInsetsOf(context)` 适配系统状态栏、刘海/灵动岛、手势导航条与软键盘安全区域，**严禁使用固定写死的栏高度常量**。
- Android 保留默认预测性返回能力，iOS 保留侧滑返回手势，Flutter 侧结合 `PopScope` 与 `go_router` 确保返回栈行为可预期。

---

## 4. 模块解耦与单向依赖铁律

```text
                     ┌──────────┐
                     │   app    │ (路由组装与全局依赖注入)
                     └────┬─────┘
         ┌────────────────┼────────────────┐
         ▼                ▼                ▼
┌────────────────┐┌────────────────┐┌────────────────┐
│features/organize││ features/feed  ││features/settings│ (各 Feature 互不知晓)
└────────┬───────┘└────────┬───────┘└────────┬───────┘
         │                 │                 │
         └─────────────────┼─────────────────┘
                           ▼
               ┌───────────────────────┐
               │         core/*        │ (基础底座，禁止反向引用 Feature)
               └───────────────────────┘
```

1. **Feature 间横向隔离（绝对禁令）**：`lib/features/` 下的任意业务目录**严禁**导入同级其他 `lib/features/*` 目录的文件。跨特性跳转必须经 `app/` 路由转发，共享数据必须通过 `core/media/` 仓库广播状态。
2. **Core 模块纯净性**：`lib/core/` 下任何文件**严禁**导入 `lib/features/` 或 `lib/app/`。
3. **Model 绝对纯净**：`lib/core/model/` 仅允许导入 Dart 核心库，严禁导入 `package:flutter/...` 或平台通道包。

---

## 5. 健壮性与防崩溃铁律（安全底线）

### 5.1 严禁空 `catch` 假装没看见
- **严禁**出现无任何处理的空异常捕获：
  ```dart
  // ❌ 违规阻断
  try {
    await fileOps.deleteMedia(ids);
  } catch (e) {}
  ```
- **合规**：必须记录结构化错误日志或映射为失败态，向调用端返回 `ReliveFailure` 并在界面给出明确反馈。

### 5.2 底层与通道异常不上浮导致未捕获崩溃
- `PlatformException`、原生 `SecurityException`、IO 异常、编解码错误，在 `core/platform/` 与 `core/media/` 仓库边界必须统一捕获，并包装为密封类 `ReliveFailure(ReliveException)`。
- UI 控制器只负责消费 `ReliveResult` 状态展示提示，严禁因为底层通道异常导致界面白屏或进程闪退。

---

## 6. 自动化审计违规清单（提交前机器与人工阻断核验）

| 编号 | 检查项 | 违规判据（命中即阻断） | 阻断级别 |
|---|---|---|---|
| **E1** | `build()` 内重计算/建控制器 | 在 `Widget.build()` 中直接执行复杂列表排序、过滤或实例化控制器 | 🔴 阻断 |
| **E2** | 缺失控制器释放 | 定义了 `AnimationController`/`ScrollController`/播放器未在 `dispose()` 释放 | 🔴 阻断 |
| **E3** | 列表缺失稳定 Key | 动态媒体列表/网格构建项未指定基于稳定 ID 的 `ValueKey` | 🔴 阻断 |
| **E4** | 高开销离屏特效残留 | 引入液态玻璃折射管线或在滚动列表中滥用大面积 `BackdropFilter` | 🔴 阻断 |
| **E5** | 绕过分区存储删写 | 在 Dart 或原生层直接通过硬编码 `/storage/` 路径删除公有相册资产 | 🔴 阻断 |
| **E6** | Feature 横向交叉依赖 | `lib/features/A` 中存在 `features/B` 的 `import`；或 `core/` 导入 `features/` | 🔴 阻断 |
| **E7** | 空异常吞没 | 代码中出现 `catch (...) {}` 且主体为空或仅注释 | 🔴 阻断 |
| **E8** | 历史版本分支污染 | `android/` 源码中出现 `Build.VERSION.SDK_INT`，或 `ios/` 源码中出现过时兼容分支 / `AssetsLibrary` | 🔴 阻断 |
| **E9** | 静态分析报错或未确认混装 | `flutter analyze` 存在未解决错误/警告，或未经用户确认混装不同签名的 Debug/Release 包 | 🔴 阻断 |

---

> **给 AI 的最终纪律**：你编写的代码不仅要视觉与功能对齐原工程，更要具备高水准的 Flutter 性能与稳定性。违背上述任何一条性能与安全铁律的代码，一律禁止保留或合入。
