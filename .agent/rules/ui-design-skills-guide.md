# UI 设计 Skill 查阅与独立思考指引

> 本规则用于约束 AI 在本项目中开展 UI 设计、视觉构思、交互打磨与界面审查工作。  
> 已安装的 Skill 位于项目根目录 `.agents/skills/`，供按需查阅。

---

## 1. 适用边界与规则优先级

1. **还原既有界面（最高约束优先）**：当任务属于从 `原项目/Relive` 迁移、复刻或修复已有页面与控件时，仍以 `.agent/rules/nemorules.md` 与 `docs/rules-ui-fidelity.md` 为最高准则，严禁擅自更改原工程的配色、字号、间距、圆角、动效曲线或交互逻辑；此时 `.agents/skills/` 仅可用于代码层面的无障碍核查、极端状态检查与动效/布局边界验证。
2. **全新界面与主动设计任务**：当用户明确要求设计新页面、进行视觉方案探索、优化交互体验或审查界面质量时，必须遵循本指引执行。

---

## 2. 核心工作原则（先看 Skill，再结合自身思考）

在动手设计方案或编写 UI 代码前，AI 必须依次完成以下三步：

1. **按场景先读 Skill，禁止凭印象盲写**：根据当前设计任务，先定位并阅读 `.agents/skills/<skill-name>/SKILL.md` 的完整规范，避免直接套用通用默认模板。
2. **结合独立判断，禁止机械照搬**：`.agents/skills/` 中多数技能面向 Web、React 或静态网页场景。AI 必须结合产品定位（本地隐私相册整理应用）、移动端操作习惯以及 Flutter / Dart 技术栈特点进行筛选与转译：
   - **吸收方法论**：提取信息层级、留白韵律、视觉聚焦、克制动效、微交互反馈、无障碍与全状态覆盖原则。
   - **剔除不适配项**：不盲从 Web 专属标签、CSS 框架语法或仅适合桌面端营销落地页的炫技元素。
3. **对齐项目技术与视觉底线**：
   - **色彩体系**：静态配色集中管理在主题层（如 `lib/core/theme/app_colors.dart`），禁止启用动态取色（`ColorScheme.fromSeed` / `dynamic_color`）。
   - **平板与大屏响应式适配**：UI 设计与实现必须同时适配手机与平板（iPad 与 Android 平板）。应基于窗口实际可用宽度（如 `LayoutBuilder`、`MediaQuery.sizeOf(context)`）做响应式断点布局，兼顾横竖屏切换及 iPad 分屏/多窗口尺寸变化；大屏下需合理收敛表单/弹窗/内容区最大宽度、支持多列网格或双栏结构、兼容外接键盘与触控板指针操作，严禁将手机界面简单等比拉伸。
   - **性能与多语言**：动效须克制且优先保障高刷流畅度；布局须为多语言（`l10n`）文本长度变化与小屏溢出预留空间。
   - **先确认后改动**：涉及项目结构或源码新增/修改时，仍需遵守 `.agent/rules/nemorules.md` 的执行前确认流程。

---

## 3. 按场景查阅 Skill 索引

### 3.1 界面审查与细节打磨（优先适用）

| 任务场景 | 应先查阅的 Skill（`.agents/skills/`） | 重点吸收内容 |
|---|---|---|
| 全面 UI 质量审查 | `better-interface`、`interface-review` | 跨维度排查优先级排序与变更回归检查 |
| 布局、平板适配与多语言 | `better-layout` | 视觉分组、对齐基线、平板大屏/横竖屏/分屏响应式结构及翻译扩展容错 |
| 字体与文本排版 | `better-typography` | 字号阶梯、行高、截断策略与数字/标点排版 |
| 颜色与对比度校验 | `better-colors` | 语义角色映射、明度层级与对比度测量 |
| 表面质感与图标细节 | `better-ui` | 圆角嵌套关系、光学对齐、边框层次与图标状态 |
| 动效设计与克制评估 | `better-motion` | 先判断“是否需要动效”，再定物理缓动、时长与过渡逻辑 |
| 无障碍与焦点可达性 | `better-accessibility` | 语义标签、焦点顺序、触控区域与可读性规范 |
| 界面文案与反馈提示 | `better-writing` | 按钮标签、空状态、错误提示与确认文案的清晰度 |
| 状态穷举与极端压测 | `state-machine`、`break`、`variant` | 空态/加载/错误/极限数据覆盖与多备选方案对比 |

### 3.2 新页面构思与设计系统搭建

| 任务场景 | 应先查阅的 Skill（`.agents/skills/`） | 重点吸收内容 |
|---|---|---|
| 整体 UI/UX 规范检索 | `ui-ux-pro-max` | 行业配色思路、字体搭配、组件规范与 UX 准则 |
| 设计 Token 与规范整理 | `design-system`、`design` | 原子-语义-组件三层 Token 结构与一致性约束 |
| 去除“AI 模板味” | `hallmark`、`design-taste-frontend`、`taste-design` | 避免同质化卡片堆砌、强化单一视觉主轴与克制留白 |
| 品牌视觉与宣传图 | `brand`、`banner-design` | 品牌调性统一与视觉资产规范 |

### 3.3 架构可视化、图表与演示文稿

| 任务场景 | 应先查阅的 Skill（`.agents/skills/`） | 核心用途 |
|---|---|---|
| 系统架构与流程梳理 | `archify`、`archify-pr` | 生成可交互架构图、时序图、数据流与 PR 变更说明 |
| 专业数据与工程图表 | `diagram-design` | 输出高可读性的 HTML / SVG 架构与关系图表 |
| 演示文稿生成 | `frontend-slides`、`slides` | 生成高排版质感 HTML 演示稿 |

### 3.4 特定工作流与 Web 生态（按需启用）

- **Stitch 原型协同**：`enhance-prompt`、`site-md`、`design-md`、`stitch-generate-design`、`stitch-manage-design-system`、`stitch-loop`、`stitch-code-to-design`、`stitch-extract-design-md`、`stitch-extract-static-html`、`stitch-upload-to-stitch`、`stitch-react-components`、`stitch-react-native`、`react-vite-dashboard`、`remotion`、`shadcn-ui`。
- **Web 专项参考**：`ui-styling`、`scroll-world`、`clone-website`、`build-design`、`explain-interface`（仅在用户明确要求 Web 页面、站点复刻或原理拆解时使用，勿直接套用到 Flutter 业务页面）。

---

## 4. 设计输出前自检清单

1. **是否查过 Skill**：当前设计决策是否已对照对应 `SKILL.md` 中的规则与避坑点？
2. **是否独立思考**：是否针对 `Relive` 的真实使用场景做了取舍，而不是盲目堆砌装饰性元素？
3. **是否覆盖边界**：是否已考虑空状态、加载中、长文本、高对比度、单手触控可达性，以及平板大屏（iPad / Android 平板）在横竖屏与分屏下的响应式布局？
4. **是否合规落地**：是否符合 Flutter/Dart 架构分层、静态配色纪律与项目执行前确认要求？
