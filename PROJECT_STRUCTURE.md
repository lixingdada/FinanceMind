# FinanceMind 项目结构说明

> FinanceMind 是一个基于 HarmonyOS（鸿蒙）的个人财务助手应用，支持手动记账、AI 自然语言记账、预算管理、可视化图表和 AI 对话分析。AI 对话使用智谱 GLM-4-Flash（免费），分类推荐使用 DeepSeek API。

---

## 一、根目录文件

| 文件 | 说明 |
|------|------|
| `build-profile.json5` | 项目构建配置，定义模块、SDK 版本、签名等 |
| `hvigorfile.ts` | hvigor 构建入口脚本（HarmonyOS 原生构建工具） |
| `oh-package.json5` | ohpm 包管理器依赖声明 |
| `oh-package-lock.json5` | ohpm 依赖锁定文件 |
| `code-linter.json5` | 代码检查（lint）规则配置 |
| `local.properties` | 本地开发环境配置（SDK 路径等），不提交到仓库 |
| `.gitignore` | Git 忽略规则 |
| `CLAUDE.md` | Claude Code 项目指南，包含架构说明和开发命令 |
| `AI财务助手_鸿蒙版_PRD_v1.0.docx` | 产品需求文档 |
| `claude给的项目需求分析大纲.txt` | 需求分析大纲 |

---

## 二、页面文件 (`entry/src/main/ets/pages/`)

所有页面文件，每个文件对应一个独立页面。

| 文件 | 说明 |
|------|------|
| `MainTabPage.ets` | **应用根页面**。包含 4 个底部 Tab：首页、统计、记账、我的 |
| `Index.ets` | **首页**。展示账户余额汇总、预算进度条、最近账单列表、AI 每日提示卡片 |
| `ChartPage.ets` | **统计图表页**。包含：环形图（分类支出占比）、折线图（月度收支趋势，支持水平滚动）、柱状图（收支对比）。使用 Canvas 2D 绘制 |
| `BillPage.ets` | **账单明细页**。按月份筛选，展示账单列表，支持删除 |
| `AIPage.ets` | **AI 对话助手页**。通过智谱 GLM-4-Flash 获取 AI 财务分析建议，支持快捷提问，聊天记录自动保存 |
| `MinePage.ets` | **我的页面**。预算设置、API Key 配置、导航入口汇总 |
| `ExportPage.ets` | **数据导出页**。将账单导出为 CSV 文件（可选本月/近3月/全部） |
| `NotificationPage.ets` | **通知设置页**。开启/关闭预算进度提醒和超支提醒，设置提醒阈值 |
| `AboutPage.ets` | **关于页面**。展示应用信息、功能介绍、技术栈 |

---

## 三、组件文件 (`entry/src/main/ets/components/`)

可复用的 UI 组件。

| 文件 | 说明 |
|------|------|
| `AddBillSheet.ets` | **记账弹窗**。自定义底部弹窗，支持：AI 自然语言输入（如"午饭花了35元"）、两级支出分类选择器（水平滚动父类 + 网格子类）、收入分类网格、数字键盘输入金额、AI 智能分类建议（输入备注时自动推荐） |
| `BudgetProgress.ets` | **预算进度条组件**。显示已用金额/总额，按比例显示绿/黄/红三色进度条，支持 `@Prop` 数据绑定 |

---

## 四、通用常量 (`entry/src/main/ets/common/`)

所有页面和组件统一引用的设计 Token，确保视觉一致。

| 文件 | 说明 |
|------|------|
| `Theme.ets` | **全局主题常量**。包含：颜色（主色、背景、文字、收入/支出色等）、间距常量、圆角半径、字号（标题/正文/副标题/标签）、阴影样式（卡片/渐变/大按钮）、列表项和图标尺寸 |

---

## 五、数据管理 (`entry/src/main/ets/manager/`)

Manager 层，封装数据库操作，每个 Manager 构造函数接受 `common.Context`。

| 文件 | 说明 |
|------|------|
| `BillManager.ets` | **账单管理器**。账单 CRUD、按月查询、月度汇总（收入/支出/结余）、分类支出统计、近 N 月趋势数据 |
| `BudgetManager.ets` | **预算管理器**。分类预算和总预算的增删改查，`category='total'` 表示总预算 |
| `SecurityManager.ets` | **安全管理器**。AES-256-GCM 加密/解密敏感数据、生物识别认证（指纹/面部） |

