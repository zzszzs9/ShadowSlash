class_name HudController
extends RefCounted
## 战斗 HUD 构建、动态按键提示、状态条刷新与 Boss 演出横幅控制器（从 main.gd 抽离）。

const BOON_MANAGER := preload("res://scripts/boon_manager.gd")
const LOC := preload("res://scripts/data/loc_data.gd")
const MODAL_UI := preload("res://scripts/ui/modal_controller.gd")

static func build_hud(m: Node) -> void:
	var hud_node: CanvasLayer = m.hud
	var root := Control.new()
	root.name = "CombatHudRoot"
	root.size = Vector2(640, 360)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._combat_hud_root = root
	hud_node.add_child(root)

	var hp_frame := Panel.new()
	hp_frame.position = Vector2(12, 10)
	hp_frame.size = Vector2(184, 20)
	root.add_child(hp_frame)

	var ghost_lbl := Label.new()
	ghost_lbl.position = Vector2(472, 2)
	ghost_lbl.size = Vector2(156, 13)
	ghost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ghost_lbl.add_theme_font_size_override("font_size", 9)
	ghost_lbl.add_theme_color_override("font_color", Color(0.86, 0.88, 0.94))
	ghost_lbl.visible = false
	m._ghost_split_label = ghost_lbl
	root.add_child(ghost_lbl)

	var rally_fill := ColorRect.new()
	rally_fill.position = Vector2(16, 14)
	rally_fill.size = Vector2(176, 12)
	rally_fill.color = Color(0.58, 0.12, 0.22, 0.92)
	m._hp_rally_fill = rally_fill
	root.add_child(rally_fill)

	var lag_fill := ColorRect.new()
	lag_fill.position = Vector2(16, 14)
	lag_fill.size = Vector2(176, 12)
	lag_fill.color = Color(1.0, 0.96, 0.88, 0.92)
	m._hp_lag_fill = lag_fill
	root.add_child(lag_fill)

	var hp_fill := ColorRect.new()
	hp_fill.position = Vector2(16, 14)
	hp_fill.size = Vector2(176, 12)
	hp_fill.color = Color(0.92, 0.22, 0.32)
	m._hp_fill = hp_fill
	root.add_child(hp_fill)

	var hp_lbl := Label.new()
	hp_lbl.position = Vector2(20, 11)
	hp_lbl.text = "HP 100 / 100"
	hp_lbl.add_theme_font_size_override("font_size", 11)
	hp_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.05))
	hp_lbl.add_theme_constant_override("outline_size", 2)
	m._hp_label = hp_lbl
	root.add_child(hp_lbl)

	var buff_lbl := Label.new()
	buff_lbl.position = Vector2(352, 298)
	buff_lbl.size = Vector2(276, 16)
	buff_lbl.clip_text = true
	buff_lbl.text = ""
	buff_lbl.add_theme_font_size_override("font_size", 10)
	buff_lbl.add_theme_color_override("font_color", Color(0.45, 0.98, 1.0))
	buff_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	buff_lbl.add_theme_constant_override("outline_size", 2)
	m._status_buff_label = buff_lbl
	root.add_child(buff_lbl)

	var flame_bg := Panel.new()
	flame_bg.position = Vector2(12, 32)
	flame_bg.size = Vector2(184, 10)
	root.add_child(flame_bg)
	MODAL_UI.style_hud_bar_frame(flame_bg, Color(0.56, 0.92, 1.0))

	var flame_fill := ColorRect.new()
	flame_fill.position = Vector2(16, 35)
	flame_fill.size = Vector2(0, 4)
	flame_fill.color = Color(0.32, 0.88, 1.0)
	m._flame_fill = flame_fill
	root.add_child(flame_fill)

	var flame_lbl := Label.new()
	flame_lbl.position = Vector2(14, 44)
	flame_lbl.text = "魂焰 0%"
	flame_lbl.add_theme_font_size_override("font_size", 10)
	flame_lbl.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	flame_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.08))
	flame_lbl.add_theme_constant_override("outline_size", 2)
	m._flame_label = flame_lbl
	root.add_child(flame_lbl)

	var room_lbl := Label.new()
	room_lbl.position = Vector2(204, 10)
	room_lbl.size = Vector2(260, 18)
	room_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_lbl.clip_text = true
	room_lbl.text = "第 1 殿"
	room_lbl.add_theme_font_size_override("font_size", 12)
	room_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.68))
	room_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.03, 0.06))
	room_lbl.add_theme_constant_override("outline_size", 2)
	m._room_label = room_lbl
	root.add_child(room_lbl)

	var room_sub := Label.new()
	room_sub.position = Vector2(204, 27)
	room_sub.size = Vector2(260, 15)
	room_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_sub.clip_text = true
	room_sub.text = ""
	room_sub.add_theme_font_size_override("font_size", 9)
	room_sub.add_theme_color_override("font_color", Color(0.76, 0.86, 0.96))
	room_sub.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.08))
	room_sub.add_theme_constant_override("outline_size", 2)
	m._room_sub_label = room_sub
	root.add_child(room_sub)

	var boon_lbl := Label.new()
	boon_lbl.position = Vector2(88, 44)
	boon_lbl.size = Vector2(406, 15)
	boon_lbl.clip_text = true
	boon_lbl.text = LOC.t("hud_boon_empty")
	boon_lbl.add_theme_font_size_override("font_size", 10)
	boon_lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.94))
	boon_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.08))
	boon_lbl.add_theme_constant_override("outline_size", 2)
	m._boon_list_label = boon_lbl
	root.add_child(boon_lbl)

	var weapon_lbl := Label.new()
	weapon_lbl.position = Vector2(352, 316)
	weapon_lbl.size = Vector2(276, 18)
	weapon_lbl.clip_text = true
	weapon_lbl.text = "[Q] 当前神兵：断魂大剑"
	weapon_lbl.add_theme_font_size_override("font_size", 11)
	weapon_lbl.add_theme_color_override("font_color", m._current_weapon_color)
	weapon_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.04))
	weapon_lbl.add_theme_constant_override("outline_size", 2)
	m._weapon_label = weapon_lbl
	root.add_child(weapon_lbl)

	var combo_lbl := Label.new()
	combo_lbl.position = Vector2(490, 14)
	combo_lbl.size = Vector2(138, 24)
	combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	combo_lbl.text = ""
	combo_lbl.add_theme_font_size_override("font_size", 18)
	combo_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	combo_lbl.add_theme_color_override("font_outline_color", Color(0.15, 0.04, 0.06))
	combo_lbl.add_theme_constant_override("outline_size", 3)
	m._combo_label = combo_lbl
	root.add_child(combo_lbl)

	var style_root := Control.new()
	style_root.position = Vector2(506, 44)
	style_root.size = Vector2(122, 34)
	style_root.pivot_offset = Vector2(61, 17)
	style_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_root.visible = false
	m._style_rank_root = style_root
	root.add_child(style_root)

	var style_letter := Label.new()
	style_letter.position = Vector2(0, 0)
	style_letter.size = Vector2(56, 26)
	style_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	style_letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_letter.add_theme_font_size_override("font_size", 20)
	style_letter.add_theme_constant_override("outline_size", 3)
	style_letter.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.06))
	m._style_rank_letter = style_letter
	style_root.add_child(style_letter)

	var style_title := Label.new()
	style_title.position = Vector2(60, 8)
	style_title.size = Vector2(62, 16)
	style_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_title.add_theme_font_size_override("font_size", 9)
	style_title.add_theme_constant_override("outline_size", 2)
	style_title.add_theme_color_override("font_outline_color", Color(0.04, 0.01, 0.05))
	m._style_rank_title = style_title
	style_root.add_child(style_title)

	var s_bg := ColorRect.new()
	s_bg.position = Vector2(14, 27)
	s_bg.size = Vector2(106, 4)
	s_bg.color = Color(0.10, 0.08, 0.16, 0.85)
	s_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_root.add_child(s_bg)

	var style_fill := ColorRect.new()
	style_fill.position = Vector2(14, 27)
	style_fill.size = Vector2(0, 4)
	style_fill.color = Color(1.0, 0.82, 0.30)
	style_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._style_rank_fill = style_fill
	style_root.add_child(style_fill)

	var exec_p := Label.new()
	exec_p.position = Vector2(170, 218)
	exec_p.size = Vector2(300, 20)
	exec_p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exec_p.text = "[U] 可发动 斩魂处决！"
	exec_p.visible = false
	exec_p.add_theme_font_size_override("font_size", 13)
	exec_p.add_theme_color_override("font_color", Color(1.0, 0.84, 0.24))
	exec_p.add_theme_color_override("font_outline_color", Color(0.14, 0.02, 0.05))
	exec_p.add_theme_constant_override("outline_size", 3)
	m._exec_prompt = exec_p
	root.add_child(exec_p)

	var boss_root := Control.new()
	boss_root.name = "BossBarRoot"
	boss_root.position = Vector2(160, 82)
	boss_root.visible = false
	m._boss_bar_root = boss_root
	root.add_child(boss_root)

	var boss_name := Label.new()
	boss_name.text = "王座守卫 · 骸骨领主"
	boss_name.position = Vector2(0, -16)
	boss_name.size = Vector2(320, 15)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.clip_text = true
	boss_name.add_theme_font_size_override("font_size", 11)
	boss_name.add_theme_color_override("font_color", Color(1.0, 0.82, 0.38))
	boss_name.add_theme_color_override("font_outline_color", Color(0.12, 0.02, 0.04))
	boss_name.add_theme_constant_override("outline_size", 2)
	m._boss_name_label = boss_name
	boss_root.add_child(boss_name)

	var b_bg := Panel.new()
	b_bg.size = Vector2(324, 14)
	b_bg.position = Vector2(-2, -2)
	boss_root.add_child(b_bg)

	var b_lag := ColorRect.new()
	b_lag.position = Vector2(2, 2)
	b_lag.size = Vector2(316, 6)
	b_lag.color = Color(1.0, 0.96, 0.90, 0.92)
	m._boss_hp_lag_fill = b_lag
	boss_root.add_child(b_lag)

	var b_hp := ColorRect.new()
	b_hp.position = Vector2(2, 2)
	b_hp.size = Vector2(316, 6)
	b_hp.color = Color(0.92, 0.18, 0.28)
	m._boss_hp_fill = b_hp
	boss_root.add_child(b_hp)

	var p_bg := ColorRect.new()
	p_bg.position = Vector2(2, 10)
	p_bg.size = Vector2(316, 3)
	p_bg.color = Color(0.14, 0.10, 0.16, 0.9)
	boss_root.add_child(p_bg)

	var b_pos := ColorRect.new()
	b_pos.position = Vector2(2, 10)
	b_pos.size = Vector2(316, 3)
	b_pos.color = Color(0.95, 0.72, 0.20)
	m._boss_posture_fill = b_pos
	boss_root.add_child(b_pos)

	var skills: Array = [
		["attack", "连斩", "atk", 1.0],
		["dash", "翻滚", "dash", 0.45],
		["skill_1", "处决/波", "s1", 1.2],
		["skill_2", "乱舞", "s2", 4.2],
		["blood_pact", "血契", "pact", 9.0],
	]
	for idx in range(skills.size()):
		var item: Array = skills[idx]
		var box := Panel.new()
		box.position = Vector2(12 + idx * 66, 314)
		box.size = Vector2(62, 36)
		root.add_child(box)

		var cd_mask := ColorRect.new()
		cd_mask.position = Vector2(2, 2)
		cd_mask.size = Vector2(58, 0)
		cd_mask.color = Color(0.02, 0.01, 0.05, 0.68)
		cd_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cd_mask)
		m._cd_overlays[item[2]] = [cd_mask, float(item[3])]

		var lbl := Label.new()
		lbl.position = Vector2(15 + idx * 66, 317)
		lbl.size = Vector2(56, 30)
		lbl.clip_text = true
		lbl.text = "[%s] %s\n就绪" % [SettingsManager.get_action_prompt(String(item[0])), item[1]]
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.68))
		root.add_child(lbl)
		m._cd_labels[item[2]] = [lbl, String(item[0]), String(item[1])]

	var hint_lbl := Label.new()
	hint_lbl.position = Vector2(352, 336)
	hint_lbl.size = Vector2(276, 18)
	hint_lbl.clip_text = true
	hint_lbl.text = ""
	hint_lbl.add_theme_font_size_override("font_size", 10)
	hint_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.88, 0.85))
	m._hint_label = hint_lbl
	root.add_child(hint_lbl)

