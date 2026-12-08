# Relive（Flutter 双端版本）

> 隐私至上的本地相册整理应用，基于 Flutter `3.44+` 与 Dart `3.12+` 构建，原生宿主基线锁定为 **Android 15+（`minSdk = 35`）** 与 **iOS 16.0+**，统一应用标识为 `com.jian.relive`。

---

## 一、工程目录结构

```text
E:\Android\Relive\
├── lib\                  ← Flutter 业务与核心分层源码（app / core / features / l10n）
├── test\                 ← 单元与组件测试套件
├── android\              ← Android 原生宿主与通道桥接（Kotlin）
├── ios\                  ← iOS 原生宿主与通道桥接（Swift）
├── docs\                 ← 工程纪律、UI 规范、迁移台账与阶段交接文档
├── 原项目\Relive\        ← 原 Kotlin / Jetpack Compose 只读基线（严禁修改）
└── build_ios.ps1         ← Windows 宿主机一键调用 macOS 虚拟机编译 IPA 脚本
```

---

## 二、日常校验与 Android 构建

- **静态检查**：`flutter analyze`
- **单元测试**：`flutter test`
- **Android Release 正式签名构建**（输出至 `build/app/outputs/flutter-apk/app-release.apk`）：
  ```powershell
  flutter build apk --release
  ```
  > 注意：严禁向用户设备安装 Debug APK 或擅自卸载设备上已安装的应用。

---

## 三、Windows 下编译 iOS `Relive.ipa` 指南（给后续 AI 与开发者）

在 Windows 开发机上，本项目已打通 **通过 VMware `vmrun.exe` 调用本地 macOS 虚拟机无签名编译并导出 `Relive.ipa`** 的自动化流水线，**无需配置 SSH 或 VNC 图形操作**。

### 1. 前置条件与虚拟机环境（已预先配置完成）

- **虚拟机路径**：`D:\macOS_VM\macOS_26\macOS_26.vmx`（需先在 VMware 中保持开机并进入桌面）
- **虚拟机系统与架构**：`macOS 26.7.3`（`x86_64`），已启用 `VMware Tools`
- **虚拟机已装工具链**：
  - `Xcode 26.6`（`/Users/ajian/Desktop/Xcode.app/Contents/Developer`，含 `iOS 26.5` SDK）
  - `Flutter 3.44.3`（`/Users/ajian/flutter/bin/flutter`，配置国内镜像 `PUB_HOSTED_URL` 与 `FLUTTER_STORAGE_BASE_URL`）
  - `CocoaPods 1.15.2`（用户目录 `/Users/ajian/.gem/ruby/2.6.0/bin/pod`）
- **虚拟机工作目录**：`/Users/ajian/Desktop/ReliveWorkspace`

### 2. 一键编译并导出 `Relive.ipa`

确保上述 macOS 虚拟机处于运行状态后，在 Windows 根目录直接执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "E:\Android\Relive\build_ios.ps1"
```

脚本会自动完成以下 4 个步骤：
1. 用 Python `tarfile` 打包当前宿主机工程（自动跳过 `.git`、`.dart_tool`、`build`、`原项目`、`android`、`docs` 等无关与大体积目录），并统一转换为 POSIX `/` 路径；
2. 通过 `vmrun.exe CopyFileFromHostToGuest` 将源码包推送至虚拟机 `/tmp/Relive_iOS.tar.gz`；
3. 通过 `vmrun.exe runProgramInGuest` 在虚拟机 `/Users/ajian/Desktop/ReliveWorkspace` 中执行：
   - `flutter --no-version-check --suppress-analytics pub get`
   - `flutter --no-version-check --suppress-analytics build ios --release --no-codesign`
   - 将 `build/ios/iphoneos/Runner.app` 打包为 `/tmp/Relive.ipa`（内置 `Payload/Runner.app`）；
4. 通过 `vmrun.exe CopyFileFromGuestToHost` 将产物拉回 Windows 根目录 `E:\Android\Relive\Relive.ipa` 并校验文件体积；若失败会自动拉取虚拟机日志末尾 80 行输出。

### 3. 虚拟机编译与脚本维护注意事项（避坑清单）

- **命令行参数顺序**：在虚拟机执行 `flutter` 命令时，`--no-version-check --suppress-analytics` 必须放在子命令之前（例如 `flutter --no-version-check pub get`），切勿放到 `pub get` 之后。避免省略 `--no-version-check` 导致 `git` 访问 `github.com` 拉取标签卡死。
- **非交互式 Shell 环境变量**：`vmrun.exe runProgramInGuest` 启动的 `/bin/bash` 不会自动加载 `~/.zshrc`，因此在虚拟机脚本内必须显式导出 `LANG=en_US.UTF-8`、`GEM_HOME`、`GEM_PATH` 以及包含 `/Users/ajian/.gem/ruby/2.6.0/bin` 与 `/Users/ajian/flutter/bin` 的 `PATH`。
- **新增 Swift 文件必须注册工程**：在 Windows 下向 `ios/Runner/` 新增 Swift 文件时，务必同步在 `ios/Runner.xcodeproj/project.pbxproj` 中注册 `PBXFileReference`、`PBXBuildFile`、`PBXGroup` 与 `Sources` 编译阶段，否则 `xcodebuild` 会报找不到符号。
- **iOS 相册 URI 大小写约定**：iOS 桥接层必须使用 `ph:<localIdentifier>`（不能用 `ph://`），否则 Dart `Uri.parse` 会把 UUID 段当作 `host` 强行转成小写，导致 `PHAsset.fetchAssets(withLocalIdentifiers:)` 无法匹配资源。
- **真机安装**：导出 `Relive.ipa` 为无签名 Release 包，在 Windows 侧使用【爱思助手 -> 工具箱 -> IPA 签名】重签名后即可直装到 iPhone 真机验收。
- **磁盘空间留意**：虚拟机数据盘可用容量相对紧凑，避免向虚拟机推送 `原项目/`、`android/` 或 `build/` 等冗余大目录；如空间告警，可清理虚拟机 `/Users/ajian/Library/Developer/Xcode/DerivedData` 或工作目录旧构建缓存。
