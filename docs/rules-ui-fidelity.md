# Relive Flutter 重写铁律 —— UI 保真与资源纪律（Rules）

> **适用对象**：本仓库的一切 AI / 人工开发工作（含代码生成、迁移、修复、评审）  
> **生效范围**：与 `docs/modularization-design.md` 协同生效（遇参数与视觉冲突以本规则为准，明确批准的性能优化除外）  
> **配套文档**：`docs/modularization-design.md` · `docs/rules-code-style.md` · `docs/rules-engineering.md` · `docs/migration-notes.md`

---

## 0. 一句话总纲

**`原项目/Relive` 是唯一的视觉与功能参考基线。在 Relive 的 UI 实现原则是“准确提取与还原”，不是“凭空创作”。**

| 铁律 | 内容 |
|---|---|
| **R1 来源唯一** | 所有视觉参数（颜色、字号、字重、间距、圆角、尺寸、动画时长/弹性/曲线、布局结构）的唯一来源是工作区内的 `原项目/Relive` 源码，**逐个提取、逐个对照** |
| **R2 禁止臆造** | 原工程里没有的值，一律不得凭空出现。**严禁自行编造任何颜色**（包括“看起来差不多”的色值） |
| **R3 禁止顺手优化** | 不任意取整（如将 `13` 改为 `14` ❌）、不主观替换动效曲线、不省略原工程交互细节 |
| **R4 模板即污染** | `flutter create` 默认模板自带的紫色配色（`Colors.deepPurple`）、`ColorScheme.fromSeed` 衍生色、模板计数器文本**一律视为污染源，必须彻底清除** |
| **R5 登记制** | 每次迁移提交说明登记 `source: 原项目/Relive/...`（溯源信息仅存 Git Commit 与台账，严禁污染源码） |
| **R6 有疑必查** | 任何不确定的参数：停下，去 `原项目/Relive` 源码查证。**不许猜。** 查不到或跨平台存在差异 → 记入 `docs/migration-notes.md` 台账 |
| **R7 注释纯净化** | **严禁在源码中写入任何“按照原项目设计”、“保持与旧工程一致”、“移植自原工程 Xxx”等元注释/口水注释**。代码溯源信息唯一合法位置是 Commit Message 与 `docs/migration-notes.md` |

> **唯一既定例外（已获用户确认）**：为优先保障高刷流畅度，**放弃原工程中的液态玻璃折射与 backdrop 渲染效果（`com.kyant.backdrop` / `liquid` 特效）**。原液态玻璃控件（底部导航栏、按钮、开关、滑块）保持相同的布局尺寸、配色、圆角、交互逻辑与物理阻尼手感，渲染材质简化为高性能标准组件与轻量半透明表面。

---

## 1. 颜色纪律（硬性：集中管理 + 严格保真）

### 1.1 唯一合法居所

全部静态色值字面量集中定义在 **`lib/core/theme/app_colors.dart`**：

```text
lib/core/theme/
├── app_colors.dart       # 全项目唯一允许出现 Color(0x...) 字面量的文件
├── app_typography.dart   # TextTheme 与命名 TextStyle（引用 app_colors.dart 常量，零字面量）
└── app_theme.dart        # ThemeData / ColorScheme 组装（引用 app_colors.dart 常量，零字面量）
```

- `app_theme.dart` **只组装、不定义**：内部禁止出现任何 `Color(0x...)` 字面量。
- 色值直接提取自 `原项目/Relive/core/ui/src/main/java/com/jian/relive/core/ui/theme/Color.kt` 与 `Theme.kt`，以及对应特征页中的局部色值常量。

### 1.2 提取与命名

- **命名**：语义化命名（依据用途而非主观改名），直接对应原项目的语义常量（如 `relivePrimary`、`relivePrimaryLight`、`relivePrimaryContainer`、`reliveGray50` 等）。
- **取用规则**（优先级从高到低）：
  1. 已映射进 `Theme.of(context).colorScheme` 语义槽位（`primary`、`surface`、`background`、`error`、`outline` 等）的，组件内优先用 `Theme.of(context).colorScheme.xxx`。
  2. 槽位装不下的热力图、撒花粒子、月份卡片、警告卡片等场景色，直接引用 `AppColors.xxx`。
  3. `Colors.transparent`、`Colors.white`、`Colors.black` 等系统常量，仅在原代码使用对应 `Color.Transparent / White / Black` 时使用。
- **禁止**：任何 `features/`、`ui/` 组件或 `controller` 中出现 `Color(0x` 字面量。

### 1.3 严禁动态取色与色盘推导（硬性禁止）

- **严禁动态取色**：严禁引入 `dynamic_color` 插件或读取 Android 壁纸动态色板。
- **严禁色盘自动推导**：严禁使用 `ColorScheme.fromSeed(...)` 或 `MaterialColor` 自动生成阶梯色阶。`ColorScheme.light(...)` 与 `ColorScheme.dark(...)` 的每个槽位色必须逐一显式绑定 `AppColors` 中从原工程提取的静态色值（严格对齐 `原项目/Relive/core/ui/.../Theme.kt`）。

### 1.4 审计判据

| 检查 | 违规判据 |
|---|---|
| 色值泄漏 | 除 `lib/core/theme/app_colors.dart` 外，任何 `.dart` 文件出现 `Color(0x` |
| 模板残留 | 任何文件出现 `deepPurple`、`MyHomePage`、`Flutter Demo` 等模板标识 |
| 动态取色泄漏 | 任何文件出现 `ColorScheme.fromSeed` 或 `dynamic_color` |

