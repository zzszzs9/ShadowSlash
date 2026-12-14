class_name EndModal
extends RefCounted
## 结算弹窗与无尽轮回衔接模块（从 main.gd 抽离）。

const MODAL_UI := preload("res://scripts/ui/modal_controller.gd")
const LOC := preload("res://scripts/data/loc_data.gd")
const XMAS_EVENT := preload("res://scripts/data/xmas_event_data.gd")
const CODEX_DATA := preload("res://scripts/data/codex_data.gd")

static func show(m: Node, victory: bool) -> void:
	m._victory_delay_timer = -1.0
	SettingsManager.stop_gamepad_vibration()
	if is_instance_valid(m._end_modal):
		return
	m._clear_portals()
	m._cursed_trial_active = false
	m._cursed_trial_timer = 0.0
	CombatJuice.mirror_gambit_active = false
	m._clear_blood_moon_event(false)
	for m_ref in [m._pause_modal, m._boon_modal, m._forge_modal, m._pawnshop_modal, m._relic_modal, m._xmas_gift_modal, m._settings_modal, m._rebind_modal]:
		if is_instance_valid(m_ref):
			m_ref.visible = false
			m_ref.queue_free()
	m._pause_modal = null
	m._pause_build_body = null
	m._boon_modal = null
	m._forge_modal = null
	m._pawnshop_modal = null
	m._relic_modal = null
	m._settings_modal = null
	m._rebind_modal = null
	m._listening_action = ""
	m._listening_btn = null
	CombatJuice.set_boss_phase2_music(false)
	CombatJuice.set_combat_bgm_intensity(false)
	CombatJuice.cancel_hitstop()
	m.get_tree().paused = true

	var in_boss_rush: bool = bool(m._in_boss_rush)
	var in_secret_act4: bool = bool(m._in_secret_act4)
	var in_dojo_mode: bool = bool(m._in_dojo_mode)
	var endless_loop: int = int(m._endless_loop)
	var p: Player = m.player

	if victory:
		if SettingsManager.has_heat_pact("bitter_winter"):
			CombatJuice.unlock_achievement("zero_thaw")
		if bool(m._xmas_gift_opened_this_run):
			CombatJuice.unlock_achievement("crimson_eve")
		if not in_boss_rush:
			m._unlock_act3_clear_achievements()
		if in_secret_act4:
			CombatJuice.bonus_souls += 60
	if victory and not in_secret_act4 and not in_boss_rush:
		m._act3_souls_paid = true
	var earned: int = CombatJuice.award_run_souls(victory)
	var elapsed: float = CombatJuice.get_run_seconds()
	if not in_dojo_mode and not bool(m._run_history_recorded):
		m._run_history_recorded = true
		var mode_lbl: String = "Boss Rush" if in_boss_rush else ("真结局" if in_secret_act4 else (("无尽 L%d" % endless_loop) if endless_loop > 1 else "普通冒险"))
		var w_nm: String = String(p.current_weapon.get("name", "断魂大剑")) if is_instance_valid(p) else "断魂大剑"
		var r_cnt: int = p.relics.size() if is_instance_valid(p) else 0
		var b_cnt: int = p.boons.size() if is_instance_valid(p) else 0
		RunHistory.record_run({
			"date": Time.get_datetime_string_from_system(),
			"mode": mode_lbl,
			"victory": victory,
			"loop": endless_loop,
			"weapon": w_nm,
			"kills": CombatJuice.kill_count,
			"time_sec": elapsed,
			"heat": SettingsManager.heat_level,
			"relics": r_cnt,
			"boons": b_cnt,
			"style": CombatJuice.style_rank.get_peak_letter(),
		})
	var act3_ghost: Dictionary = m._act3_ghost_result
	if in_secret_act4 and not act3_ghost.is_empty():
		CombatJuice.run_ghost_has_best = bool(act3_ghost.get("has_best", false))
		CombatJuice.run_ghost_is_pb = bool(act3_ghost.get("is_pb", false))
		CombatJuice.run_ghost_delta = float(act3_ghost.get("delta", 0.0))
	elif is_instance_valid(m._ghost_runner):
		var gres: Dictionary = m._ghost_runner.finish_run(victory and not in_boss_rush and not in_secret_act4 and endless_loop == 1, elapsed)
		CombatJuice.run_ghost_has_best = bool(gres.get("has_best", false))
		CombatJuice.run_ghost_is_pb = bool(gres.get("is_pb", false))
		CombatJuice.run_ghost_delta = float(gres.get("delta", 0.0))
	if is_instance_valid(m._ghost_split_label):
		m._ghost_split_label.visible = false
	var rank_str: String = String(m._compute_rank(victory))

	var modal := Control.new()
	modal.size = Vector2(640, 360)
	modal.z_index = 100
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	m._end_modal = modal
	var hud_node: CanvasLayer = m.hud
	hud_node.add_child(modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.04, 0.02, 0.06, 0.82)
	modal.add_child(dim)
	MODAL_UI.create_gothic_panel(modal, Rect2(56, 22, 528, 316), Color(1.0, 0.84, 0.34) if victory else Color(0.92, 0.30, 0.38))
	var stamp_bg := Panel.new()
	stamp_bg.name = "XmasStamp"
	stamp_bg.position = Vector2(462, 58)
	stamp_bg.size = Vector2(106, 24)
	stamp_bg.rotation = -0.10 if victory else 0.08
	var stamp_sb := StyleBoxFlat.new()
	stamp_sb.bg_color = Color(0.14, 0.34, 0.22, 0.92) if victory else Color(0.46, 0.10, 0.16, 0.92)
	stamp_sb.border_color = Color(1.0, 0.86, 0.38, 0.95) if victory else Color(0.76, 0.90, 1.0, 0.90)
	stamp_sb.set_border_width_all(1)
	stamp_sb.set_corner_radius_all(2)
	stamp_bg.add_theme_stylebox_override("panel", stamp_sb)
	modal.add_child(stamp_bg)
	var stamp_lbl := Label.new()
	stamp_lbl.text = "★ NICE · 好孩子" if victory else "❄ NAUGHTY · 顽劣"
	stamp_lbl.size = Vector2(106, 22)
	stamp_lbl.position = Vector2(0, 2)
	stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp_lbl.add_theme_font_size_override("font_size", 9)
	stamp_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62) if victory else Color(0.88, 0.95, 1.0))
	stamp_bg.add_child(stamp_lbl)

	var rooms_arr: Array = m.ROOMS
	var br_idx: int = int(m._boss_rush_idx)
	var cur_room: int = int(m._current_room)
	var death_room_name: String = String(ChapterData.BOSS_RUSH_ROOMS[clampi(br_idx, 0, ChapterData.BOSS_RUSH_ROOMS.size() - 1)]["name"]) if in_boss_rush else (String(ChapterData.SECRET_ACT4_ROOM["name"]) if in_secret_act4 else String(rooms_arr[clampi(cur_room, 0, rooms_arr.size() - 1)]["name"]))
	var title := Label.new()
	title.text = (XMAS_EVENT.BOSS_RUSH_TITLE + " · 通关！" if in_boss_rush else (LOC.t("true_victory") if in_secret_act4 else LOC.t("act3_victory"))) if victory else ("%s — %s" % [LOC.t("defeat_title"), death_room_name])
	title.position = Vector2(68, 36)
	title.size = Vector2(504, 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if victory else Color(0.95, 0.32, 0.38))
	modal.add_child(title)

	var rank_lbl := Label.new()
	rank_lbl.text = LOC.tf("end_rank_fmt", [rank_str])
	rank_lbl.position = Vector2(68, 68)
	rank_lbl.size = Vector2(504, 22)
	rank_lbl.clip_text = true
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_lbl.add_theme_font_size_override("font_size", 15)
	rank_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
	modal.add_child(rank_lbl)

	if victory:
		var ep_txt: String = "双王陨落于血月审讯庭，你的斩魂之名响彻深渊。" if in_boss_rush else ("%s  %s" % [String(ChapterData.ENDING_EPILOGUES.get("true_main" if in_secret_act4 else "normal_main", "")), String(ChapterData.ENDING_EPILOGUES.get("true_sub" if in_secret_act4 else "normal_sub", ""))])
		var ep_lbl := Label.new()
		ep_lbl.text = ep_txt
		ep_lbl.position = Vector2(68, 90)
		ep_lbl.size = Vector2(504, 18)
		ep_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ep_lbl.clip_text = true
		ep_lbl.add_theme_font_size_override("font_size", 10)
		ep_lbl.add_theme_color_override("font_color", Color(0.96, 0.86, 0.62) if in_secret_act4 else Color(0.84, 0.76, 0.92))
		modal.add_child(ep_lbl)

	var ghost_line: String = ""
	if victory and not in_boss_rush and endless_loop == 1 and (not in_secret_act4 or not act3_ghost.is_empty()):
		var g_prefix: String = "三幕幽灵竞速" if in_secret_act4 else "幽灵竞速"
		if CombatJuice.run_ghost_is_pb:
			ghost_line = ("✦ %s：刷新个人最佳！(快 %.1fs)" % [g_prefix, absf(CombatJuice.run_ghost_delta)]) if CombatJuice.run_ghost_has_best else ("✦ %s：首份本地纪录已存档！" % g_prefix)
		elif CombatJuice.run_ghost_has_best:
			ghost_line = "%s：距个人最佳 +%.1fs" % [g_prefix, maxf(0.0, CombatJuice.run_ghost_delta)]
	var ach_line: String = ""
	if CombatJuice.run_newly_unlocked_achs.size() > 0:
		var ach_name_map: Dictionary = {}
		for a_entry in CODEX_DATA.ACHIEVEMENTS:
			ach_name_map[String(a_entry.get("id", ""))] = String(a_entry.get("name", ""))
		var ach_names: Array[String] = []
		for aid in CombatJuice.run_newly_unlocked_achs:
			ach_names.append(String(ach_name_map.get(aid, aid)))
		ach_line = "🏆 本局解锁成就：" + " / ".join(ach_names)
	var p_relic_cnt: int = p.relics.size() if is_instance_valid(p) else 0
	var stats_lines: Array[String] = [
		"耗时：%.1fs   击杀：%d   最高连击：%d   灵魂：+%d (总%d)" % [elapsed, CombatJuice.kill_count, CombatJuice.max_combo, earned, CombatJuice.soul_points],
		"处决：%d   弹反：%d   双刃同调：%d   处决链：%d   圣杯：%d   遗物：%d" % [CombatJuice.execute_count, CombatJuice.parry_count, CombatJuice.run_dual_harmony_count, CombatJuice.run_exec_chain_count, CombatJuice.run_chalice_uses, p_relic_cnt],
	]
	if not ghost_line.is_empty():
		stats_lines.append(ghost_line)
	if not ach_line.is_empty():
		stats_lines.append(ach_line)
	var stats := Label.new()
	stats.text = "\n".join(stats_lines)
	stats.position = Vector2(68, 110)
	stats.size = Vector2(504, 62)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.clip_text = true
	stats.add_theme_font_size_override("font_size", 9 if stats_lines.size() >= 4 else 10)
	stats.add_theme_color_override("font_color", Color(0.90, 0.92, 0.98))
	modal.add_child(stats)

	var act4_btn: Button = null
	var loop_btn: Button = null
	var mem_shards: int = int(m._memory_shards)
	if victory and not in_secret_act4 and not in_boss_rush:
		if mem_shards >= 3:
			act4_btn = Button.new()
			act4_btn.text = LOC.t("secret_act4")
			act4_btn.position = Vector2(140, 174)
			act4_btn.size = Vector2(360, 32)
			act4_btn.clip_text = true
			act4_btn.add_theme_font_size_override("font_size", 11)
			MODAL_UI.style_gothic_button(act4_btn, Color(0.45, 0.92, 1.0))
			act4_btn.pressed.connect(m._start_secret_act4)
			modal.add_child(act4_btn)
		else:
			var clue_lbl := Label.new()
			clue_lbl.text = "✦ 记忆残片 %d/3 · 在三幕【青门】记忆裂隙集齐三枚残片可开启真结局" % mem_shards
			clue_lbl.position = Vector2(60, 178)
			clue_lbl.size = Vector2(520, 22)
			clue_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			clue_lbl.add_theme_font_size_override("font_size", 11)
			clue_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
			modal.add_child(clue_lbl)

	if victory and not in_boss_rush:
		loop_btn = Button.new()
		var next_loop: int = endless_loop + 1
		var next_law: Dictionary = ChapterData.ENDLESS_LAWS.get(mini(next_loop, 5), {})
		var next_law_nm: String = String(next_law.get("name", "永夜深渊"))
		var next_soul_pct: int = int(round((float(next_law.get("soul_mult", 1.25)) - 1.0) * 100.0))
		loop_btn.text = "无尽轮回 Loop %d · %s（敌血+35%%/伤+10%% · 魂+%d%%）" % [next_loop, next_law_nm, next_soul_pct]
		loop_btn.position = Vector2(120, 214)
		loop_btn.size = Vector2(400, 36)
		loop_btn.clip_text = true
		loop_btn.add_theme_font_size_override("font_size", 11)
		MODAL_UI.style_gothic_button(loop_btn, Color(1.0, 0.82, 0.34))
		loop_btn.pressed.connect(func():
			_start_endless_next_loop(m)
		)
		modal.add_child(loop_btn)

	var receipt_btn := Button.new()
	receipt_btn.text = LOC.t("end_receipt_btn")
	receipt_btn.position = Vector2(114, 260 if victory else 206)
	receipt_btn.size = Vector2(194, 38)
	receipt_btn.clip_text = true
	MODAL_UI.style_gothic_button(receipt_btn, Color(0.88, 0.56, 1.0))
	receipt_btn.pressed.connect(func(): MetaModals.open_receipt_modal(m, victory, rank_str, earned, elapsed))
	modal.add_child(receipt_btn)

	var retry := Button.new()
	retry.text = LOC.t("back_title")
	retry.position = Vector2(326, 260 if victory else 206)
	retry.size = Vector2(198, 38)
	retry.clip_text = true
	retry.add_theme_font_size_override("font_size", 10)
	MODAL_UI.style_gothic_button(retry, Color(1.0, 0.84, 0.34) if victory else Color(0.92, 0.30, 0.38))
	retry.pressed.connect(m._safe_reload_scene)
	modal.add_child(retry)

	var end_rows: Array = []
	if is_instance_valid(act4_btn):
		end_rows.append([act4_btn])
	if is_instance_valid(loop_btn):
		end_rows.append([loop_btn])
	end_rows.append([receipt_btn, retry])
	MODAL_UI.wire_grid_focus(end_rows)
	if is_instance_valid(act4_btn):
		act4_btn.grab_focus()
	elif is_instance_valid(loop_btn):
		loop_btn.grab_focus()
	else:
		retry.grab_focus()

