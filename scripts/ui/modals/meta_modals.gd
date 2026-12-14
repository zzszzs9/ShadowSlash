class_name MetaModals
extends RefCounted

const MODAL_UI = preload("res://scripts/ui/modal_controller.gd")
const LOC = preload("res://scripts/data/loc_data.gd")
const CODEX_DATA = preload("res://scripts/data/codex_data.gd")
const RELIC_DATA = preload("res://scripts/data/relic_data.gd")

static func open_altar_modal(host: Node) -> void:
	var title_modal: Variant = host.get("_title_modal")
	if is_instance_valid(title_modal):
		(title_modal as Control).visible = false
	var old_modal: Variant = host.get("_altar_modal")
	if is_instance_valid(old_modal):
		(old_modal as Control).queue_free()
	var modal := Control.new()
	modal.size = Vector2(640, 360)
	modal.z_index = 100
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	(host.get("hud") as Node).add_child(modal)
	host.set("_altar_modal", modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.03, 0.02, 0.07, 0.94)
	modal.add_child(dim)
	MODAL_UI.create_gothic_panel(modal, Rect2(84, 24, 472, 320), Color(0.45, 0.88, 1.0))

	var title := Label.new()
	title.text = "灵魂祭坛（当前持有灵魂：%d）" % CombatJuice.soul_points
	title.position = Vector2(0, 42)
	title.size = Vector2(640, 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
	modal.add_child(title)

	var items := [
		["hp", "不朽体魄", "每级初始最大生命 +20", CombatJuice.altar_hp_lvl, 5],
		["flame", "余烬未熄", "每级开局自带 +15% 魂焰", CombatJuice.altar_flame_lvl, 4],
		["exec", "嗜魂秘术", "每级斩魂处决额外回血 +4 / 虚血 +6", CombatJuice.altar_exec_lvl, 4],
	]
	var first_enabled_btn: Button = null
	var altar_rows: Array = []
	for i in range(items.size()):
		var it: Array = items[i]
		var cost := CombatJuice.get_altar_cost(it[0])
		var maxed: bool = int(it[3]) >= int(it[4])
		var btn := Button.new()
		btn.position = Vector2(120, 92 + i * 64)
		btn.size = Vector2(400, 54)
		btn.text = "%s (Lv.%d/%d) — %s\n%s" % [
			it[1], it[3], it[4], it[2],
			"已满级" if maxed else ("花费 %d 灵魂升级" % cost)
		]
		btn.clip_text = true
		btn.disabled = maxed or CombatJuice.soul_points < cost
		MODAL_UI.style_gothic_button(btn, Color(0.45, 0.88, 1.0))
		btn.pressed.connect(func():
			if CombatJuice.upgrade_altar(it[0]):
				host.call("_open_altar_modal")
		)
		modal.add_child(btn)
		altar_rows.append([btn])
		if first_enabled_btn == null and not btn.disabled:
			first_enabled_btn = btn

	var mastery_btn := Button.new()
	mastery_btn.text = "✦ " + LOC.t("mastery_btn")
	mastery_btn.position = Vector2(120, 296)
	mastery_btn.size = Vector2(210, 34)
	mastery_btn.clip_text = true
	mastery_btn.pressed.connect(func():
		if is_instance_valid(modal):
			modal.queue_free()
		host.set("_altar_modal", null)
		host.call("_open_mastery_modal")
	)
	MODAL_UI.style_gothic_button(mastery_btn, Color(1.0, 0.82, 0.34))
	modal.add_child(mastery_btn)

	var back := Button.new()
	back.text = "返回标题"
	back.position = Vector2(350, 296)
	back.size = Vector2(170, 34)
	back.clip_text = true
	back.pressed.connect(func():
		if is_instance_valid(modal):
			modal.queue_free()
		host.set("_altar_modal", null)
		host.call("_show_title_screen")
	)
	MODAL_UI.style_gothic_button(back, Color(0.72, 0.78, 0.88))
	modal.add_child(back)
	altar_rows.append([mastery_btn, back])
	MODAL_UI.wire_grid_focus(altar_rows)
	if is_instance_valid(first_enabled_btn):
		first_enabled_btn.grab_focus()
	else:
		mastery_btn.grab_focus()

static func open_mastery_modal(host: Node, focus_wid: String = "") -> void:
	var old_modal: Variant = host.get("_mastery_modal")
	if is_instance_valid(old_modal):
		(old_modal as Control).queue_free()
	var modal := Control.new()
	modal.size = Vector2(640, 360)
	modal.z_index = 100
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	(host.get("hud") as Node).add_child(modal)
	host.set("_mastery_modal", modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.03, 0.02, 0.07, 0.95)
	modal.add_child(dim)
	MODAL_UI.create_gothic_panel(modal, Rect2(14, 10, 612, 344), Color(1.0, 0.82, 0.34))

	var hdr := Label.new()
	hdr.text = "✦ 神兵觉醒 · 武器精通树（持有灵魂：%d）" % CombatJuice.soul_points
	hdr.position = Vector2(0, 16)
	hdr.size = Vector2(640, 24)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	modal.add_child(hdr)

	var sub := Label.new()
	sub.text = "Lv.2 (200 XP)：+8%  |  Lv.3 (600 XP)：+12% + 觉醒被动  |  Lv.4 (1200 XP)：+18% + 终极觉醒"
	sub.position = Vector2(0, 38)
	sub.size = Vector2(640, 16)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 9)
	sub.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	modal.add_child(sub)

	var temper_btns: Array = []
	var target_focus_btn: Button = null
	var visual_rows: Array = [[], [], [], []]
	var total_weapons := WeaponData.WEAPON_ORDER.size()
	for idx in range(total_weapons):
		var wid: String = WeaponData.WEAPON_ORDER[idx]
		var w_info: Dictionary = WeaponData.get_weapon(wid)
		var p_info: Dictionary = WeaponMasteryData.get_passive_info(wid)
		var p4_info: Dictionary = WeaponMasteryData.get_lv4_info(wid)
		var xp := CombatJuice.get_weapon_mastery_xp(wid)
		var lvl := WeaponMasteryData.get_level(xp)
		var nxt := WeaponMasteryData.get_next_threshold(xp)
		var col: Color = w_info.get("color", Color(0.9, 0.8, 0.5))
		var gx := idx % 2
		var gy := idx >> 1
		var is_solo_last := (idx == total_weapons - 1 and gx == 0)
		var card := ColorRect.new()
		card.position = Vector2(175.0 if is_solo_last else float(25 + gx * 300), float(54 + gy * 64))
		card.size = Vector2(290, 58)
		card.color = Color(0.08, 0.06, 0.14, 0.94)
		modal.add_child(card)

		var lbl := Label.new()
		lbl.position = Vector2(8, 4)
		lbl.size = Vector2(184, 50)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.clip_text = true
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_constant_override("line_spacing", 1)
		lbl.add_theme_color_override("font_color", col if lvl >= 4 else (col.lerp(Color.WHITE, 0.25) if lvl >= 3 else Color(0.92, 0.92, 0.96)))
		var xp_str := "MAX" if lvl >= 4 else ("%d/%d XP" % [xp, nxt])
		if lvl >= 3:
			lbl.text = "%s  [Lv.%d · %s]\nLv.4【%s】%s" % [String(w_info.get("name", wid)), lvl, xp_str, String(p4_info.get("title", "")), String(p4_info.get("desc", ""))]
		else:
			lbl.text = "%s  [Lv.%d · %s]\nLv.3【%s】%s" % [String(w_info.get("name", wid)), lvl, xp_str, String(p_info.get("title", "")), String(p_info.get("desc", ""))]
		card.add_child(lbl)

		var tbtn := Button.new()
		tbtn.position = Vector2(196, 11)
		tbtn.size = Vector2(86, 36)
		tbtn.add_theme_font_size_override("font_size", 9)
		var t_need := CombatJuice.get_temper_needed_xp(wid)
		var t_cost := CombatJuice.get_temper_cost(wid)
		tbtn.text = "终极觉醒" if lvl >= 4 else ("淬炼 +%dXP\n(%d 灵魂)" % [t_need, t_cost])
		tbtn.disabled = (lvl >= 4) or (t_cost <= 0) or (CombatJuice.soul_points < t_cost)
		tbtn.pressed.connect(func():
			if CombatJuice.temper_weapon_mastery(wid):
				host.call("_open_mastery_modal", wid)
		)
		MODAL_UI.style_gothic_button(tbtn, col)
		card.add_child(tbtn)
		visual_rows[gy].append(tbtn)
		if not tbtn.disabled:
			temper_btns.append(tbtn)
			if wid == focus_wid:
				target_focus_btn = tbtn

	var back_btn := Button.new()
	back_btn.text = "返回灵魂祭坛"
	back_btn.position = Vector2(240, 314)
	back_btn.size = Vector2(160, 32)
	back_btn.clip_text = true
	back_btn.pressed.connect(func():
		if is_instance_valid(modal):
			modal.queue_free()
		host.set("_mastery_modal", null)
		host.call("_open_altar_modal")
	)
	MODAL_UI.style_gothic_button(back_btn, Color(0.45, 0.88, 1.0))
	modal.add_child(back_btn)

	var m_grid: Array = []
	for vr in visual_rows:
		if not (vr as Array).is_empty():
			m_grid.append(vr)
	m_grid.append([back_btn])
	MODAL_UI.wire_grid_focus(m_grid)
	if is_instance_valid(target_focus_btn):
		target_focus_btn.grab_focus()
	elif not temper_btns.is_empty():
		(temper_btns[0] as Button).grab_focus()
	else:
		back_btn.grab_focus()

