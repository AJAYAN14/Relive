# Phase 0 交接文档（续）：补齐 iOS 平台与多平台规范同步

> **阶段编号**：Phase 0（双端补齐与文档对齐）  
> **前置交接**：[phase-0-init.md](file:///e:/Android/Relive/docs/handovers/phase-0-init.md)  
> **参考基线**：`原项目/Relive`  
> **当前状态**：Phase 0 已全部完成，Android + iOS 双端工程骨架与多平台规范文档已对齐并通过静态检查及单元测试。

---

## 一、本次完成的工作内容

1. **补齐 iOS 宿主工程与现代基线配置**
   - 执行 `flutter create --org com.jian --project-name relive --platforms ios .` 生成完整 `ios/` 目录，未覆盖或破坏已有 `lib/`、`android/` 与工程配置。
   - 更新 [Info.plist](file:///e:/Android/Relive/ios/Runner/Info.plist)：对齐应用名称 `Relive`（`CFBundleName`、`CFBundleDisplayName`），保留 `CADisableMinimumFrameDurationOnPhone` 以支持高刷，并添加相册隐私授权描述（`NSPhotoLibraryUsageDescription` 与 `NSPhotoLibraryAddUsageDescription`）。
   - 更新 [project.pbxproj](file:///e:/Android/Relive/ios/Runner.xcodeproj/project.pbxproj)：将 3 处构建配置中的 `IPHONEOS_DEPLOYMENT_TARGET` 由 `13.0` 提升至现代基线 `16.0`，Bundle ID 为 `com.jian.relive`。

2. **规则与文档全面同步为双平台（Android + iOS）方案**
   - 更新 [nemorules.md](file:///e:/Android/Relive/.agent/rules/nemorules.md)：在保留 Android 宿主 `minSdk = 35` 约束的同时，新增 iOS 16.0+ 现代基线约束（严禁在 Swift 原生通道出现低版本 `#available` 降级分支与废弃 API）。
   - 更新 [modularization-design.md](file:///e:/Android/Relive/docs/modularization-design.md)：明确双端环境（Android 15+ 与 iOS 16.0+），补充 `ios/Runner/Bridge/` 目录与双端原生能力映射表（`permissions`、`media_library`、`media_analysis`、`media_processing`、`video_feed`）。
   - 更新 [rules-code-style.md](file:///e:/Android/Relive/docs/rules-code-style.md)：补充 iOS Swift 原生桥接文件命名规范与跨端平台通道命名（`com.jian.relive/media_library` 等）。
   - 更新 [rules-engineering.md](file:///e:/Android/Relive/docs/rules-engineering.md)：明确 iOS `PHPhotoLibrary` 现代存储与权限规范（含受限照片选择 `limited` 状态处理）、双端安全区适配及 E8 低版本兼容审计判据。
   - 更新 [migration-notes.md](file:///e:/Android/Relive/docs/migration-notes.md)：更新 D5、新增 D6（双端原生能力映射）与 D7（阶段交接制度），并将 Phase 0 标记为“已完成”。

---

## 二、验证记录（均在最后一次文件修改后实测通过）

| 检查项 | 命令 | 结果 | 备注 |
|---|---|---|---|
| 静态分析 | `flutter analyze` | 通过（`No issues found!`） | — |
| 单元测试 / 组件测试 | `flutter test` | 通过（2 个用例全绿） | 覆盖 `en` 与 `zh` 多语言渲染 |

> 注：当前在 Windows 环境下开发，iOS 宿主 `.xcodeproj` 编译与签名须在后续 macOS/Xcode 环境进行最终实机编译验证；当前 iOS 启动图标 `Assets.xcassets` 暂保持默认生成占位，后续视需要从原工程图标资源导出替换。

---

## 三、接手须知与下一步规划

1. **Phase 0 已全部收口**，下一步为 **Phase 1：底座模型、主题细化、多语言词条迁移与偏好持久化**。
2. 需重点关注：原工程 `res/` 目录目前实际仅见英文与简体中文 `strings.xml`，进入 Phase 1 迁移文本前需进一步核查是否存在其余 13 种语言翻译表并确认缺失语种处理方式。
3. `原项目/` 全目录依旧严格保持只读，未作任何改动。