static func refresh_dynamic_key_prompts(m: Node) -> void:
	var sw_key: String = SettingsManager.get_action_prompt("switch_weapon")
	var s1_key: String = SettingsManager.get_action_prompt("skill_1")
	var atk_key: String = SettingsManager.get_action_prompt("attack")
	var down_key: String = SettingsManager.get_action_prompt("move_down")
	var p: Player = m.player

	if is_instance_valid(m._weapon_label):
		var m_lvl: int = CombatJuice.get_weapon_mastery_level(p.weapon_id) if is_instance_valid(p) else 0
		var m_star: String = " ★★" if m_lvl >= 4 else (" ★" if m_lvl >= 3 else "")
		m._weapon_label.text = LOC.tf("hud_weapon_fmt", [sw_key, String(m._current_weapon_name), m_star])
		m._weapon_label.add_theme_color_override("font_color", m._current_weapon_color)
	if is_instance_valid(m._exec_prompt):
		m._exec_prompt.text = LOC.tf("hud_exec_prompt", [s1_key])
	if is_instance_valid(m._hint_label):
		var ch_key: String = SettingsManager.get_action_prompt("chalice")
		var pause_str: String = "Start暂停" if SettingsManager.using_gamepad else "Esc暂停 F11全屏"
		m._hint_label.text = "[%s]圣杯  %s+%s下砸  %s" % [ch_key, down_key, atk_key, pause_str]
	var cd_labels: Dictionary = m._cd_labels
	for slot_key in cd_labels.keys():
		var entry: Array = cd_labels[slot_key]
		var lbl: Label = entry[0]
		if is_instance_valid(lbl):
			lbl.text = "[%s] %s\n就绪" % [SettingsManager.get_action_prompt(String(entry[1])), String(entry[2])]
	var jump_key: String = SettingsManager.get_action_prompt("jump")
	for p_entry in m._portal_choices:
		var p_prompt: Label = p_entry.get("prompt")
		if is_instance_valid(p_prompt):
			p_prompt.text = "▼ 按 [%s/%s] 进入 ▼" % [jump_key, atk_key]
	if is_instance_valid(p):
		p._emit_stats()
	if is_instance_valid(m._title_guide_label):
		m._title_guide_label.text = LOC.t("guide_footer_pad") if SettingsManager.using_gamepad else LOC.t("guide_footer")
	if bool(m._in_dojo_mode):
		m._update_dojo_hud(0.0)

