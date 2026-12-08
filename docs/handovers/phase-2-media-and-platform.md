# Phase 2 交接文档：双端原生平台通道与媒体底座

> **阶段编号**：Phase 2  
> **前置交接**：[phase-1-core-foundation.md](file:///e:/Android/Relive/docs/handovers/phase-1-core-foundation.md)  
> **参考基线**：`原项目/Relive/core/media`、`原项目/Relive/app/MainActivity.kt`、`原项目/Relive/feature/compress/CompressViewModel.kt`  
> **当前状态**：Phase 2 已完成，Dart 跨端通道契约、Android/iOS 双端桥接实现、共享媒体仓库与分析/压缩服务均已落地，并通过单元测试、合规扫描与 Android Release APK 编译校验。

---

## 一、本次完成的工作内容

1. **Dart 跨端平台通道契约（`lib/core/platform/`）**
   - [platform_channels.dart](file:///e:/Android/Relive/lib/core/platform/platform_channels.dart)：集中定义 4 组方法通道与 2 组进度事件流通道常量。
   - [permissions_channel.dart](file:///e:/Android/Relive/lib/core/platform/permissions_channel.dart)：定义 `PermissionSnapshot`、`PermissionsPlatformService` 与 `MethodChannelPermissionsService`（支持完整相册、部分选定访问、所有文件管理权限与受限图库重选）。
   - [media_library_channel.dart](file:///e:/Android/Relive/lib/core/platform/media_library_channel.dart)：定义相册全量拉取、EXIF 补全、按视口尺寸解码缩略图、视频时长读取、移动归档、回收站/永久删除、系统分享与实况/动态照片视频提取契约。
   - [media_analysis_channel.dart](file:///e:/Android/Relive/lib/core/platform/media_analysis_channel.dart)：定义图像标签识别、批量画质/人脸闭眼扫描进度流、结果缓存查询契约与 `MediaAnalysisResult`（含 `isLowQuality` 判定）。
   - [media_processing_channel.dart](file:///e:/Android/Relive/lib/core/platform/media_processing_channel.dart)：定义图片/视频压缩与实时压缩进度流契约。

2. **共享媒体仓库与业务服务层（`lib/core/media/` 与 `lib/app/`）**
   - [media_repository.dart](file:///e:/Android/Relive/lib/core/media/media_repository.dart)：`ChangeNotifier` 驱动的全局媒体列表仓库，支持刷新、EXIF 回填与同步移除。
   - [file_operation_service.dart](file:///e:/Android/Relive/lib/core/media/file_operation_service.dart)：封装文件删除（授权确认后自动同步仓库）、移动、分享、缩略图读取与动图视频提取。
   - [media_analysis_service.dart](file:///e:/Android/Relive/lib/core/media/media_analysis_service.dart)：管理端侧分析进度流与内存缓存，并在纯 Dart 层实现与原工程对齐的 `hammingDistance`、`getLowQualityCount()` 与 `countSimilarPhotos()`（含 120 秒时间窗与同秒实况/静态防误判逻辑）。
   - [media_processing_service.dart](file:///e:/Android/Relive/lib/core/media/media_processing_service.dart)：封装图片/视频压缩调用与进度流。
   - [app_dependencies.dart](file:///e:/Android/Relive/lib/app/app_dependencies.dart)：接入全部底层平台接口与媒体服务单例。

3. **Android 15 原生桥接（`android/app/`，零 `Build.VERSION.SDK_INT`）**
   - 更新 [build.gradle.kts](file:///e:/Android/Relive/android/app/build.gradle.kts)：接入 `exifinterface`（`1.4.0`）、`media3-transformer` / `media3-common`（`1.5.1`）、`mlkit:image-labeling`（`17.0.9`）、`mlkit:face-detection`（`16.1.7`）、`gson`（`2.12.1`）及协程库。
   - 更新 [gradle.properties](file:///e:/Android/Relive/android/gradle.properties)：加入 `kotlin.incremental=false`，解决 Windows 跨盘符（Pub 缓存在 C 盘、工程在 E 盘）Kotlin 编译增量缓存异常。
   - 实现 [PermissionsBridge.kt](file:///e:/Android/Relive/android/app/src/main/kotlin/com/jian/relive/bridge/PermissionsBridge.kt)、[MotionPhotoHelper.kt](file:///e:/Android/Relive/android/app/src/main/kotlin/com/jian/relive/bridge/MotionPhotoHelper.kt)、[MediaLibraryBridge.kt](file:///e:/Android/Relive/android/app/src/main/kotlin/com/jian/relive/bridge/MediaLibraryBridge.kt)、[MediaAnalysisBridge.kt](file:///e:/Android/Relive/android/app/src/main/kotlin/com/jian/relive/bridge/MediaAnalysisBridge.kt)、[MediaProcessingBridge.kt](file:///e:/Android/Relive/android/app/src/main/kotlin/com/jian/relive/bridge/MediaProcessingBridge.kt) 并于 [MainActivity.kt](file:///e:/Android/Relive/android/app/src/main/kotlin/com/jian/relive/MainActivity.kt) 完成绑定与系统回调转发。

4. **iOS 16.0+ 原生桥接（`ios/Runner/`，无老旧兼容分支）**
   - 实现 [PermissionsBridge.swift](file:///e:/Android/Relive/ios/Runner/Bridge/PermissionsBridge.swift)、[MediaLibraryBridge.swift](file:///e:/Android/Relive/ios/Runner/Bridge/MediaLibraryBridge.swift)、[MediaAnalysisBridge.swift](file:///e:/Android/Relive/ios/Runner/Bridge/MediaAnalysisBridge.swift)、[MediaProcessingBridge.swift](file:///e:/Android/Relive/ios/Runner/Bridge/MediaProcessingBridge.swift)，覆盖 `Photos`、`PhotosUI`、`Vision`、`AVFoundation`、`ImageIO` 与 `UIActivityViewController`。
   - 于 [AppDelegate.swift](file:///e:/Android/Relive/ios/Runner/AppDelegate.swift) 注册全量通道，并在 [project.pbxproj](file:///e:/Android/Relive/ios/Runner.xcodeproj/project.pbxproj) 注册全部新增 Swift 文件到 `Runner` 编译目标。

---

## 二、验证记录（均在最后一次修改后实测通过）

| 检查项 | 命令 | 结果 | 备注 |
|---|---|---|---|
| 静态分析 | `flutter analyze` | 通过（`No issues found!`） | Dart 代码改动后实测 |
| 全量测试 | `flutter test` | 通过（25/25 用例全绿） | 含新增 [platform_channels_test.dart](file:///e:/Android/Relive/test/core/platform/platform_channels_test.dart) 与 [media_services_test.dart](file:///e:/Android/Relive/test/core/media/media_services_test.dart) |
| Android Release 打包 | `flutter build apk --release` | 通过（输出 `app-release.apk`，119.8 MB） | 验证 Kotlin 原生代码、ML Kit、Media3 与正式签名通过；仅本地编译校验，未装机 |
| 合规与纪律审计 | PowerShell 全量规则扫描 | 零违规 | 无 `SDK_INT` / `#available` / 空 `catch` / 泄漏色值 |

> 注：iOS 端 Swift 桥接代码尚未在 macOS / Xcode 环境实际编译与真机运行（Windows 宿主机限制），已在台账中标明。

---

## 三、技术细节与接手须知

1. **iOS `PHAsset` 标识与 `MediaItem.id` 稳定映射**：
   - iOS `PHAsset.localIdentifier` 为字符串，通道侧统一使用确定性 64 位 FNV-1a 哈希生成正整数作为 `MediaItem.id`，并将 `uri` 编码为 `ph://<localIdentifier>`，保证重启应用后 `PreferencesService` 中的持久化集合依然稳定对齐原资产。
2. **自定义图像标签词典说明**：
   - 原项目代码中引用的 `imagenet_labels_localized.json` 资产在 `原项目/Relive` 中实际未包含；双端原生分析桥接在缺失该词典时均自动安全降级为系统原生标签文本，并已记入台账。
3. **下一步衔接（Phase 3）**：
   - 构建 `lib/core/ui/` 通用纯 Flutter 组件（骨架屏、滚动/滑动文本、撒花粒子动画、通用卡片/开关/滑块、全屏媒体查看与底栏导航壳），并按由简到繁顺序启动 `settings` 与 `stats` 特性迁移。
