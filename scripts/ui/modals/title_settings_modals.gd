class_name TitleSettingsModals
extends RefCounted
## 标题画面、系统设置弹窗与自定义键位弹窗控制器（从 main.gd 抽离）。

const MODAL_UI := preload("res://scripts/ui/modal_controller.gd")
const LOC := preload("res://scripts/data/loc_data.gd")
const PROP_SNOW_FLAKE := preload("res://assets/sprites/xmas/prop_snow_flake.png")
const SKIN_DATA := preload("res://scripts/data/skin_data.gd")
const CODEX_DATA := preload("res://scripts/data/codex_data.gd")

static func show_title_screen(m: Node, version_tag: String) -> void:
	CombatJuice.in_title_screen = true
	CombatJuice.cancel_hitstop()
	m.get_tree().paused = true
	m._in_dojo_mode = false
	CombatJuice.in_dojo_mode = false
	m._dojo_all_relics = false
	m._cursed_trial_active = false
	m._cursed_trial_timer = 0.0
	CombatJuice.mirror_gambit_active = false
	CombatJuice.pawn_vision_active = false
	CombatJuice.pawn_time_active = false
	CombatJuice.run_pawn_contracts.clear()
	CombatJuice._last_vig_mode = -1
	var p: Player = m.player
	if is_instance_valid(p):
		p.pawn_crit_mult_bonus = 0.0
	if is_instance_valid(m._dojo_hud_label):
		m._dojo_hud_label.queue_free()
		m._dojo_hud_label = null
	if is_instance_valid(m._mastery_modal):
		m._mastery_modal.queue_free()
		m._mastery_modal = null
	if is_instance_valid(m._history_modal):
		m._history_modal.queue_free()
		m._history_modal = null
	if is_instance_valid(m._combat_hud_root):
		m._combat_hud_root.visible = false
	if is_instance_valid(m._title_modal):
		m._title_modal.queue_free()

	var modal := Control.new()
	modal.size = Vector2(640, 360)
	modal.z_index = 100
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	m._title_modal = modal
	var hud_node: CanvasLayer = m.hud
	hud_node.add_child(modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.03, 0.02, 0.07, 0.56)
	modal.add_child(dim)
	MODAL_UI.create_gothic_panel(modal, Rect2(84, 24, 472, 314), Color(0.92, 0.74, 0.34))
	for snow_cfg in [{"name": "TitleSnowFar", "amt": 24, "spd": 26.0, "scl": 0.7, "a": 0.45}, {"name": "TitleSnowNear", "amt": 18, "spd": 52.0, "scl": 1.2, "a": 0.78}]:
		var ts := CPUParticles2D.new()
		ts.name = String(snow_cfg["name"])
		ts.texture = PROP_SNOW_FLAKE
		ts.position = Vector2(320, -10)
		ts.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		ts.emission_rect_extents = Vector2(340, 8)
		ts.direction = Vector2(-0.22, 1.0)
		ts.spread = 15.0
		ts.gravity = Vector2(-4.0, 18.0)
		ts.initial_velocity_min = float(snow_cfg["spd"]) * 0.7
		ts.initial_velocity_max = float(snow_cfg["spd"])
		ts.lifetime = 8.0
		ts.preprocess = 3.5
		ts.amount = maxi(6, int(snow_cfg["amt"]) / (3 if SettingsManager.reduced_screen_fx else 1))
		ts.scale_amount_min = float(snow_cfg["scl"])
		ts.scale_amount_max = float(snow_cfg["scl"]) * 1.25
		ts.color = Color(0.90, 0.96, 1.0, float(snow_cfg["a"]))
		ts.process_mode = Node.PROCESS_MODE_ALWAYS
		modal.add_child(ts)

	var sub := Label.new()
	sub.text = version_tag
	sub.position = Vector2(84, 32)
	sub.size = Vector2(472, 16)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.clip_text = true
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", Color(0.92, 0.30, 0.40))
	modal.add_child(sub)

	var title := Label.new()
	title.text = "❄ 暗 影 斩 魂 · 永夜降诞祭 ❄"
	title.position = Vector2(84, 48)
	title.size = Vector2(472, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	title.add_theme_color_override("font_outline_color", Color(0.12, 0.02, 0.05))
	title.add_theme_constant_override("outline_size", 4)
	modal.add_child(title)

	var tagline := Label.new()
	tagline.text = LOC.t("tagline")
	tagline.position = Vector2(84, 86)
	tagline.size = Vector2(472, 18)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.clip_text = true
	tagline.add_theme_font_size_override("font_size", 12)
	tagline.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	modal.add_child(tagline)

	var weapon_btn := Button.new()
	weapon_btn.position = Vector2(104, 112)
	weapon_btn.size = Vector2(432, 26)
	var _refresh_weapon_btn := func() -> void:
		var wid: String = SettingsManager.starting_weapon
		var winfo: Dictionary = WeaponData.get_weapon(wid)
		var widx: int = SettingsManager.get_starting_weapon_index()
		var wxp: int = CombatJuice.get_weapon_mastery_xp(wid)
		var wlvl: int = WeaponMasteryData.get_level(wxp)
		var wcol: Color = winfo["color"]
		var sw_hint: String = "[A]切换" if SettingsManager.using_gamepad else "点击切换"
		weapon_btn.text = "✦ 初始神兵: 【%s】 精通 Lv.%d (%d/%d)  ·  %s" % [String(winfo["name"]), wlvl, widx + 1, WeaponData.WEAPON_ORDER.size(), sw_hint]
		MODAL_UI.style_gothic_button(weapon_btn, wcol)
	_refresh_weapon_btn.call()
	if is_instance_valid(p) and p.has_method("set_weapon_by_index"):
		p.call("set_weapon_by_index", SettingsManager.get_starting_weapon_index(), true)
	weapon_btn.pressed.connect(func():
		SettingsManager.cycle_starting_weapon()
		_refresh_weapon_btn.call()
		CombatJuice.play_sfx("anvil_clang", 0.08, -5.0, false)
		if is_instance_valid(p) and p.has_method("set_weapon_by_index"):
			p.call("set_weapon_by_index", SettingsManager.get_starting_weapon_index(), true)
	)
	modal.add_child(weapon_btn)

	var start_btn := Button.new()
	start_btn.text = LOC.t("start_run")
	start_btn.position = Vector2(104, 146)
	start_btn.size = Vector2(210, 38)
	start_btn.pressed.connect(m._begin_run)
	modal.add_child(start_btn)

	var rush_btn := Button.new()
	rush_btn.text = "✦ " + LOC.t("boss_rush_btn")
	rush_btn.position = Vector2(326, 146)
	rush_btn.size = Vector2(210, 38)
	rush_btn.pressed.connect(m._begin_boss_rush)
	modal.add_child(rush_btn)

	var altar_btn := Button.new()
	altar_btn.text = "%s (%d)" % [LOC.t("soul_altar"), CombatJuice.soul_points]
	altar_btn.position = Vector2(104, 192)
	altar_btn.size = Vector2(210, 34)
	altar_btn.pressed.connect(m._open_altar_modal)
	modal.add_child(altar_btn)

	var seed_btn := Button.new()
	seed_btn.text = SettingsManager.get_seed_label()
	seed_btn.position = Vector2(326, 192)
	seed_btn.size = Vector2(210, 34)
	seed_btn.pressed.connect(func():
		SettingsManager.cycle_run_seed()
		seed_btn.text = SettingsManager.get_seed_label()
	)
	modal.add_child(seed_btn)

	var settings_btn := Button.new()
	settings_btn.text = LOC.t("settings")
	settings_btn.position = Vector2(104, 234)
	settings_btn.size = Vector2(210, 32)
	settings_btn.pressed.connect(func(): m._open_settings_modal("title"))
	modal.add_child(settings_btn)

	var skin_btn := Button.new()
	var cur_sk: Dictionary = SKIN_DATA.get_skin(SettingsManager.selected_skin)
	skin_btn.text = "%s%s" % [LOC.t("skin_prefix"), String(cur_sk["name"])]
	skin_btn.position = Vector2(326, 234)
	skin_btn.size = Vector2(210, 32)
	skin_btn.pressed.connect(func():
		var nxt: String = SKIN_DATA.get_next_skin_id(SettingsManager.selected_skin)
		SettingsManager.set_selected_skin(nxt)
		var nsk: Dictionary = SKIN_DATA.get_skin(nxt)
		skin_btn.text = "%s%s" % [LOC.t("skin_prefix"), String(nsk["name"])]
		CombatJuice.play_sfx("boon_chime", 0.08, -3.0)
		CombatJuice.spawn_callout(p.global_position + Vector2(0, -24), "已切换皮肤【%s】· %s" % [String(nsk["name"]), String(nsk.get("subtitle", ""))], nsk["accent"], m.effects_layer)
	)
	modal.add_child(skin_btn)

	var guide := Label.new()
	guide.text = LOC.t("guide_footer")
	var codex_btn := Button.new()
	codex_btn.text = "%s (%d/%d)" % [LOC.t("codex"), CombatJuice.unlocked_achievements.size(), CODEX_DATA.ACHIEVEMENTS.size()]
	codex_btn.position = Vector2(104, 274)
	codex_btn.size = Vector2(210, 28)
	codex_btn.pressed.connect(m._open_codex_modal)
	modal.add_child(codex_btn)

	var heat_btn := Button.new()
	heat_btn.text = "业火契约: Heat %d (+%d%%魂)" % [SettingsManager.heat_level, int(round((SettingsManager.get_heat_soul_mult() - 1.0) * 100.0))]
	heat_btn.position = Vector2(326, 274)
	heat_btn.size = Vector2(210, 28)
	heat_btn.pressed.connect(m._open_heat_modal)
	modal.add_child(heat_btn)

	for t_btn in [weapon_btn, start_btn, rush_btn, altar_btn, seed_btn, settings_btn, skin_btn, codex_btn, heat_btn]:
		t_btn.clip_text = true
	MODAL_UI.style_gothic_button(start_btn, Color(1.0, 0.82, 0.34))
	MODAL_UI.style_gothic_button(rush_btn, Color(1.0, 0.36, 0.48))
	MODAL_UI.style_gothic_button(altar_btn, Color(0.45, 0.88, 1.0))
	MODAL_UI.style_gothic_button(seed_btn, Color(0.62, 0.94, 0.72))
	MODAL_UI.style_gothic_button(settings_btn, Color(0.76, 0.78, 0.88))
	MODAL_UI.style_gothic_button(skin_btn, Color(0.94, 0.58, 0.78))
	MODAL_UI.style_gothic_button(codex_btn, Color(0.84, 0.72, 0.42))
	MODAL_UI.style_gothic_button(heat_btn, Color(1.0, 0.40, 0.46))

	var trial_btn := Button.new()
	trial_btn.text = SettingsManager.get_trial_label()
	trial_btn.position = Vector2(104, 306)
	trial_btn.size = Vector2(210, 24)
	trial_btn.clip_text = true
	trial_btn.pressed.connect(func():
		SettingsManager.cycle_challenge_trial()
		trial_btn.text = SettingsManager.get_trial_label()
		CombatJuice.play_sfx("ui_click", 0.05, -4.0)
		CombatJuice.spawn_callout(p.global_position + Vector2(-40, -28), "%s · %s" % [SettingsManager.get_trial_label(), SettingsManager.get_trial_desc()], Color(1.0, 0.68, 0.34), m.effects_layer)
	)
	MODAL_UI.style_gothic_button(trial_btn, Color(0.96, 0.56, 0.28))
	modal.add_child(trial_btn)

	var dojo_btn := Button.new()
	dojo_btn.text = "⚔ " + LOC.t("dojo_btn")
	dojo_btn.position = Vector2(326, 306)
	dojo_btn.size = Vector2(210, 24)
	dojo_btn.clip_text = true
	dojo_btn.pressed.connect(m._begin_dojo_mode)
	MODAL_UI.style_gothic_button(dojo_btn, Color(0.38, 0.94, 0.72))
	modal.add_child(dojo_btn)

	MODAL_UI.wire_grid_focus([
		[weapon_btn],
		[start_btn, rush_btn],
		[altar_btn, seed_btn],
		[settings_btn, skin_btn],
		[codex_btn, heat_btn],
		[trial_btn, dojo_btn],
	])
	m._title_guide_label = guide
	guide.position = Vector2(20, 342)
	guide.size = Vector2(600, 16)
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.text = LOC.t("guide_footer_pad") if SettingsManager.using_gamepad else LOC.t("guide_footer")
	guide.add_theme_font_size_override("font_size", 10)
	guide.add_theme_color_override("font_color", Color(0.72, 0.76, 0.86))
	modal.add_child(guide)

	start_btn.grab_focus()

static func open_settings_modal(m: Node, return_to: String, focus_lang: bool = false) -> void:
	m._listening_return_to = return_to
	if is_instance_valid(m._settings_modal):
		m._settings_modal.queue_free()
	if return_to == "pause" and is_instance_valid(m._pause_modal):
		m._pause_modal.visible = false
	elif return_to == "title" and is_instance_valid(m._title_modal):
		m._title_modal.visible = false

	var modal := Control.new()
	modal.size = Vector2(640, 360)
	modal.z_index = 100
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	m._settings_modal = modal
	var hud_node: CanvasLayer = m.hud
	hud_node.add_child(modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.03, 0.02, 0.07, 0.94)
	modal.add_child(dim)

	var title := Label.new()
	title.text = LOC.t("settings_title")
	title.position = Vector2(0, 28)
	title.size = Vector2(640, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	modal.add_child(title)

	var win_btn := Button.new()
	m._settings_win_btn = win_btn
	win_btn.position = Vector2(24, 72)
	win_btn.size = Vector2(174, 34)
	if OS.has_feature("web"):
		win_btn.text = "窗口: Web 托管"
		win_btn.disabled = true
	else:
		win_btn.text = LOC.tf("disp_fmt", [SettingsManager.get_window_mode_name()])
		win_btn.pressed.connect(func():
			SettingsManager.cycle_window_mode()
			win_btn.text = LOC.tf("disp_fmt", [SettingsManager.get_window_mode_name()])
		)
	modal.add_child(win_btn)

	var vsync_btn := Button.new()
	vsync_btn.position = Vector2(204, 72)
	vsync_btn.size = Vector2(102, 34)
	if OS.has_feature("web"):
		vsync_btn.text = "VSync: Web"
		vsync_btn.disabled = true
	else:
		vsync_btn.text = LOC.tf("vsync_lbl", [LOC.t("on_txt") if SettingsManager.vsync_enabled else LOC.t("off_txt")])
		vsync_btn.pressed.connect(func():
			SettingsManager.set_vsync(not SettingsManager.vsync_enabled)
			vsync_btn.text = LOC.tf("vsync_lbl", [LOC.t("on_txt") if SettingsManager.vsync_enabled else LOC.t("off_txt")])
		)
	modal.add_child(vsync_btn)

	var fx_btn := Button.new()
	fx_btn.position = Vector2(312, 72)
	fx_btn.size = Vector2(102, 34)
	fx_btn.text = LOC.tf("fx_lbl", [LOC.t("on_txt") if SettingsManager.reduced_screen_fx else LOC.t("off_txt")])
	fx_btn.pressed.connect(func():
		SettingsManager.set_reduced_screen_fx(not SettingsManager.reduced_screen_fx)
		fx_btn.text = LOC.tf("fx_lbl", [LOC.t("on_txt") if SettingsManager.reduced_screen_fx else LOC.t("off_txt")])
		if is_instance_valid(m._blood_rain_particles):
			m._blood_rain_particles.modulate.a = 0.45 if SettingsManager.reduced_screen_fx else 1.0
		m._apply_festive_accessibility()
		if is_instance_valid(m._active_boss):
			var b_spr: Sprite2D = m._active_boss.get("_sprite") as Sprite2D
			if is_instance_valid(b_spr) and b_spr.material is ShaderMaterial:
				var cur_aura: Variant = (b_spr.material as ShaderMaterial).get_shader_parameter("aura_pulse")
				if cur_aura != null and float(cur_aura) > 0.01:
					(b_spr.material as ShaderMaterial).set_shader_parameter("aura_pulse", 0.35 if SettingsManager.reduced_screen_fx else 0.85)
	)
	modal.add_child(fx_btn)

	var vib_btn := Button.new()
	vib_btn.position = Vector2(420, 72)
	vib_btn.size = Vector2(102, 34)
	vib_btn.text = LOC.tf("vib_lbl", [LOC.t("on_txt") if SettingsManager.vibration_enabled else LOC.t("off_txt")])
	vib_btn.pressed.connect(func():
		SettingsManager.set_vibration_enabled(not SettingsManager.vibration_enabled)
		vib_btn.text = LOC.tf("vib_lbl", [LOC.t("on_txt") if SettingsManager.vibration_enabled else LOC.t("off_txt")])
	)
	modal.add_child(vib_btn)

	var lang_btn := Button.new()
	lang_btn.position = Vector2(528, 72)
	lang_btn.size = Vector2(88, 34)
	lang_btn.text = LOC.t("lang_label")
	lang_btn.pressed.connect(func():
		if lang_btn.disabled:
			return
		lang_btn.disabled = true
		SettingsManager.toggle_language()
		CombatJuice.play_sfx("boon_chime", 0.06, -4.0)
		if is_instance_valid(m._title_modal):
			m._title_modal.queue_free()
			m._title_modal = null
			m._show_title_screen()
			m._title_modal.visible = false
		if is_instance_valid(m._pause_modal):
			m._pause_modal.queue_free()
			m._pause_modal = null
			m._pause_build_body = null
			if is_instance_valid(m._settings_modal):
				m._settings_modal.visible = false
			m._toggle_pause()
			if is_instance_valid(m._pause_modal):
				m._pause_modal.visible = false
		m._open_settings_modal(return_to, true)
	)
	modal.add_child(lang_btn)

	var slider_nodes: Array = []
	var sliders: Array = [
		[LOC.t("vol_master"), SettingsManager.master_volume, func(v: float): SettingsManager.set_master_volume(v, false)],
		[LOC.t("vol_bgm"), SettingsManager.bgm_volume, func(v: float): SettingsManager.set_bgm_volume(v, false)],
		[LOC.t("vol_sfx"), SettingsManager.sfx_volume, func(v: float): SettingsManager.set_sfx_volume(v, false)],
	]
	for i in range(sliders.size()):
		var row: Array = sliders[i]
		var y: float = 124.0 + float(i) * 38.0
		var lbl := Label.new()
		lbl.position = Vector2(120, y)
		lbl.text = String(row[0])
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84))
		modal.add_child(lbl)

		var val_lbl := Label.new()
		val_lbl.position = Vector2(476, y)
		val_lbl.text = "%d%%" % int(round(float(row[1]) * 100.0))
		val_lbl.add_theme_font_size_override("font_size", 12)
		val_lbl.add_theme_color_override("font_color", Color(0.48, 0.90, 1.0))
		modal.add_child(val_lbl)

		var sl := HSlider.new()
		sl.position = Vector2(246, y + 2.0)
		sl.size = Vector2(218, 18)
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = float(row[1])
		var cb: Callable = row[2]
		sl.value_changed.connect(func(nv: float):
			cb.call(nv)
			val_lbl.text = "%d%%" % int(round(nv * 100.0))
		)
		sl.drag_ended.connect(func(_changed: bool):
			SettingsManager.save_settings()
		)
		sl.focus_entered.connect(func():
			lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44))
			CombatJuice.play_sfx("ui_click", 0.03, -15.0, false, 1.35)
		)
		sl.focus_exited.connect(func():
			lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84))
			SettingsManager.save_settings()
		)
		modal.add_child(sl)
		slider_nodes.append([sl])

	var rebind_btn := Button.new()
	rebind_btn.text = LOC.t("rebind_btn")
	rebind_btn.position = Vector2(170, 246)
	rebind_btn.size = Vector2(300, 36)
	rebind_btn.pressed.connect(func():
		m._settings_modal.queue_free()
		m._settings_modal = null
		m._open_rebind_modal(return_to)
	)
	modal.add_child(rebind_btn)

	var back := Button.new()
	back.text = LOC.t("settings_close")
	back.position = Vector2(245, 296)
	back.size = Vector2(150, 34)
	back.pressed.connect(m._close_top_sub_modal)
	modal.add_child(back)

	for s_btn in [win_btn, vsync_btn, fx_btn, vib_btn, lang_btn, rebind_btn, back]:
		s_btn.clip_text = true
	MODAL_UI.style_gothic_button(win_btn, Color(0.76, 0.84, 0.96))
	MODAL_UI.style_gothic_button(vsync_btn, Color(0.76, 0.84, 0.96))
	MODAL_UI.style_gothic_button(fx_btn, Color(0.76, 0.84, 0.96))
	MODAL_UI.style_gothic_button(vib_btn, Color(0.76, 0.84, 0.96))
	MODAL_UI.style_gothic_button(lang_btn, Color(1.0, 0.84, 0.36))
	MODAL_UI.style_gothic_button(rebind_btn, Color(0.45, 0.90, 1.0))
	MODAL_UI.style_gothic_button(back, Color(0.84, 0.76, 0.52))
	var s_rows: Array = [[win_btn, vsync_btn, fx_btn, vib_btn, lang_btn]]
	s_rows.append_array(slider_nodes)
	s_rows.append([rebind_btn])
	s_rows.append([back])
	MODAL_UI.wire_grid_focus(s_rows)
	SettingsManager.stop_gamepad_vibration()
	if focus_lang and not lang_btn.disabled:
		lang_btn.grab_focus()
	else:
		for cand in [win_btn, vsync_btn, fx_btn, vib_btn, lang_btn, rebind_btn, back]:
			if is_instance_valid(cand) and not cand.disabled:
				cand.grab_focus()
				break