static func open_codex_modal(host: Node) -> void:
	var title_modal: Variant = host.get("_title_modal")
	if is_instance_valid(title_modal):
		(title_modal as Control).visible = false
	var old_modal: Variant = host.get("_codex_modal")
	if is_instance_valid(old_modal):
		(old_modal as Control).queue_free()
	var modal := Control.new()
	modal.size = Vector2(640, 360)
	modal.z_index = 100
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	(host.get("hud") as Node).add_child(modal)
	host.set("_codex_modal", modal)

	var bg := ColorRect.new()
	bg.size = Vector2(640, 360)
	bg.color = Color(0.05, 0.03, 0.09, 0.94)
	modal.add_child(bg)
	MODAL_UI.create_gothic_panel(modal, Rect2(22, 10, 596, 344), Color(0.84, 0.72, 0.42))

	var hdr := Label.new()
	hdr.text = "暗黑图鉴 · 成就进度 (%d / %d)  |  累计击杀 %d  |  累计弹反 %d" % [
		CombatJuice.unlocked_achievements.size(), CODEX_DATA.ACHIEVEMENTS.size(),
		CombatJuice.lifetime_kills, CombatJuice.lifetime_parries
	]
	hdr.position = Vector2(36, 20)
	hdr.size = Vector2(568, 22)
	hdr.clip_text = true
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	modal.add_child(hdr)

	var body := RichTextLabel.new()
	host.set("_codex_body", body)
	body.bbcode_enabled = false
	body.position = Vector2(36, 48)
	body.size = Vector2(568, 252)
	body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	body.add_theme_font_size_override("normal_font_size", 11)
	body.add_theme_constant_override("line_separation", 3)
	var lines: Array[String] = []
	for lore in CODEX_DATA.LORE_ENTRIES:
		lines.append(lore)
	lines.append("")
	lines.append("=== 暗黑成就名录 ===")
	for a in CODEX_DATA.ACHIEVEMENTS:
		var got := CombatJuice.unlocked_achievements.has(a["id"])
		lines.append("%s %s — %s" % ["[已解锁]" if got else "[未解锁]", a["name"], a["desc"]])
	body.text = "\n".join(lines)
	modal.add_child(body)

	var hist_btn := Button.new()
	hist_btn.text = "✦ 传世战绩殿堂 (Top 10)"
	hist_btn.position = Vector2(120, 306)
	hist_btn.size = Vector2(204, 32)
	hist_btn.clip_text = true
	hist_btn.pressed.connect(func():
		if is_instance_valid(modal):
			modal.queue_free()
		host.set("_codex_modal", null)
		host.set("_codex_body", null)
		host.call("_open_history_modal")
	)
	MODAL_UI.style_gothic_button(hist_btn, Color(1.0, 0.84, 0.34))
	modal.add_child(hist_btn)

	var close_btn := Button.new()
	close_btn.text = "返回标题"
	close_btn.position = Vector2(340, 306)
	close_btn.size = Vector2(180, 32)
	close_btn.clip_text = true
	close_btn.pressed.connect(func():
		if is_instance_valid(modal):
			modal.queue_free()
		host.set("_codex_modal", null)
		host.set("_codex_body", null)
		host.call("_show_title_screen")
	)
	MODAL_UI.style_gothic_button(close_btn, Color(0.72, 0.78, 0.88))
	modal.add_child(close_btn)
	var codex_hint := Label.new()
	codex_hint.text = "↑/↓ 或滚轮翻页 · [ESC/B] 返回"
	codex_hint.position = Vector2(32, 339)
	codex_hint.size = Vector2(576, 14)
	codex_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	codex_hint.add_theme_font_size_override("font_size", 8)
	codex_hint.add_theme_color_override("font_color", Color(0.64, 0.70, 0.82))
	modal.add_child(codex_hint)
	MODAL_UI.wire_grid_focus([[hist_btn, close_btn]])
	hist_btn.grab_focus()