static func update_boon_list_label(m: Node) -> void:
	var p: Player = m.player
	var names: Array[String] = []
	for d in BOON_MANAGER.DUO_BOONS:
		if p.boons.has(d["id"]):
			names.append(String(d["name"]))
	for b in BOON_MANAGER.BOONS:
		if p.boons.has(b["id"]):
			names.append(String(b["name"]))
	if int(p.fallback_stacks["vitality"]) > 0:
		names.append("淬体×%d" % int(p.fallback_stacks["vitality"]))
	if int(p.fallback_stacks["haste"]) > 0:
		names.append("疾影×%d" % int(p.fallback_stacks["haste"]))
	if int(p.fallback_stacks["crit"]) > 0:
		names.append("锐意×%d" % int(p.fallback_stacks["crit"]))
	var rel_names: Array[String] = []
	for rk in p.relics.keys():
		var rd: Dictionary = RelicData.get_relic(String(rk))
		if not rd.is_empty():
			rel_names.append(String(rd["name"]))
	var rel_prefix: String = ("遗物：" + "·".join(rel_names) + "  |  ") if rel_names.size() > 0 else ""
	m._boon_list_label.text = rel_prefix + "魂印：" + (" / ".join(names) if names.size() > 0 else "无")

static func on_player_stats_updated(
	m: Node,
	hp: int,
	rally_hp: int,
	max_hp: int,
	flame: float,
	dash_cd: float,
	s1_cd: float,
	s2_cd: float,
	can_exec: bool,
	pact_cd: float,
	pact_active: float
) -> void:
	var ratio: float = clampf(float(hp) / float(max_hp), 0.0, 1.0)
	var target_w: float = 176.0 * ratio
	m._low_hp_flag = (hp > 0 and ratio <= 0.30)

	m._hp_fill.size.x = target_w
	m._hp_rally_fill.size.x = 176.0 * clampf(float(hp + rally_hp) / float(max_hp), 0.0, 1.0)
	if ratio < float(m._last_hp_ratio):
		if is_instance_valid(m._hp_lag_tween):
			m._hp_lag_tween.kill()
		var tw: Tween = m.create_tween()
		m._hp_lag_tween = tw
		tw.tween_property(m._hp_lag_fill, "size:x", target_w, 0.30).set_delay(0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		m._hp_lag_fill.size.x = target_w
	m._last_hp_ratio = ratio

	m._hp_label.text = ("HP %d (+%d虚血)" % [hp, rally_hp]) if rally_hp > 0 else ("HP %d / %d" % [hp, max_hp])
	var p: Player = m.player
	if is_instance_valid(m._status_buff_label) and is_instance_valid(p):
		var tags: Array[String] = []
		var dev_rem: float = p.get_devour_fury_remaining() if p.has_method("get_devour_fury_remaining") else 0.0
		if dev_rem > 0.05:
			tags.append("✦吞噬狂潮 %.1fs (+30%%攻/+18%%速)" % dev_rem)
		if p.has_method("is_blood_overdrive") and bool(p.is_blood_overdrive()):
			tags.append("血债狂涌")
		if p.soul_aegis_charges > 0:
			tags.append("✦护命魂珠 ×%d" % p.soul_aegis_charges)
		if p.chalice_frenzy_timer > 0.05:
			tags.append("圣杯狂潮 %.1fs" % p.chalice_frenzy_timer)
		var harm_rem: float = p.get_dual_harmony_remaining() if p.has_method("get_dual_harmony_remaining") else 0.0
		if harm_rem > 0.05:
			tags.append("双刃同调 %.1fs" % harm_rem)
		if CombatJuice.blood_moon_frenzy_active:
			tags.append("血月古钟狂潮")
		var fang_rem: float = p.get_obsidian_fang_remaining() if p.has_method("get_obsidian_fang_remaining") else 0.0
		if fang_rem > 0.05:
			tags.append("魔牙 %.1fs" % fang_rem)
		if CombatJuice.mirror_gambit_active:
			tags.append("✦镜渊赌约")
		if bool(m._cursed_trial_active) and float(m._cursed_trial_timer) > 0.05:
			tags.append("宿命血试 %.1fs" % float(m._cursed_trial_timer))
		m._status_buff_label.text = " | ".join(tags)
		m._status_buff_label.add_theme_color_override("font_color", Color(0.45, 0.98, 1.0) if dev_rem > 0.05 else Color(1.0, 0.36, 0.48))

	m._flame_fill.size.x = 176.0 * clampf(flame / 100.0, 0.0, 1.0)
	m._flame_label.text = LOC.tf("hud_flame_fmt", [int(flame)])
	m._exec_prompt.visible = can_exec

	update_cd_slot(m, "dash", dash_cd)
	update_cd_slot(m, "s1", s1_cd)
	update_cd_slot(m, "s2", s2_cd)
	var cd_labels: Dictionary = m._cd_labels
	var cd_overlays: Dictionary = m._cd_overlays
	if SettingsManager.challenge_trial == "iron_discipline" and not bool(m._in_dojo_mode) and cd_labels.has("pact"):
		var p_entry_i: Array = cd_labels["pact"]
		var p_lbl_i: Label = p_entry_i[0]
		p_lbl_i.text = "[%s] 血契\n禁律" % SettingsManager.get_action_prompt("blood_pact")
		p_lbl_i.add_theme_color_override("font_color", Color(0.50, 0.50, 0.56))
		if cd_overlays.has("pact"):
			var p_mask_i: ColorRect = cd_overlays["pact"][0]
			p_mask_i.size.y = 32.0
	elif pact_active > 0.05 and cd_labels.has("pact"):
		var p_entry: Array = cd_labels["pact"]
		var p_lbl: Label = p_entry[0]
		p_lbl.text = "[%s] 狂暴\n%.1fs" % [SettingsManager.get_action_prompt("blood_pact"), pact_active]
		p_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.48))
		if cd_overlays.has("pact"):
			var p_mask: ColorRect = cd_overlays["pact"][0]
			p_mask.size.y = 0.0
	else:
		update_cd_slot(m, "pact", pact_cd)

