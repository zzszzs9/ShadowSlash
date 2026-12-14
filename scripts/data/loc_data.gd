class_name LocData
extends RefCounted

const STRINGS := {
	"tagline": {"zh": "「 永夜降诞祭 · 霜雪回响 · 血礼斩魂 」", "en": "「 Silent Blood Night · Frost Echo · Crimson Gift 」"},
	"start_run": {"zh": "踏入永夜雪牢 · 开启降诞祭", "en": "Enter Frost Dungeon · Start"},
	"soul_altar": {"zh": "灵魂祭坛 · 永久强化", "en": "Soul Altar · Meta"},
	"settings": {"zh": "系统设置 · 音量 / 全屏 / 改键", "en": "Settings · Audio/Keys"},
	"codex": {"zh": "暗黑图鉴 · 成就与神兵录", "en": "Dark Codex"},
	"skin_prefix": {"zh": "皮肤衣橱：", "en": "Skin: "},
	"heat_prefix": {"zh": "业火协议：Heat", "en": "Heat: Lv"},
	"back_title": {"zh": "回到标题 / 灵魂祭坛强化 (R)", "en": "Title / Soul Altar (R)"},
	"secret_act4": {"zh": "踏入隐藏第四幕 · 霜镜暗影猎手（圣夜真结局）", "en": "Secret Act 4 · Frost Mirror"},
	"true_victory": {"zh": "★ 圣夜真结局 · 斩碎霜镜迎来晨光！★", "en": "★ SILENT NIGHT TRUE END · DAWN RESTORED! ★"},
	"act3_victory": {"zh": "❄ 永夜降诞制霸 · 凛冬魔君已伏诛！", "en": "❄ SILENT NIGHT CONQUERED · KRAMPUS SLAIN!"},
	"defeat_title": {"zh": "霜火熄灭 · 留名顽皮清单", "en": "FROST CLAIMED · NAUGHTY LIST"},
	"lang_label": {"zh": "语言: 中文", "en": "Lang: EN"},
	"guide_footer": {"zh": "F11全屏  |  支持键鼠自定义与 Xbox/PS 手柄即插即玩", "en": "F11 Fullscreen | Custom Keys & Xbox/PS Pad Ready"},
	"pause_title": {"zh": "已暂停 · PAUSED", "en": "PAUSED"},
	"resume_btn": {"zh": "继续战斗 (Esc)", "en": "Resume (Esc)"},
	"pause_settings": {"zh": "系统设置", "en": "Settings"},
	"pause_restart": {"zh": "重开本局 (快速重启)", "en": "Restart Run"},
	"pause_title_btn": {"zh": "返回标题界面", "en": "Back to Title"},
	"settings_title": {"zh": "系统设置 · SETTINGS", "en": "SYSTEM SETTINGS"},
	"settings_close": {"zh": "保存并返回", "en": "Save & Back"},
	"boss_rush_btn": {"zh": "❄ 极夜雪橇连战 · Boss Rush", "en": "❄ Sleigh Boss Rush · 4+1"},
	"dojo_btn": {"zh": "斩魂练武场 · 自由试刀", "en": "Training Dojo"},
	"mastery_btn": {"zh": "神兵精通 · 专精殿堂", "en": "Weapon Mastery"},
	"disp_fmt": {"zh": "显示: %s (F11)", "en": "Disp: %s (F11)"},
	"vsync_lbl": {"zh": "垂直同步: %s", "en": "VSync: %s"},
	"fx_lbl": {"zh": "柔和特效: %s", "en": "Soft FX: %s"},
	"vib_lbl": {"zh": "手柄震动: %s", "en": "Rumble: %s"},
	"on_txt": {"zh": "开", "en": "ON"},
	"off_txt": {"zh": "关", "en": "OFF"},
	"vol_master": {"zh": "主音量", "en": "Master"},
	"vol_bgm": {"zh": "背景音乐", "en": "BGM"},
	"vol_sfx": {"zh": "战斗音效", "en": "SFX"},
	"rebind_btn": {"zh": "键盘按键自定义 / 查看手柄键位", "en": "Keybinds / Gamepad"},
	"pause_bgm": {"zh": "背景音乐：%s", "en": "BGM: %s"},
	"guide_footer_pad": {"zh": "十字键/摇杆导航 · [A]确认 · [B]返回 · [X]攻击 · [Y]处决 · [RB]切兵", "en": "D-Pad/Stick · [A] OK · [B] Back · [X] Atk · [Y] Exec · [RB] Swap"},
	"win_borderless": {"zh": "无边框全屏", "en": "Borderless"},
	"win_exclusive": {"zh": "独占全屏", "en": "Full"},
	"win_windowed": {"zh": "窗口(720p)", "en": "720p"},
	"build_title": {"zh": "本局构筑总览 · %s Lv.%d", "en": "Run Build · %s Lv.%d"},
	"build_stats_fmt": {"zh": "总伤 %d%% | 削韧 %d%% | 残片 %d/3 | %s %d%s", "en": "DMG %d%% | Posture %d%% | Shards %d/3 | %s %d%s"},
	"sec_affix": {"zh": "【无尽词缀 (%d)】", "en": "[Endless Affixes (%d)]"},
	"sec_relic": {"zh": "【血月遗物 (%d)】", "en": "[Relics (%d)]"},
	"sec_duo": {"zh": "【双生共鸣 (%d)】", "en": "[Duo Resonances (%d)]"},
	"sec_boon": {"zh": "【已持魂印 (%d)】", "en": "[Boons (%d)]"},
	"none_relic": {"zh": "  暂无遗物", "en": "  None yet"},
	"none_duo": {"zh": "  尚未激活（选卡时留意底部金色凑齐提示）", "en": "  None yet (watch gold duo hints when picking boons)"},
	"none_boon": {"zh": "  暂无魂印", "en": "  None yet"},
	"hud_flame_fmt": {"zh": "魂焰 %d%%", "en": "Flame %d%%"},
	"hud_exec_prompt": {"zh": "[%s] 可发动 斩魂处决！", "en": "[%s] SOUL EXECUTE READY!"},
	"hud_boon_empty": {"zh": "魂印：无", "en": "Boons: None"},
	"hud_weapon_fmt": {"zh": "[%s] 当前神兵：%s%s", "en": "[%s] Weapon: %s%s"},
	"hud_combo_fmt": {"zh": "%d 连击!", "en": "%d HIT!"},
	"end_rank_fmt": {"zh": "本局评价：%s", "en": "Run Rank: %s"},
	"end_receipt_btn": {"zh": "📜 焦黑当票", "en": "📜 Charred Receipt"},
	"rebind_title": {"zh": "按键自定义（点击任意项后按下新键；右侧为手柄默认键）", "en": "Keybinds (Click an action then press a new key; Gamepad shown on right)"},
	"rebind_reset_btn": {"zh": "恢复默认键位", "en": "Reset Defaults"},
	"rebind_back_btn": {"zh": "返回设置", "en": "Back to Settings"},
}