---

## 2. 多语言与文本资源纪律（硬性：收编 ARB，严禁硬编码）

### 2.1 基本规则

- 所有界面展示文本（含 `Text`、无障碍语义 `semanticsLabel`、`SnackBar`、弹窗标题/正文、按钮、标签、占位符）**一律收编进 `lib/l10n/` 下的 ARB 文件**。
- **严禁在业务与 UI Dart 代码中硬编码中文或英文展示字符串字面量**。
- Widget 内通过 `AppLocalizations.of(context)!.xxx`（或封装的 `context.l10n.xxx` 扩展）取用；带参数文案使用 ARB 占位符（如 `{count}`）。

### 2.2 提取源与命名规范

- **唯一文案来源**：`原项目/Relive` 各模块的 `res/values/strings.xml`（默认英文）与 `res/values-zh-rCN/strings.xml`（简体中文）及相关语言代码定义。**逐条照抄原文，严禁私自改写、润色或增删。**
- 若 `原项目/Relive` 中 `AppLanguage` 列出的 15 种语言尚有部分语种在当前原工程 `res/` 中缺失，须如实登记到 `docs/migration-notes.md` 与您确认处理策略（或提供译文），严禁不作声响自行机翻篡改已有文案。
- **键名规范**：沿用原 `strings.xml` 的模块前缀规则转为小驼峰 ARB 键名（如 `organize_delete_photo` → `organizeDeletePhoto`）。

### 2.3 应用内语言切换（官方最佳实践）

- 使用 `flutter_localizations` + `intl` 生成本地化类，通过 `MaterialApp.router` 的 `locale` 与 `supportedLocales` 绑定由 `PreferencesService` 驱动的当前语言状态。
- 语言选择器中的**语言自称名**（如 `English`、`简体中文`、`日本語`、`한국어` 等）沿用 `原项目/Relive` `AppLanguage.kt` 中的 `displayName` 元数据，不随当前界面语言变化。

### 2.4 硬编码例外白名单

1. `test/` 测试代码与调试日志输出
2. 路由路径字符串（如 `'/organize'`）与平台通道名
3. 正则表达式、文件名模板、URI / MIME 等非展示型技术字符串
4. 仅用于内部处理的 EXIF 字段键名

---

## 3. 字号与排版纪律（硬性保真：值照抄）

- 原项目中的 `fontSize`、`fontWeight`、`fontFamily`、`height`（行高换算比例）与 `letterSpacing` **逐个对照原源码提取**。
- 能归入 `TextTheme` 标准槽位的组装进 `lib/core/theme/app_typography.dart`；特殊局部尺寸可直接定义命名 `TextStyle` 常量或在对应控件中显式使用与原工程一致的数值（标注 `TextScaler` 兼容策略避免溢出）。

---

## 4. 间距、尺寸与动效纪律（硬性保真）

- **间距与圆角**：`EdgeInsets`、`SizedBox`、圆角半径 `BorderRadius.circular(...)`、边框宽度与组件高度，逐一对照 `原项目/Relive` 中的 `.dp` 数值转换为等值逻辑像素（`double`）。禁止私自改圆角或取整对齐网格。
- **动效参数对照**：
  - 将原工程 `tween(durationMillis, easing)` 准确映射为 `Duration(milliseconds: ...)` 与对应的 `Curve`（如 `FastOutSlowInEasing` → `Curves.fastOutSlowIn`、`LinearEasing` → `Curves.linear`）。
  - 将原工程 `spring(dampingRatio, stiffness)` 映射为 Flutter `SpringDescription` 物理弹簧动画，避免随手用完全不匹配的线性曲线替换弹簧手感。
  - `CelebrationConfetti` 粒子物理公式（初速度、重力、衰减、粒子数量与粒子色表）按原工程逐参数还原。

---

## 5. 总审计清单（提交前自检 / 可执行校验）

| # | 检查项 | 判据 | 级别 |
|---|---|---|---|
| A1 | 色值泄漏 | `Color(0x` 出现在 `lib/core/theme/app_colors.dart` 之外 | 🔴 阻断 |
| A2 | 模板污染 | `deepPurple`、`Flutter Demo` 等初始化模板代码残留 | 🔴 阻断 |
| A3 | 文本硬编码 | UI 代码中出现 `Text('...')` 直接包含展示文案（非 `l10n`） | 🔴 阻断 |
| A4 | 展示文本未收编 | 代码中出现中文或英文界面句子字面量且不在白名单（2.4） | 🔴 阻断 |
| A5 | 字号与间距无源 | 新增字号或间距数值在 `原项目/Relive` 中找不到出处 | 🟠 审查拦截 |
| A6 | 动画无源 | 动画时长、曲线或弹簧物理参数与原工程明显不符 | 🟠 审查拦截 |
| A7 | 提交无登记 | 迁移提交说明缺少 `source:` 路径 | 🟠 审查拦截 |
| A8 | 动态取色泄漏 | 出现 `ColorScheme.fromSeed` 或 `dynamic_color` | 🔴 阻断 |
| A9 | 元注释污染 | 源码中出现“按照原项目”、“移植自”等溯源元注释（详见 `rules-code-style.md`） | 🔴 阻断 |

---

## 6. 违规处置

发现违规立即修复后才能继续；若某项参数在 `原项目/Relive` 中存在多种定义或需要跨平台权衡，按铁律 **R6** 登记至 `docs/migration-notes.md` 并向用户确认，**严禁私自臆造或“先写个差不多的”**。
