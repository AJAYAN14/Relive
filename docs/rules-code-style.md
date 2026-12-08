# Relive Dart 与 Flutter 代码风格、注释与命名纪律（Rules）

> **适用对象**：本仓库的所有 AI 与人工开发工作（代码生成、平移、重构、修复、代码审查）  
> **配套文档**：`.agent/rules/nemorules.md`（行为硬约束）· `docs/rules-ui-fidelity.md`（UI 保真铁律）· `docs/rules-engineering.md`（工程性能底线）· `docs/migration-notes.md`（发现与待办台账）

---

## 0. 核心总纲

> **代码释“怎么做”（How），类型释“是什么”（What），注释仅释“为什么”（Why）。**  
> **命名即架构：清晰精准的命名能消除 80% 的多余注释。**  
> **代码库是可长期演进的生产资产，不是迁移备忘录。严禁把迁移过程中的元说明倾倒进源代码。**

---

## 1. 绝对禁止的注释红线（违规即阻断）

在生成的源代码（`.dart` / `.kt` / `.xml` / `.arb` 等）中，**严禁**出现以下任何类型的注释：

| 违规类型 | 典型特征与错误示例 | 正确处置方式 |
|---|---|---|
| **溯源型元注释** | `// 按照原项目设计设置 16.0`<br>`// 搬运自 PhotoCard.kt 第 42 行`<br>`// 与旧工程保持一致`<br>`// 原版这里用了 tween(200)` | **严禁留在源码中**。<br>溯源信息一律记录在 Git Commit Message 的 `source:` 标签，或登记在 `docs/migration-notes.md` |
| **代码复述型废话** | `// 设置内边距为 12`<br>`// 声明一个计数变量`<br>`// 判断列表是否为空`<br>`// 返回处理后的数据` | **直接删除**。良好的命名与清晰的代码结构自明其意，禁止无意义的文字翻译 |
| **大段废弃代码残留** | `// const double oldPadding = 8.0;`<br>`// void deprecatedMethod() { ... }`（整段注释掉的代码） | **直接删除**。旧逻辑由 Git 历史和 `原项目/` 负责记录，新工程严禁留存僵尸注释代码 |
| **防御性/对话型口水** | `// AI 生成：根据用户指令处理`<br>`// 这里可能需要优化，暂且这样写`<br>`// 修复了一个可能的 bug` | **严禁输出**。仅生成干净的生产级代码，不得在代码中自言自语或推卸责任 |
| **无意义模板头** | `// Created by ... on 2026/...` | **彻底禁止**，创建新文件时清理所有 IDE 默认注释模板 |

---

## 2. 合规与倡导的注释规范

代码中的注释必须**少而精**，仅在具备实际技术价值时出现：

### 2.1 公共 API 与共享组件（使用标准 Dartdoc `///`）

仅对**跨目录共享的公共类、核心数据模型、供多处复用的公共 Widget** 编写简洁的 Dartdoc：

```dart
/// 沉浸式媒体卡片组件。
class MediaCard extends StatelessWidget {
  /// 创建一个媒体卡片实例。
  const MediaCard({
    required this.mediaItem,
    super.key,
    this.isSelected = false,
    this.onToggleSelect,
  });

  /// 要展示的媒体实体，包含资源标识符与基础元数据。
  final MediaItem mediaItem;

  /// 当前卡片是否处于批量选中态。
  final bool isSelected;

  /// 点击选择时触发的回调。
  final VoidCallback? onToggleSelect;
```

- **说明**：特性内部私有的辅助函数、局部私有组件（以下划线 `_` 开头），若命名清晰，**无须强行添加 Dartdoc**。

### 2.2 复杂算法与非常规业务逻辑（解释 Why）

当且仅当出现非常规算法、密集状态转换、特殊物理阻尼或数学计算时，简短说明原理：

```dart
// 计算阻尼衰减系数，防止高帧率拖拽释放时动量过度累积导致越界
final double decayFactor = _calculateDecay(velocity, currentOffset);
```

### 2.3 平台通道与系统限制规避（Workaround 说明）

当代码为了规避 Flutter 引擎特性、Android 15 系统行为或媒体编解码限制而采用特殊写法时，必须清晰说明原因：

```dart
// 延迟触发下一帧播放以等待页面转场动画结束，避免纹理初始化阶段掉帧
WidgetsBinding.instance.addPostFrameCallback((_) => _startPlayback());
```