static func open_history_modal(host: Node) -> void:
	var old_modal: Variant = host.get("_history_modal")
	if is_instance_valid(old_modal):
		(old_modal as Control).queue_free()
	var modal := Control.new()
	modal.size = Vector2(640, 360)
	modal.z_index = 100
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	(host.get("hud") as Node).add_child(modal)
	host.set("_history_modal", modal)

	var bg := ColorRect.new()
	bg.size = Vector2(640, 360)
	bg.color = Color(0.04, 0.02, 0.08, 0.95)
	modal.add_child(bg)
	MODAL_UI.create_gothic_panel(modal, Rect2(22, 10, 596, 344), Color(1.0, 0.84, 0.34))

	var hdr := Label.new()
	hdr.text = "✦ 传世战绩殿堂 · 历代斩魂巅峰录 (Top 10)"
	hdr.position = Vector2(0, 18)
	hdr.size = Vector2(640, 24)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	modal.add_child(hdr)

	var body := RichTextLabel.new()
	body.bbcode_enabled = false
	body.position = Vector2(32, 50)
	body.size = Vector2(576, 250)
	body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	body.add_theme_font_size_override("normal_font_size", 10)
	var entries := RunHistory.load_entries()
	var lines: Array[String] = []
	if entries.is_empty():
		lines.append("尚无传世战绩记录。完成一局冒险或四王连战后，将自动铭刻于此殿堂！")
	else:
		for i in range(entries.size()):
			var rec: Dictionary = entries[i] if entries[i] is Dictionary else {}
			var tag := "★凯旋" if bool(rec.get("victory", false)) else "✕陨落"
			var st_str := String(rec.get("style", "-"))
			if st_str.is_empty():
				st_str = "-"
			lines.append("#%02d [%s] %s | %s | 评级 %s | 击杀 %d | 耗时 %s | Heat %d | 遗物 %d" % [
				i + 1, tag, String(rec.get("mode", "普通")), String(rec.get("weapon", "断魂大剑")), st_str,
				int(rec.get("kills", 0)), RunHistory.format_time(float(rec.get("time_sec", 0.0))),
				int(rec.get("heat", 0)), int(rec.get("relics", 0))
			])
	body.text = "\n".join(lines)
	host.set("_history_body", body)
	modal.add_child(body)

	var back_btn := Button.new()
	back_btn.text = "返回暗黑图鉴"
	back_btn.position = Vector2(240, 306)
	back_btn.size = Vector2(160, 32)
	back_btn.clip_text = true
	back_btn.pressed.connect(func():
		if is_instance_valid(modal):
			modal.queue_free()
		host.set("_history_modal", null)
		host.set("_history_body", null)
		host.call("_open_codex_modal")
	)
	MODAL_UI.style_gothic_button(back_btn, Color(0.84, 0.72, 0.42))
	modal.add_child(back_btn)
	var hist_hint := Label.new()
	hist_hint.text = "↑/↓ 或滚轮翻页 · [ESC/B] 返回"
	hist_hint.position = Vector2(32, 339)
	hist_hint.size = Vector2(576, 14)
	hist_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hist_hint.add_theme_font_size_override("font_size", 8)
	hist_hint.add_theme_color_override("font_color", Color(0.64, 0.70, 0.82))
	modal.add_child(hist_hint)
	MODAL_UI.wire_grid_focus([[back_btn]])
	back_btn.grab_focus()

