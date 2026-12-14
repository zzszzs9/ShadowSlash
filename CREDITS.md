# 《暗影斩魂 · ShadowSlash v40.6.0》素材署名与许可清单

本项目为个人非商用 2D 暗黑动作肉鸽作品，**零 AI 生成美术素材**。所有资产由程序化脚本生成或来自以下人类作者的开源与免费许可素材包。

## 1. 原创程序化资产
- **动态交响 BGM 与武器斩击音效**：9 条 `assets/sfx/bgm_*.wav`（7 主轨 + 2 动态叠加分轨）与 8 条 `slash_*.wav`，由 `tools/gen_symphonic_audio.py` 程序化合成。
- **魂兵悬浮虚影与专属刀光**：`assets/sprites/weapon_spirit_*.png`、`slash_axe.png`、`slash_hook.png` 及后处理 Shader（`shaders/*.gdshader`），由项目内程序化脚本与着色器生成。

## 2. 可安全公开再分发的开源素材（CC0 / OFL-1.1）
- **Fusion Pixel Font（缝合像素字体 12px 简体中文）**
  - 作者：TakWolf 及贡献者
  - 来源：https://github.com/TakWolf/fusion-pixel-font
  - 许可：SIL Open Font License 1.1（完整许可文本见 `assets/fonts/LICENSE-fusion-pixel-OFL-1.1.txt`）
- **GothicVania Cemetery / Church / Patreon Collection**（骷髅、幽灵、火骷髅、盾卫、弓手、符文法师、第二幕死灵法师 Boss、第三幕深渊领主 Boss、三幕哥特场景与视差层、石砖瓦片）
  - 作者：Luis Zuno (ansimuz)
  - 来源：https://ansimuz.itch.io/gothicvania-cemetery & https://ansimuz.itch.io/gothicvania-patreon-collection
  - 许可：CC0 1.0 / Public Domain
- **Pixel Art Sword Slash Sprites**（基础武器斩击弧光）
  - 作者：tbbk (OpenGameArt)
  - 许可：CC0 1.0
- **Kenney RPG Audio Pack**（轻斩、命中、翻滚、跳跃、拾魂等核心拟音音效）
  - 作者：Kenney (https://kenney.nl/)
  - 许可：CC0 1.0

## 3. 非 CC0 免费素材（公开仓库再分发前需核查）
以下 2 套外部手绘精灵在 itch.io 采用免费许可而非 CC0 1.0。如将本仓库设为公开 GitHub 仓库，建议先逐一核对原作者页面关于“是否允许在公开源码仓二次分发原始 PNG 精灵图”的条款；若条款禁止原图再分发，建议替换为 CC0 素材或改用本地下载脚本：

- **Fantasy Knight**（主角 `assets/sprites/player_*.png`）
  - 作者：Nauris Amatnieks (aamatniekss)
  - 来源：https://aamatniekss.itch.io/fantasy-knight-free-pixelart-animated-character
  - 许可：免费个人与商用许可（非 CC0，请核对再分发条款）
- **Undead Executioner**（第一幕 Boss `assets/sprites/boss_*.png`）
  - 作者：Kronovi (DarkPixel)
  - 来源：https://darkpixel-kronovi.itch.io/undead-executioner
  - 许可：免费使用许可（非 CC0，请核对再分发条款）
