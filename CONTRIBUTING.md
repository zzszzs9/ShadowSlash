# 参与贡献 · Contributing

感谢参与《暗影斩魂 · ShadowSlash》！本项目为**个人非商业开源项目**，坚持零 AI 生成美术素材与手感优先原则。

## 开发环境

- **Godot 4.3 或更高版本**（兼容渲染器 `GL Compatibility`，已在 4.3 / 4.4.1 语法规则下校验）。
- 克隆后首次用 Godot 打开会自动生成 `.import` / `.uid` 文件，请按 Godot 4 规范保留跟踪。

## 提交前本地校验

```bash
# 1. 静态 QA 校验（语法、纯 Tab 缩进、6 处版本同步、预加载与音频检查）
python3 tools/verify_project.py

# 2. 真引擎无头导入与冒烟测试（需要本机安装 godot 4.3+）
godot --headless --path . --import || true
godot --headless --path . --import 2>&1 | tee import.log
godot --headless --path . --fixed-fps 60 res://tools/smoke_test.tscn 2>&1 | tee smoke.log
bash tools/ci_check_logs.sh import.log smoke.log
```

## 代码风格与红线

- **纯 Tab 缩进**：所有 `.gd` 与 `.gdshader` 严格使用 Tab 缩进。
- **静态类型安全**：不要对动态成员或 `String % ...` 结果使用无类型 `:=`（避免在 Godot 4.4+ 触发 Parse Error）。
- **确定性随机**：地图、掉落、战斗与纯视觉/音效随机分别调用 `RunRng.map()`、`RunRng.loot()`、`RunRng.combat()`、`RunRng.fx()`，禁止用视觉随机污染玩法种子。
- **战斗手感红线**：请勿在未讨论的前提下改动现有 7 把武器的基础帧数据、Boss 拼刀判定窗口或地面摩擦参数。

## 素材与许可要求

- 任何新增素材必须附上明确来源与许可，并同步更新 `THIRD_PARTY_NOTICES.md` 与 `ASSET_MANIFEST.csv`。
- 仅接受 CC0、CC BY 4.0、SIL OFL 1.1 或作者原创可再分发素材；不接受禁止再分发、许可不明或 AI 生成的美术/音频素材。