static func open_heat_modal(host: Node) -> void:
	var old_modal: Variant = host.get("_heat_modal")
	if is_instance_valid(old_modal):
		(old_modal as Control).queue_free()
	var title_modal: Variant = host.get("_title_modal")
	if is_instance_valid(title_modal):
		(title_modal as Control).visible = false
	var modal := Control.new()
	modal.size = Vector2(640, 360)
	modal.z_index = 100
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	(host.get("hud") as Node).add_child(modal)
	host.set("_heat_modal", modal)

	var bg := ColorRect.new()
	bg.size = Vector2(640, 360)
	bg.color = Color(0.05, 0.02, 0.07, 0.95)
	modal.add_child(bg)
	MODAL_UI.create_gothic_panel(modal, Rect2(16, 14, 608, 334), Color(1.0, 0.45, 0.32))

	var title := Label.new()
	title.text = "业火协议 · 模块化终局诅咒契约 (当前 Heat %d | 灵魂 +%d%%)" % [
		SettingsManager.heat_level,
		int(round((SettingsManager.get_heat_soul_mult() - 1.0) * 100.0))
	]
	title.position = Vector2(40, 24)
	title.size = Vector2(560, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(1.0, 0.45, 0.32))
	modal.add_child(title)

	var focus_pid := String(host.get("_heat_focus_pid"))
	var focus_btn: Button = null
	var first_btn: Button = null
	var heat_btns: Array = []
	for i in range(SettingsManager.HEAT_PACTS.size()):
		var p: Dictionary = SettingsManager.HEAT_PACTS[i]
		var pid: String = String(p["id"])
		var active: bool = SettingsManager.has_heat_pact(pid)
		var col := i % 2
		var row := i >> 1
		var btn := Button.new()
		btn.position = Vector2(26 + col * 298, 62 + row * 74)
		btn.size = Vector2(290, 66)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 10)
		btn.text = "%s 【%s】 (+%d业火)\n%s" % [
			"☑" if active else "☐",
			String(p["name"]),
			int(p["heat"]),
			String(p["desc"])
		]
		btn.pressed.connect(func():
			host.set("_heat_focus_pid", pid)
			SettingsManager.toggle_heat_pact(pid)
			CombatJuice.play_sfx("blood_pact" if SettingsManager.has_heat_pact(pid) else "boon_chime", 0.06, -3.0)
			host.call("_open_heat_modal")
		)
		MODAL_UI.style_gothic_button(btn, Color(1.0, 0.42, 0.34) if active else Color(0.76, 0.64, 0.56))
		modal.add_child(btn)
		heat_btns.append(btn)
		if first_btn == null:
			first_btn = btn
		if focus_pid != "" and pid == focus_pid:
			focus_btn = btn

	var close_btn := Button.new()
	close_btn.text = "确认契约并返回标题"
	close_btn.position = Vector2(220, 302)
	close_btn.size = Vector2(200, 34)
	close_btn.clip_text = true
	MODAL_UI.style_gothic_button(close_btn, Color(1.0, 0.56, 0.38))
	close_btn.pressed.connect(func():
		host.set("_heat_focus_pid", "")
		if is_instance_valid(modal):
			modal.queue_free()
		host.set("_heat_modal", null)
		var tm: Variant = host.get("_title_modal")
		if is_instance_valid(tm):
			(tm as Control).queue_free()
		host.set("_title_modal", null)
		host.call("_show_title_screen")
	)
	modal.add_child(close_btn)
	var h_rows: Array = []
	for hi in range(0, heat_btns.size(), 2):
		if hi + 1 < heat_btns.size():
			h_rows.append([heat_btns[hi], heat_btns[hi + 1]])
		else:
			h_rows.append([heat_btns[hi]])
	h_rows.append([close_btn])
	MODAL_UI.wire_grid_focus(h_rows)
	if is_instance_valid(focus_btn):
		focus_btn.grab_focus()
	elif is_instance_valid(first_btn):
		first_btn.grab_focus()
	else:
		close_btn.grab_focus()

