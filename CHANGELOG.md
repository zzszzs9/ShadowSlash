# Changelog

格式遵循 [Keep a Changelog](https://keepachangelog.com/)。

## [40.6.0] - 2026-12-12

### Added
- **Godot 4 原生 `TranslationServer` + `.po` 多语言翻译管线**：
  - 生成标准 GNU gettext 翻译目录 `locale/messages.pot`、`locale/zh.po`、`locale/en.po`（58 个活跃键值），并在 `project.godot` 注册原生 `.po` 加载与 `zh` 回退语言。
  - 新增 `tools/sync_translations.py` 导出与一致性校验工具（校验中英键值完整与 printf 占位符数量匹配），并接入 GitHub Actions 静态 CI。
  - `LocData.t()` 优先读取 `TranslationServer.translate()`（社区新增其他语种 `.po` 即可免改脚本生效），`SettingsManager` 切换语言时实时同步 `TranslationServer.set_locale()`。
  - 扩充 HUD / 结算界面 / 改键界面 10 处高频文本走多语言键，并在 `tools/smoke_test.gd` 补入中英切换冒烟断言。

## [40.5.0] - 2026-12-12

### Added
- `scripts/core/encounter_director.gd`（`EncounterDirector`）：新增基于 `RunRng.map()` 确定性种子的**房间池与预算刷怪生成器**，为普通战斗房按幕数、房号、无尽轮回与业火热度动态抽取地形布局与双波敌群（保留第 1 殿教学房、所有 Boss 房、记忆裂隙与魂火宝库的手工编排）。
- `scripts/boon_manager.gd`：新增 23 个基础魂印与双神魂印的 `BOON_RARITY` 稀有度与标签查询接口，并在三选一权重中引入流派同源史诗共鸣加成。
- `tools/smoke_test.gd` 新增 `EncounterDirector` 确定性与预算下限冒烟断言。

### Changed
- **二轮绞杀者拆分 `scripts/main.gd`**（`3754L` → `2733L`，累计净瘦身 `2094` 行）：抽离 `scripts/core/room_director.gd`（`RoomDirector`）与 `scripts/ui/modals/title_settings_modals.gd`（`TitleSettingsModals`）。

## [40.4.0] - 2026-12-12

### Changed
- **绞杀者模式拆分 `scripts/main.gd`**（`4827L` → `3754L`，净瘦身 `1073` 行），保留所有原有入口签名与战斗帧数红线零改动：
  - `scripts/core/route_resolver.gd`（`RouteResolver`）：抽离分支传送门坐标计算、路线决策列表、传送门情报解析与入房路线效果结算。
  - `scripts/ui/hud_controller.gd`（`HudController`）：抽离战斗 HUD 构建、动态按键提示、血条/魂焰/冷却刷新、风格评级、新手指引与 Boss 登场/二阶段演出横幅。
  - `scripts/ui/modals/end_modal.gd`（`EndModal`）：抽离结算弹窗构建与无尽轮回衔接逻辑。

### Added
- `tools/smoke_test.gd` 新增 `RouteResolver` 纯逻辑断言校验；`tools/verify_project.py` 新增针对 `Node` 参数 `:= m.` 的 Godot 4.4+ 类型推导静态守卫。

## [40.3.0] - 2026-12-12

### Fixed
- 修复 `scripts/main.gd` 在 Godot 4.4+ 下的 4 处动态属性 `:=` 类型推导解析错误，为 `scripts/player.gd` 补充 `class_name Player` 并将 `main.gd` 中 `player` 明确声明为 `Player`。
- 修复 `scripts/combat_juice.gd` 中 4 处 `:= "..." % ...` 字符串格式化类型推导隐患。
- 移除未被引用的冗余脚本 `scripts/training_dummy.gd`（场景统一使用 `scripts/enemy_dummy.gd`）。

### Added
- `scripts/core/run_rng.gd`：新增分流确定性随机管理器（`map` / `loot` / `combat` / `fx` 四路隔离），避免视觉粒子与音效音高随机污染同一 Seed 的关卡与掉落复现。
- `scripts/core/save_manager.gd` 与 `scripts/settings_manager.gd`：补齐 `SAVE_VERSION` / `SETTINGS_VERSION` 读取与自动迁移管线。
- `tools/smoke_test.gd`、`tools/smoke_test.tscn`、`tools/ci_check_logs.sh`：接入真引擎无头冒烟测试（覆盖全弹窗、战役、练武场、Boss Rush、第四幕与 `RunRng` 确定性校验），并升级 `.github/workflows/ci.yml` 串联静态 QA 与 Godot 4.3 / 4.4.1 无头实跑。
- 开源合规与仓库规范套件：`ASSET_MANIFEST.csv`、`THIRD_PARTY_NOTICES.md`、`CONTRIBUTING.md`、`CHANGELOG.md`、`.gitattributes`、Issue/PR 模板，以及受限素材灰盒占位切换脚本 `tools/make_placeholders.py`。

### Changed
- `project.godot` 最低引擎特性标记更新为 Godot `4.3`（匹配 `Button.autowrap_mode` 与无头 CI 矩阵）。

## [40.2.0] - 2026-12-11

### Fixed
- 完成全量精细打磨（P0/P1/P2 共 52 项修复），清理 11 张遗留单帧旧图，修正 Windows 导出预设（`s3tc_bptc=true`、`export_angle=0`），修复 `enemy_dummy.gd` 新手引导动作名错误与 6 处版本号同步。

### Added
- 新增根目录 MIT `LICENSE`，升级静态 QA 校验脚本 `tools/verify_project.py` 至 v6.0。