static func open_rebind_modal(m: Node, return_to: String) -> void:
	m._listening_return_to = return_to
	m._listening_action = ""
	if is_instance_valid(m._rebind_modal):
		m._rebind_modal.queue_free()

	var modal := Control.new()
	modal.size = Vector2(640, 360)
	modal.z_index = 100
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	m._rebind_modal = modal
	var hud_node: CanvasLayer = m.hud
	hud_node.add_child(modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.03, 0.02, 0.07, 0.95)
	modal.add_child(dim)

	var title := Label.new()
	title.text = LOC.t("rebind_title")
	title.position = Vector2(0, 18)
	title.size = Vector2(640, 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	modal.add_child(title)

	var toast_txt: String = String(m._rebind_toast)
	if toast_txt != "":
		var toast_lbl := Label.new()
		toast_lbl.text = toast_txt
		toast_lbl.position = Vector2(0, 38)
		toast_lbl.size = Vector2(640, 16)
		toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		toast_lbl.add_theme_font_size_override("font_size", 10)
		toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45) if toast_txt.begins_with("⚠") else Color(0.45, 0.95, 1.0))
		modal.add_child(toast_lbl)
		m._rebind_toast = ""

	var first_btn: Button = null
	var focus_btn: Button = null
	var rebind_btns: Array = []
	var focus_act: String = String(m._rebind_focus_action)
	for i in range(SettingsManager.REBINDABLE_ACTIONS.size()):
		var entry: Dictionary = SettingsManager.REBINDABLE_ACTIONS[i]
		var act: String = String(entry["action"])
		var col: int = i % 2
		var row: int = i >> 1
		var btn := Button.new()
		btn.position = Vector2(46 + col * 282, 54 + row * 38)
		btn.size = Vector2(266, 32)
		btn.clip_text = true
		btn.text = "%s：[%s] (手柄:%s)" % [
			String(entry["label"]),
			SettingsManager.get_action_key_name(act),
			String(entry["pad"]),
		]
		btn.pressed.connect(func():
			if String(m._listening_action) != "":
				return
			m._listening_action = act
			m._listening_btn = btn
			var cancel_hint: String = "B/Start取消" if SettingsManager.using_gamepad else "Esc取消"
			btn.text = "%s：请按下新按键… (%s)" % [String(entry["label"]), cancel_hint]
		)
		MODAL_UI.style_gothic_button(btn, Color(0.48, 0.88, 1.0))
		modal.add_child(btn)
		rebind_btns.append(btn)
		if first_btn == null:
			first_btn = btn
		if focus_act != "" and act == focus_act:
			focus_btn = btn

	var reset_btn := Button.new()
	reset_btn.text = LOC.t("rebind_reset_btn")
	reset_btn.clip_text = true
	reset_btn.position = Vector2(160, 296)
	reset_btn.size = Vector2(145, 34)
	reset_btn.pressed.connect(func():
		SettingsManager.reset_default_bindings()
		m._rebind_toast = "✓ 已恢复默认键位"
		m._rebind_focus_action = ""
		CombatJuice.play_sfx("boon_chime", 0.05, -4.0)
		m._open_rebind_modal(return_to)
	)
	modal.add_child(reset_btn)

	var back := Button.new()
	back.text = LOC.t("rebind_back_btn")
	back.clip_text = true
	back.position = Vector2(335, 296)
	back.size = Vector2(145, 34)
	back.pressed.connect(m._close_top_sub_modal)
	MODAL_UI.style_gothic_button(reset_btn, Color(1.0, 0.46, 0.46))
	MODAL_UI.style_gothic_button(back, Color(0.84, 0.76, 0.52))
	modal.add_child(back)

	var rb_rows: Array = []
	for ri in range(0, rebind_btns.size(), 2):
		if ri + 1 < rebind_btns.size():
			rb_rows.append([rebind_btns[ri], rebind_btns[ri + 1]])
		else:
			rb_rows.append([rebind_btns[ri]])
	rb_rows.append([reset_btn, back])
	MODAL_UI.wire_grid_focus(rb_rows)
	if is_instance_valid(focus_btn):
		focus_btn.grab_focus()
		m._rebind_focus_action = ""
	elif is_instance_valid(first_btn):
		first_btn.grab_focus()