static func _start_endless_next_loop(m: Node) -> void:
	if bool(m._reloading_scene):
		return
	var p: Player = m.player
	m._in_boss_rush = false
	m._boss_rush_idx = 0
	m._in_secret_act4 = false
	m._act3_souls_paid = false
	m._act3_ghost_result = {}
	m._next_void_altar_asura_boost = false
	m._void_altar_asura_hp_boost = false
	m._run_history_recorded = false
	m._memory_shards = 0
	m._shard_collected_acts.clear()
	m._in_pawnshop_room = false
	m._pawnshop_traded = false
	m._blood_moon_deals = 0
	m._pawn_awaken_count = 0
	m._pawnshop_debt_owed = false
	m._pawnshop_heist_used = false
	m._debt_collector_room_active = false
	m._active_route_mod = "normal"
	m._in_forge_room = false
	m._forge_used = false
	for proj in m.get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()
	var new_loop: int = int(m._endless_loop) + 1
	m._endless_loop = new_loop
	CombatJuice.endless_loop = new_loop
	CombatJuice.mirror_walls_active = (new_loop >= 3)
	CombatJuice.roll_endless_affixes(new_loop)
	CombatJuice.reset_payout_counters()
	CombatJuice.unlock_achievement("endless_loop")
	if new_loop >= 3:
		CombatJuice.unlock_achievement("abyss_ascendant")
	CombatJuice.bonus_souls += 25
	m._active_boss = null
	m._next_route_mod = "normal"
	m._pending_boon_picks = 0
	m._boon_reroll_count = 0
	m._boon_miss_streak = 0
	m._victory_delay_timer = -1.0
	p.reset_for_new_loop()
	if is_instance_valid(m._receipt_modal):
		m._receipt_modal.queue_free()
		m._receipt_modal = null
		m._receipt_body = null
	if is_instance_valid(m._end_modal):
		m._end_modal.queue_free()
		m._end_modal = null
	if SettingsManager.challenge_trial == "one_hp_asura" and not bool(m._in_dojo_mode):
		p.soul_aegis_charges = maxi(p.soul_aegis_charges, 1)
		p.soul_flame = 100.0
		p._flame_decay_delay = 3.5
		p._emit_stats()
	else:
		p.heal(int(round(float(p.max_hp) * 0.50)))
	m.get_tree().paused = false
	m._start_room(0)
	var af_names: Array[String] = []
	for aid in CombatJuice.active_endless_affixes:
		af_names.append(String(AffixData.get_affix(aid).get("name", aid)))
	var af_str: String = (" · 词缀[" + "/".join(af_names) + "]") if not af_names.is_empty() else ""
	CombatJuice.spawn_callout(Vector2(170, 118), "深渊无尽轮回 · Loop %d%s" % [new_loop, af_str], Color(1.0, 0.84, 0.28), m.effects_layer)