static func open_receipt_modal(host: Node, victory: bool, rank_str: String, earned: int, elapsed: float) -> void:
	var hud_n: Node = host.get("hud") as Node
	if not is_instance_valid(hud_n):
		return
	var existing: Variant = host.get("_receipt_modal")
	if is_instance_valid(existing):
		return
	var modal := Control.new()
	modal.name = "PawnshopReceiptModal"
	modal.size = Vector2(640, 360)
	modal.z_index = 120
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	hud_n.add_child(modal)
	host.set("_receipt_modal", modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.03, 0.01, 0.05, 0.88)
	modal.add_child(dim)
	var accent := Color(1.0, 0.82, 0.36) if victory else Color(0.95, 0.32, 0.42)
	MODAL_UI.create_gothic_panel(modal, Rect2(86, 20, 468, 320), accent)

	var header := Label.new()
	header.text = "✦ 暗渊典当行 · 焦黑当票 ✦"
	header.position = Vector2(102, 32)
	header.size = Vector2(436, 22)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", accent)
	modal.add_child(header)

	var stamp := Label.new()
	stamp.text = "【已赎回 · 斩渊凯旋】" if victory else "【绝当没收 · 魂归暗渊】"
	stamp.position = Vector2(102, 54)
	stamp.size = Vector2(436, 18)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.add_theme_font_size_override("font_size", 11)
	stamp.add_theme_color_override("font_color", Color(0.45, 0.94, 1.0) if victory else Color(1.0, 0.42, 0.48))
	modal.add_child(stamp)

	var p_node: Variant = host.get("player")
	var w_name := "断魂大剑"
	var relic_names: Array[String] = []
	var boon_cnt := 0
	if is_instance_valid(p_node):
		w_name = String(p_node.current_weapon.get("name", "断魂大剑"))
		boon_cnt = p_node.boons.size()
		for rid in p_node.relics.keys():
			var rd: Dictionary = RELIC_DATA.get_relic(String(rid))
			relic_names.append(String(rd.get("name", rid)))
	var c_counts: Dictionary = {}
	var c_order: Array[String] = []
	for cn in CombatJuice.run_pawn_contracts:
		if not c_counts.has(cn):
			c_counts[cn] = 0
			c_order.append(cn)
		c_counts[cn] = int(c_counts[cn]) + 1
	var c_fmt: Array[String] = []
	for cn in c_order:
		var cnt := int(c_counts[cn])
		c_fmt.append("%s ×%d" % [cn, cnt] if cnt > 1 else cn)
	var contract_str := " / ".join(c_fmt) if c_fmt.size() > 0 else "清白之身（未签当铺血契）"
	var relic_str := " / ".join(relic_names) if relic_names.size() > 0 else "无"
	var style_peak := CombatJuice.style_rank.get_peak_letter()
	var receipt_lines: Array[String] = [
		"【暗影斩魂 v40.6.0 · 焦黑当票】",
		"结局：%s  |  评级：%s  |  峰值风格：%s" % [("凯旋" if victory else "陨落"), rank_str, style_peak],
		"主手神兵：%s  |  业火 Heat %d  |  耗时：%.1fs" % [w_name, SettingsManager.heat_level, elapsed],
		"战绩：击杀 %d · 处决 %d · 拼刀 %d · 最高连击 %d" % [CombatJuice.kill_count, CombatJuice.execute_count, CombatJuice.parry_count, CombatJuice.max_combo],
		"连携：双刃同调 %d · 黑闪处决链 %d · 圣杯 %d · 魂印 %d" % [CombatJuice.run_dual_harmony_count, CombatJuice.run_exec_chain_count, CombatJuice.run_chalice_uses, boon_cnt],
		"典当契约：%s" % contract_str,
		"随身遗物(%d)：%s" % [relic_names.size(), relic_str],
		"结算灵魂：+%d（总计 %d）" % [earned, CombatJuice.soul_points]
	]
	var receipt_txt := "\n".join(receipt_lines)

	var body := RichTextLabel.new()
	body.bbcode_enabled = false
	body.position = Vector2(106, 78)
	body.size = Vector2(428, 204)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("normal_font_size", 11)
	body.add_theme_color_override("default_color", Color(0.94, 0.90, 0.82))
	body.text = "\n".join(receipt_lines.slice(1))
	modal.add_child(body)
	host.set("_receipt_body", body)

	var copy_btn := Button.new()
	copy_btn.text = "📋 复制焦黑当票文本"
	copy_btn.position = Vector2(114, 292)
	copy_btn.size = Vector2(204, 34)
	copy_btn.clip_text = true
	copy_btn.add_theme_font_size_override("font_size", 11)
	MODAL_UI.style_gothic_button(copy_btn, Color(0.45, 0.92, 1.0))
	copy_btn.pressed.connect(func():
		if OS.has_feature("web"):
			copy_btn.text = "Web 端请直接截图留念"
		else:
			DisplayServer.clipboard_set(receipt_txt)
			copy_btn.text = "✓ 已复制焦黑当票!"
		CombatJuice.play_sfx("boon_chime", 0.05, -2.0)
	)
	modal.add_child(copy_btn)

	var close_r := Button.new()
	close_r.text = "收起当票"
	close_r.position = Vector2(332, 292)
	close_r.size = Vector2(194, 34)
	close_r.clip_text = true
	close_r.add_theme_font_size_override("font_size", 11)
	MODAL_UI.style_gothic_button(close_r, accent)
	close_r.pressed.connect(func():
		if is_instance_valid(modal):
			modal.queue_free()
		host.set("_receipt_modal", null)
		host.set("_receipt_body", null)
		var em: Variant = host.get("_end_modal")
		if is_instance_valid(em):
			var fb: Variant = host.call("_find_first_focusable_button", em)
			if is_instance_valid(fb):
				(fb as Button).grab_focus()
	)
	modal.add_child(close_r)
	MODAL_UI.wire_grid_focus([[copy_btn, close_r]])
	copy_btn.grab_focus()
