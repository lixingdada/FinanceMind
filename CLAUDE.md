# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

FinanceMind is a HarmonyOS personal finance assistant app (bundleName: `com.example.financemind`). It supports manual/voice/AI-powered natural-language bill entry, OCR receipt parsing, budget tracking with notifications, category-based charts, and an AI chat assistant — all backed by the DeepSeek API. The app targets HarmonyOS API 6.1.1 (Stage model, ArkUI).

## Build & development

This is a DevEco Studio project. The build system is hvigor (HarmonyOS's native build tool).

- **Build from CLI**: `hvigorw assembleHap` (from the project root)
- **Run tests**: Tests use `@ohos/hypium` (HarmonyOS test framework). Test files live under `entry/src/test/` (unit tests) and `entry/src/ohosTest/` (integration/UI tests).
- **Lint**: Lint config is in `code-linter.json5` at the project root.
- **Package manager**: ohpm (HarmonyOS package manager). Dependencies defined in `oh-package.json5` files.

## High-level architecture

### Entry point & navigation

- `EntryAbility` (`entry/src/main/ets/entryability/EntryAbility.ets`) is the app entry, loading `pages/MainTabPage` via `windowStage.loadContent()`.
- `MainTabPage` (`pages/MainTabPage.ets`) is the `@Entry` root component. It uses a 4-tab `Tabs` layout:
  1. **首页 (Home)** — `IndexPage` component: balance summary, budget progress, recent bills, AI tip card
  2. **统计 (Charts)** — `ChartContent` component: donut chart (category breakdown), line chart (monthly trend), bar chart (income vs expense) — all Canvas 2D drawn
  3. **记账 (Add Bill)** — Opens `AddBillSheet` custom dialog on tap; also shows quick-category grid
  4. **我的 (Mine)** — `MineContent` component: budget settings, API key config, navigation to sub-pages
- Sub-pages navigate via `router.pushUrl()`: `BillPage`, `AIPage`, `ExportPage`, `NotificationPage`, `AboutPage`.

### Cross-component communication

Pages that need to refresh data use a shared signal via `AppStorage`:
- `@StorageLink('billRefreshKey')` in child components reacts to a timestamp published with `AppStorage.set<number>('billRefreshKey', Date.now())` after a bill is added/deleted.

### Data layer (Manager pattern)

Each domain has a manager class that wraps relational database operations. Every manager constructor takes a `common.Context` argument:

| Manager | File | Responsibility |
|---|---|---|
| `BillManager` | `manager/BillManager.ets` | CRUD for bills, month summaries, category expense aggregation, month-to-month trends |
| `BudgetManager` | `manager/BudgetManager.ets` | Budget CRUD (category-level + total), uses `category='total'` convention for overall budget |
| `SecurityManager` | `manager/SecurityManager.ets` | AES-256-GCM encryption for sensitive data, biometric authentication (face/fingerprint) |

All managers obtain the database via `getStore(context)` from `database/DatabaseHelper.ets`, which returns a singleton `relationalStore.RdbStore`.

### Database schema

SQLite database `FinanceMind.db` with 4 tables (auto-created + seeded in `DatabaseHelper.ets`):
- **bill**: id, type (0=expense, 1=income), amount, category, remark, date, createTime
- **budget**: id, category, amount, month — special row `category='total'` stores the overall monthly budget
- **categories**: id, name, parent_id, icon, color, type (0=expense, 1=income) — seeded with 36 expense + 6 income categories
- **ai_corrections**: id, input_text, ai_category, user_category, created_at — stores AI correction feedback

### AI services

`service/AIService.ets` contains all DeepSeek API communication:
- `chatWithAI()` — General chat for the AI assistant page (AIPage)
- `parseAccountingText()` — NL-to-bill parser: extracts amount, category, date, remark, billType from free-text like "今天午饭花了35元"
- `suggestCategory()` — Recommends a category based on remark text (used in AddBillSheet with debounce)
- `parseOCRText()` — Parses raw OCR output from receipt images into structured transaction data
- `saveApiKey()` / `getStoredApiKey()` — Persists DeepSeek API key in Preferences

API keys are stored via `@kit.ArkData` preferences (key: `deepseek_api_key`).

### Notification service

`service/NotificationService.ets` checks budget status on app foreground and after bill addition:
- Sends "overspend" notification when monthly expense > total budget
- Sends "threshold" notification when expense ratio reaches a configurable percentage (default 80%)
- Deduplicates: same-type notification sent at most once per day

### Model definitions

- `model/Bill.ets` — `Bill`, `BillType`, `MonthSummary`, `MonthTrend`, `CategoryData` interfaces
- `model/Budget.ets` — `Budget` interface
- `model/Category.ets` — `CategoryItem`, `DBCategory`, `ExpenseCategoryNode`, `SubCategory` interfaces + preset category trees (`EXPENSE_CATEGORIES_TREE`, `INCOME_CATEGORIES`) + helper functions (`getCategoryIcon`, `getCategoryColor`, `getParentCategoryName`)

### Design tokens

- `common/Theme.ets` — Global design tokens imported by all pages and components: colors (primary, background, text, income, danger, etc.), spacing constants, border radius, font sizes, shadow styles, and list/icon dimensions. Ensures visual consistency across the app.

### Reusable components

- `components/BudgetProgress.ets` — `@Component` with `@Prop` used/percent/total/label/showDetail; shows a colored progress bar (green/yellow/red based on ratio)
- `components/AddBillSheet.ets` — `@CustomDialog` with NLP input, two-level expense category picker (horizontal scroll + grid), income category grid, numeric keypad, and AI category suggestion on remark input

### Page list (from `main_pages.json`)

`MainTabPage`, `BillPage`, `AIPage`, `ExportPage`, `NotificationPage`, `AboutPage`

### Key ArkUI patterns used

- `Stack` with `Stack({ alignContent: Alignment.Center })` for overlays (e.g., center text on donut chart)
- `Scroll` with `.layoutWeight(1)` for scrollable content areas; child `Column` should have `.height('100%')` + `.justifyContent(FlexAlign.Start)` to prevent vertical centering of short content
- `Canvas` with `onReady()` callback for custom chart drawing (donut, line, bar)
- `@CustomDialog` + `CustomDialogController` for bottom-sheet modals
- `@StorageLink` for reactive cross-component data signals
- `animateTo()` for smooth number transitions on the balance display
- `preferences` from `@kit.ArkData` for key-value settings storage