### 2.4 待办与缺陷标记（规范化 TODO）

若因下游模块未就绪或需暂缓处理（必须已在 `docs/migration-notes.md` 登记）：

```dart
// TODO(P2-Task-104): 待压缩原生通道进度流接通后绑定真实百分比
```

---

## 3. 原项目溯源信息的合法落脚点

为了在代码审查和后续对拍时能够追根溯源，同时保证源码绝对纯净，溯源信息**必须且只能**存在于以下两个位置：

### 3.1 Git Commit Message（强约束）

所有迁移相关提交，在提交说明末尾标注来源：

```text
feat(organize): 迁移滑卡整理页面与卡片栈组件

- 实现卡片左右滑动交互、撤销栈与基础过滤器界面
- 文本收编至 app_en.arb / app_zh.arb，静态色值收编至 app_colors.dart

source: 原项目/Relive/feature/organize/src/main/java/com/jian/relive/feature/organize/OrganizeRoute.kt
```

### 3.2 发现台账 `docs/migration-notes.md`

遇到原工程中的特殊实现、疑惑、存疑色值、多语言缺口或待确认逻辑，统一记入台账，禁止在代码中写口水注释。

---

## 4. 全局统一命名规约（Naming Conventions）

### 4.1 文件与目录命名

- **Dart 文件与目录**：强制全小写下划线 `snake_case`（如 `media_repository.dart`、`organize_screen.dart`）。
- **页面级 Screen 文件**：以 `_screen.dart` 结尾（如 `organize_screen.dart`、`settings_screen.dart`）。
- **状态控制器文件**：以 `_controller.dart` 结尾（如 `organize_controller.dart`）。
- **独立组件文件**：名词下划线（如 `media_card.dart`、`celebration_confetti.dart`）。
- **扩展方法文件**：必须以 `{被扩展类型}_extensions.dart` 命名（如 `context_extensions.dart`、`date_time_extensions.dart`），**严禁出现 `utils.dart`、`common.dart`、`helpers.dart` 这类垃圾桶文件**。
- **测试文件**：位于 `test/` 镜像目录下，命名为 `{被测文件名}_test.dart`（如 `organize_controller_test.dart`）。
- **原生桥接文件**：
  - Android 侧位于 `android/app/src/main/kotlin/com/jian/relive/bridge/`，按能力域以大驼峰命名（如 `MediaLibraryBridge.kt`、`MediaAnalysisBridge.kt`）。
  - iOS 侧位于 `ios/Runner/Bridge/`，按相同能力域以大驼峰命名（如 `MediaLibraryBridge.swift`、`MediaAnalysisBridge.swift`）。

### 4.2 Widget 类与构造参数签名纪律

- **Widget 类名**：必须为**名词/名词短语大驼峰**（如 `MediaGrid`、`FilterSheet`，严禁 `RenderGrid`、`ShowFilter`）。
- **内部子组件**：仅在当前文件使用的组件优先拆分为私有 `StatelessWidget`（如 `_CardActionBar`），禁止在单个 `build()` 中嵌套百行以上的无命名 `Widget _buildXxx()` 方法。
- **事件回调参数**：
  - 一律使用 **`on + 动作/过去分词`**（如 `onTap`、`onItemSelected`、`onDismissed`）。
  - 严禁 `handleClick`、`clickCallback`、`deleteAction`。
- **Widget 构造参数标准顺序**（从上至下严格排布）：
  1. **必选数据参数**（`required this.item`）
  2. **`super.key`**
  3. **可选样式与状态配置**（`this.isSelected = false`）
  4. **事件回调参数**（`this.onTap`）
  5. **尾随插槽参数**（`this.child` / `this.builder`，排在末尾）

### 4.3 业务方法与异步函数命名

- **动作与业务执行**：动词或动宾短语，小驼峰（如 `fetchMediaItems()`、`deleteSelectedPhotos()`）。
- **布尔判断函数**：必须以 **`is / has / should / can / contains`** 开头（如 `hasMediaPermission()`、`canCompress()`，严禁 `checkPermission()` 返回布尔值）。
- **类型转换函数**：
  - 轻量无开销转换：`to{Target}()`（如 `toUiModel()`、`toMap()`）。
  - 重度计算/转换：`convertTo{Target}()`（如 `convertToWebP()`）。