---

## 六、数据库 (`entry/src/main/ets/database/`)

| 文件 | 说明 |
|------|------|
| `DatabaseHelper.ets` | **数据库帮助类**。创建/获取 `relationalStore.RdbStore` 单例，建表（bill、budget、categories、ai_corrections 四张表），插入 36 个支出分类 + 6 个收入分类预设数据；bill 表为空时自动插入 4 个月演示数据（含预算） |

---

## 七、数据模型 (`entry/src/main/ets/model/`)

TypeScript 接口定义和常量。

| 文件 | 说明 |
|------|------|
| `Bill.ets` | 账单相关类型：`Bill`、`BillType`（收入/支出）、`MonthSummary`（月度摘要）、`MonthTrend`（月度趋势）、`CategoryData`（分类数据）接口 |
| `Budget.ets` | 预算类型：`Budget` 接口 |
| `Category.ets` | 分类相关类型和常量：`CategoryItem`、`DBCategory`、`ExpenseCategoryNode`、`SubCategory` 接口，以及 `EXPENSE_CATEGORIES_TREE`（36个支出的两级树）、`INCOME_CATEGORIES`（6个收入分类）、辅助函数（`getCategoryIcon`、`getCategoryColor`、`getParentCategoryName`） |

---

## 八、服务层 (`entry/src/main/ets/service/`)

| 文件 | 说明 |
|------|------|
| `AIService.ets` | **AI 服务**。双 API 架构：智谱 GLM-4-Flash 负责通用聊天（`chatWithAI`→`chatWithGlm`），DeepSeek 负责 AI 分类推荐（`suggestCategory`，输入备注时自动推荐分类）；API Key 存取（`saveApiKey`/`getStoredApiKey`，基于 Preferences，key: `glm_api_key`） |
| `NotificationService.ets` | **通知服务**。应用进入前台或添加账单后检查预算状态：超支通知（月支出 > 总预算）、阈值通知（支出达预算百分比时提醒），同类型通知每天最多发一次防止骚扰 |

---

## 九、应用入口与系统文件 (`entry/src/main/ets/`)

| 文件 | 说明 |
|------|------|
| `entryability/EntryAbility.ets` | **应用入口 Ability**。应用启动时加载 `MainTabPage`，处理前后台切换时调用通知服务检查预算 |
| `entrybackupability/EntryBackupAbility.ets` | 应用数据备份恢复的 Ability |
| `entryformability/EntryFormAbility.ets` | 桌面卡片（服务卡片）的 Ability |
| `widget/pages/WidgetCard.ets` | **桌面小组件**。展示当月收支简报的桌面卡片 |

---

## 十、资源配置 (`entry/src/main/resources/`)

| 目录 | 说明 |
|------|------|
| `base/element/` | 基础资源元素（颜色、字符串等） |
| `base/media/` | 图片、图标等媒体资源 |
| `base/profile/` | 页面路由配置（`main_pages.json`） |
| `dark/element/` | 深色模式资源 |
| `rawfile/` | 原始文件 |

---

## 十一、跨组件通信

通过 `AppStorage` 实现页面间数据刷新：

- `@StorageLink('billRefreshKey')`：子组件监听 `billRefreshKey` 的时间戳变化
- `AppStorage.set<number>('billRefreshKey', Date.now())`：新增/删除账单或修改预算后发布，触发首页和图表页自动刷新

---

## 十二、数据流总结

```
用户操作 → Page (UI) → Manager (业务逻辑) → DatabaseHelper (数据库单例) → SQLite
                ↕
         AIService (智谱 GLM / DeepSeek)
                ↕
    NotificationService (系统通知)
```

- 账单数据：`AddBillSheet` → `BillManager` → `DatabaseHelper` → SQLite
- AI 辅助：`AIPage` / `AddBillSheet` → `AIService` → 智谱 GLM / DeepSeek API
- 图表展示：`ChartPage` → `BillManager.getMonthTrends()` → Canvas 2D 绘制
- 通知提醒：`NotificationService` → `BillManager` / `BudgetManager` → 系统通知