static func update_cd_slot(m: Node, key: String, cd: float) -> void:
	var cd_labels: Dictionary = m._cd_labels
	var cd_overlays: Dictionary = m._cd_overlays
	if not cd_labels.has(key):
		return
	var entry: Array = cd_labels[key]
	var lbl: Label = entry[0]
	var key_str: String = SettingsManager.get_action_prompt(String(entry[1]))
	if cd_overlays.has(key):
		var ov: Array = cd_overlays[key]
		var mask: ColorRect = ov[0]
		var max_cd: float = float(ov[1])
		mask.size.y = 32.0 * clampf(cd / max_cd, 0.0, 1.0)
	if cd > 0.05:
		lbl.text = "[%s] %s\n%.1fs" % [key_str, String(entry[2]), cd]
		lbl.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
	else:
		lbl.text = "[%s] %s\n就绪" % [key_str, String(entry[2])]
		lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.65))

static func on_style_rank_changed(m: Node, tier: int, letter: String, title: String, col: Color, progress: float, ranked_up: bool) -> void:
	if not is_instance_valid(m._style_rank_root):
		return
	m._style_rank_root.visible = (tier > 0)
	if tier <= 0:
		m._last_style_tier = 0
		return
	if tier != int(m._last_style_tier):
		m._last_style_tier = tier
		m._style_rank_letter.text = letter
		m._style_rank_letter.add_theme_color_override("font_color", col)
		m._style_rank_title.text = title
		m._style_rank_title.add_theme_color_override("font_color", col)
		m._style_rank_fill.color = col
	m._style_rank_fill.size.x = 106.0 * clampf(progress, 0.0, 1.0)
	if ranked_up and not SettingsManager.reduced_screen_fx:
		if is_instance_valid(m._style_rank_tween):
			m._style_rank_tween.kill()
		m._style_rank_root.scale = Vector2(1.22, 1.22)
		var tw: Tween = m._style_rank_root.create_tween()
		m._style_rank_tween = tw
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		if tw.has_method("set_ignore_time_scale"):
			tw.call("set_ignore_time_scale", true)
		tw.tween_property(m._style_rank_root, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func show_onboarding_tip(m: Node, room_idx: int) -> void:
	var k_sw: String = SettingsManager.get_action_prompt("switch_weapon")
	var k_sh: String = SettingsManager.get_action_prompt("skill_2")
	var k_bp: String = SettingsManager.get_action_prompt("blood_pact")
	var tips: Array[String] = [
		"✦ 新手指引 1/3：受击留虚血，立刻[攻击]反砍回血 · [闪避]带无敌帧",
		"✦ 新手指引 2/3：金光=可拼刀反击 · 红光=不可格挡需闪避 · 紫光=[处决]斩杀",
		"✦ 新手指引 3/3：[%s切刃]触发追击 · [%s幽影]召唤残像 · [%s血契]透支爆发" % [k_sw, k_sh, k_bp],
	]
	if room_idx < 0 or room_idx >= tips.size():
		return
	var hud_node: CanvasLayer = m.hud
	var old_tip: Node = hud_node.get_node_or_null("OnboardingTip")
	if is_instance_valid(old_tip):
		old_tip.queue_free()
	var tip_lbl := Label.new()
	tip_lbl.name = "OnboardingTip"
	tip_lbl.text = tips[room_idx]
	tip_lbl.position = Vector2(40, 128)
	tip_lbl.size = Vector2(560, 18)
	tip_lbl.z_index = 50
	tip_lbl.clip_text = true
	tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_lbl.add_theme_font_size_override("font_size", 10)
	tip_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52, 0.96))
	tip_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 0.95))
	tip_lbl.add_theme_constant_override("outline_size", 2)
	hud_node.add_child(tip_lbl)
	var tw: Tween = tip_lbl.create_tween()
	tw.tween_interval(5.2)
	tw.tween_property(tip_lbl, "modulate:a", 0.0, 0.65)
	tw.tween_callback(tip_lbl.queue_free)