- **异步函数 (`Future`)**：使用常规动词（如 `fetchPhotos()`、`loadInitialBatch()`），**严禁在方法名尾部加 `Async`**。

### 4.4 变量、状态控制器与常量命名

- **普通变量与字段**：小驼峰，描述性名词（如 `selectedIds`、`mediaContentUri`）。
- **布尔变量与字段**：必须带状态前缀（如 `isLoading`、`hasSelection`、`isVisible`，严禁 `loading`、`select`）。
- **状态控制器字段配对**（`ChangeNotifier`）：
  - 私有可变状态字段：`OrganizeState _state = const OrganizeState();`
  - 公开只读访问器：`OrganizeState get state => _state;`
- **常量命名**：遵循 Dart 官方风格，使用小驼峰 `lowerCamelCase`（如 `const double maxImageDimension = 4096;`、`AppThemeMode.dark`），**禁止使用全大写下划线 `MAX_COUNT`**（仅平台侧 Kotlin 常量按 Kotlin 习惯保留）。

### 4.5 数据模型、结果包装与服务分层

- **类名与抽象类**：名词或形容词，大驼峰。抽象接口**严禁加 `I` 前缀**（使用 `MediaRepository`，严禁 `IMediaRepository`）。
- **领域模型**：`{Name}`（如 `MediaItem`、`AppStats`），优先使用不可变字段（`final`）、`const` 构造函数，并显式实现值相等（`==`、`hashCode`）或 `copyWith`。
- **状态容器**：`{Feature}State`（不可变类，所有字段 `final` 且带合理默认值）。
- **结果包装模型**：使用 Dart 3 `sealed class` 定义统一结果 `ReliveResult<T>`，子类为 `ReliveSuccess<T>` 与 `ReliveFailure<T>`。
- **平台数据源**：`{能力域}Channel` 或 `{能力域}PlatformService`（如 `MediaStoreChannel`），**禁止**出现语义模糊的 `DataManager`、`DataHelper`。

### 4.6 路由命名与平台通道规约

- **路由常量类**：`AppRoutes`，路径使用小写短横线（如 `'/organize'`、`'/feed'`、`'/settings/language'`），路由名称使用小驼峰（如 `'organize'`、`'photoDetail'`）。
- **原生通道名称**：统一使用反向域名加能力域格式：
  - `com.jian.relive/permissions`
  - `com.jian.relive/media_library`
  - `com.jian.relive/media_analysis`
  - `com.jian.relive/media_processing`

### 4.7 测试与 ARB 多语言命名规约

- **单元测试命名**：使用清晰的行为描述语句：
  ```dart
  test('deletePhotos removes items from current batch when platform succeeds', () async { ... });
  ```
- **测试替身**：内存假实现命名为 `Fake{Interface}`（如 `FakeMediaRepository`）。
- **ARB 键名**：全小写特征前缀加小驼峰语义，如 `organizeDeletePhoto`、`settingsLanguageTitle`、`commonConfirm`。

---

## 5. 正反对比速查表

| 场景 | ❌ 违规写法（元注释 / 混乱命名） | ✅ 合规写法（干净纯粹 / 严谨命名） |
|---|---|---|
| **组件声明** | `// 按照原项目定义卡片`<br>`Widget renderCard({required Photo data, VoidCallback? clickCallback})` | `class MediaCard extends StatelessWidget { const MediaCard({required this.mediaItem, super.key, this.onTap}); ... }` |
| **事件命名** | `onTap: () => handleClick()` | `onTap: () => onMediaTap()` |
| **状态持有** | `bool loading = false;`<br>`List<MediaItem> dataList = [];` | `bool get isLoading => _state.isLoading;`<br>`List<MediaItem> get items => List.unmodifiable(_state.items);` |
| **异步函数** | `Future<List<MediaItem>> getPhotosAsync()` | `Future<List<MediaItem>> fetchPhotos()` |
| **工具类文件** | 新建 `utils.dart`、`common_helper.dart`，塞满各类扩展 | 拆分为 `context_extensions.dart`、`media_format_extensions.dart` |
| **常量命名** | `const int MAX_BATCH_SIZE = 50;` | `const int maxBatchSize = 50;` |

---

> **给 AI 的最终纪律**：写代码之前对照本规范自检——“文件放对地方了吗？类和函数命名自明其意了吗？参数顺序合规了吗？源码里是否留下了任何元注释或口水注释？”凡不符合规范的代码，一律拒绝保留。