static func t(key: String) -> String:
	var tr_res: String = TranslationServer.translate(key)
	if tr_res != key and not tr_res.is_empty():
		return tr_res
	var lang: String = SettingsManager.language if SettingsManager.get("language") != null else "zh"
	if STRINGS.has(key):
		var entry: Dictionary = STRINGS[key]
		return String(entry.get(lang, entry.get("zh", key)))
	return key

static func _coerce_arg(spec_type: String, val: Variant) -> Variant:
	if spec_type in ["d", "i", "u", "x", "X", "o"]:
		if typeof(val) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
			return int(val)
		if typeof(val) == TYPE_STRING and String(val).is_valid_int():
			return String(val).to_int()
		return 0
	if spec_type in ["f", "F", "e", "E", "g", "G"]:
		if typeof(val) in [TYPE_INT, TYPE_FLOAT]:
			var fv := float(val)
			return 0.0 if (is_nan(fv) or is_inf(fv)) else fv
		if typeof(val) == TYPE_STRING and String(val).is_valid_float():
			var sv := String(val).to_float()
			return 0.0 if (is_nan(sv) or is_inf(sv)) else sv
		return 0.0
	return String(val)

static func tf(key: String, args: Array) -> String:
	var fmt := t(key)
	var out := ""
	var i := 0
	var arg_idx := 0
	var n := fmt.length()
	var spec_chars := "sdiuxXocfFeEgG"
	var flag_chars := "+- #0123456789."
	while i < n:
		var ch := fmt.substr(i, 1)
		if ch != "%":
			out += ch
			i += 1
			continue
		if i + 1 < n and fmt.substr(i + 1, 1) == "%":
			out += "%"
			i += 2
			continue
		var j := i + 1
		while j < n and flag_chars.find(fmt.substr(j, 1)) >= 0:
			j += 1
		if j < n and spec_chars.find(fmt.substr(j, 1)) >= 0:
			var token := fmt.substr(i, j - i + 1)
			var stype := fmt.substr(j, 1)
			if arg_idx < args.size():
				var coerced: Variant = _coerce_arg(stype, args[arg_idx])
				out += token % coerced
			arg_idx += 1
			i = j + 1
		else:
			out += ch
			i += 1
	return out