static func play_room_fade_in(m: Node) -> void:
	var hud_node: CanvasLayer = m.hud
	if not is_instance_valid(hud_node):
		return
	if not is_instance_valid(m._fade_rect):
		var fr := ColorRect.new()
		fr.size = Vector2(640, 360)
		fr.color = Color(0.02, 0.01, 0.04, 1.0)
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fr.z_index = 90
		m._fade_rect = fr
		hud_node.add_child(fr)
	if is_instance_valid(m._fade_tween):
		m._fade_tween.kill()
	m._fade_rect.modulate.a = 0.88
	var tw: Tween = m._fade_rect.create_tween()
	m._fade_tween = tw
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if tw.has_method("set_ignore_time_scale"):
		tw.call("set_ignore_time_scale", true)
	tw.tween_property(m._fade_rect, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func play_boss_intro_banner(m: Node, boss_title: String, subtitle: String) -> void:
	var hud_node: CanvasLayer = m.hud
	if not is_instance_valid(hud_node):
		return
	var intro := Control.new()
	intro.size = Vector2(640, 360)
	intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro.z_index = 95
	hud_node.add_child(intro)

	var top_bar := ColorRect.new()
	top_bar.color = Color(0.02, 0.01, 0.04, 0.94)
	top_bar.position = Vector2(0, -28)
	top_bar.size = Vector2(640, 28)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro.add_child(top_bar)

	var bot_bar := ColorRect.new()
	bot_bar.color = Color(0.02, 0.01, 0.04, 0.94)
	bot_bar.position = Vector2(0, 360)
	bot_bar.size = Vector2(640, 28)
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro.add_child(bot_bar)

	var band := ColorRect.new()
	band.color = Color(0.05, 0.02, 0.09, 0.78)
	band.position = Vector2(0, 146)
	band.size = Vector2(640, 56)
	band.modulate.a = 0.0
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro.add_child(band)

	var sub_lbl := Label.new()
	sub_lbl.text = subtitle
	sub_lbl.position = Vector2(0, 150)
	sub_lbl.size = Vector2(640, 16)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 10)
	sub_lbl.add_theme_color_override("font_color", Color(0.95, 0.35, 0.48))
	sub_lbl.modulate.a = 0.0
	intro.add_child(sub_lbl)

	var main_lbl := Label.new()
	main_lbl.text = boss_title
	main_lbl.position = Vector2(0, 166)
	main_lbl.size = Vector2(640, 28)
	main_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_lbl.add_theme_font_size_override("font_size", 20)
	main_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	main_lbl.modulate.a = 0.0
	intro.add_child(main_lbl)

	var tw: Tween = intro.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if tw.has_method("set_ignore_time_scale"):
		tw.call("set_ignore_time_scale", true)
	tw.set_parallel(true)
	tw.tween_property(top_bar, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(bot_bar, "position:y", 332.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(band, "modulate:a", 1.0, 0.18)
	tw.tween_property(sub_lbl, "modulate:a", 1.0, 0.22)
	tw.tween_property(main_lbl, "modulate:a", 1.0, 0.22)
	tw.chain().tween_interval(0.95)
	tw.chain().set_parallel(true)
	tw.tween_property(top_bar, "position:y", -28.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(bot_bar, "position:y", 360.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(band, "modulate:a", 0.0, 0.22)
	tw.tween_property(sub_lbl, "modulate:a", 0.0, 0.20)
	tw.tween_property(main_lbl, "modulate:a", 0.0, 0.20)
	tw.chain().tween_callback(intro.queue_free)

static func on_boss_phase2_entered(m: Node, boss_title: String, quote: String, accent_color: Color) -> void:
	var fx_layer: Node2D = m.effects_layer
	if not SettingsManager.reduced_screen_fx and is_instance_valid(fx_layer):
		for b_node in m.get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(b_node) and b_node.has_signal("boss_hp_changed"):
				var bp: Vector2 = (b_node as Node2D).global_position
				CombatJuice.spawn_ring_wave(bp, 14.0, 140.0, Color(1.0, 0.22, 0.36, 0.88), 0.38, fx_layer, 3.8, 1.0)
				CombatJuice.spawn_ring_wave(bp, 10.0, 105.0, accent_color, 0.30, fx_layer, 3.0, 1.0)
				CombatJuice.spawn_hit_sparks(bp, Vector2(0, -1), accent_color, 16, fx_layer)
				break
	var hud_node: CanvasLayer = m.hud
	if not is_instance_valid(hud_node):
		return
	CombatJuice.trigger_impact_frame(0.065)
	CombatJuice.duck_bgm(0.45)
	if is_instance_valid(m._canvas_mod):
		var target_mod: Color = accent_color.lerp(Color(0.32, 0.24, 0.40, 1.0), 0.62)
		target_mod.a = 1.0
		if is_instance_valid(m._env_mod_tween):
			m._env_mod_tween.kill()
		var env_tw: Tween = m.create_tween()
		m._env_mod_tween = env_tw
		env_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		if env_tw.has_method("set_ignore_time_scale"):
			env_tw.call("set_ignore_time_scale", true)
		env_tw.tween_property(m._canvas_mod, "color", target_mod, 0.85)
	for tl in m._torch_lights:
		if is_instance_valid(tl):
			tl.color = tl.color.lerp(accent_color, 0.55)
	if is_instance_valid(m._active_boss):
		var b_spr: Sprite2D = m._active_boss.get("_sprite") as Sprite2D
		if is_instance_valid(b_spr) and b_spr.material is ShaderMaterial:
			(b_spr.material as ShaderMaterial).set_shader_parameter("aura_pulse", 0.35 if SettingsManager.reduced_screen_fx else 0.85)

	var banner := Control.new()
	banner.size = Vector2(640, 360)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.z_index = 96
	hud_node.add_child(banner)

	var top_b := ColorRect.new()
	top_b.color = Color(0.02, 0.01, 0.04, 0.92)
	top_b.position = Vector2(0, -24)
	top_b.size = Vector2(640, 24)
	top_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(top_b)

	var bot_b := ColorRect.new()
	bot_b.color = Color(0.02, 0.01, 0.04, 0.92)
	bot_b.position = Vector2(0, 360)
	bot_b.size = Vector2(640, 24)
	bot_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(bot_b)

	var strip := ColorRect.new()
	strip.color = Color(0.06, 0.02, 0.08, 0.80)
	strip.position = Vector2(0, 86)
	strip.size = Vector2(640, 44)
	strip.modulate.a = 0.0
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(strip)

	var t_lbl := Label.new()
	t_lbl.text = "❄ 【 %s · 极夜二阶段觉醒 】 ❄" % boss_title
	t_lbl.position = Vector2(0, 89)
	t_lbl.size = Vector2(640, 16)
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_size_override("font_size", 10)
	t_lbl.add_theme_color_override("font_color", accent_color)
	t_lbl.modulate.a = 0.0
	banner.add_child(t_lbl)

	var q_lbl := Label.new()
	q_lbl.text = quote
	q_lbl.position = Vector2(0, 106)
	q_lbl.size = Vector2(640, 20)
	q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_lbl.add_theme_font_size_override("font_size", 12)
	q_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.98))
	q_lbl.modulate.a = 0.0
	banner.add_child(q_lbl)

	var tw: Tween = banner.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if tw.has_method("set_ignore_time_scale"):
		tw.call("set_ignore_time_scale", true)
	tw.set_parallel(true)
	tw.tween_property(top_b, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(bot_b, "position:y", 336.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(strip, "modulate:a", 1.0, 0.16)
	tw.tween_property(t_lbl, "modulate:a", 1.0, 0.18)
	tw.tween_property(q_lbl, "modulate:a", 1.0, 0.18)
	tw.chain().tween_interval(1.15)
	tw.chain().set_parallel(true)
	tw.tween_property(top_b, "position:y", -24.0, 0.22)
	tw.tween_property(bot_b, "position:y", 360.0, 0.22)
	tw.tween_property(strip, "modulate:a", 0.0, 0.20)
	tw.tween_property(t_lbl, "modulate:a", 0.0, 0.20)
	tw.tween_property(q_lbl, "modulate:a", 0.0, 0.20)
	tw.chain().tween_callback(banner.queue_free)
