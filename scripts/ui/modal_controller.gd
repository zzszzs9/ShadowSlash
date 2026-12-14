class_name ModalController
extends RefCounted

static var _active_subtitle: Control = null
static var _last_focus_sfx_msec: int = 0

static func create_gothic_panel(parent: Node, rect: Rect2, accent: Color = Color(0.86, 0.68, 0.30)) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.055, 0.095, 0.95)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.88)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.shadow_color = Color(0.0, 0.02, 0.06, 0.70)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)

	# Christmas Gothic: 2px snow cap along top border
	var snow_cap := ColorRect.new()
	snow_cap.position = Vector2(2, 0)
	snow_cap.size = Vector2(maxf(8.0, rect.size.x - 4.0), 2)
	snow_cap.color = Color(0.86, 0.94, 1.0, 0.82)
	snow_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(snow_cap)

	# Frost-gold inner hairline
	var top_trim := ColorRect.new()
	top_trim.position = Vector2(4, 3)
	top_trim.size = Vector2(maxf(8.0, rect.size.x - 8.0), 1)
	top_trim.color = Color(accent.r, accent.g, accent.b, 0.62)
	top_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(top_trim)

	# Pixel icicles along top edge
	var ix := 14.0
	var icicle_idx := 0
	while ix < rect.size.x - 16.0:
		var ih := 3.0 if (icicle_idx % 3 == 0) else (2.0 if (icicle_idx % 2 == 0) else 4.0)
		var ic := ColorRect.new()
		ic.position = Vector2(ix, 2)
		ic.size = Vector2(2, ih)
		ic.color = Color(0.78, 0.90, 0.98, 0.62)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(ic)
		ix += 22.0 + float((icicle_idx * 7) % 13)
		icicle_idx += 1

	# Four corner holly-berry + evergreen gothic rivets
	for cp in [
		Vector2(5, 5),
		Vector2(rect.size.x - 8, 5),
		Vector2(5, rect.size.y - 8),
		Vector2(rect.size.x - 8, rect.size.y - 8),
	]:
		var leaf := ColorRect.new()
		leaf.position = cp + Vector2(-1, 1)
		leaf.size = Vector2(5, 2)
		leaf.color = Color(0.14, 0.42, 0.28, 0.85)
		leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(leaf)
		var rivet := ColorRect.new()
		rivet.position = cp
		rivet.size = Vector2(3, 3)
		rivet.color = Color(0.84, 0.16, 0.24, 0.90)
		rivet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(rivet)

	return panel

static func style_gothic_button(btn: Button, accent: Color = Color(0.88, 0.72, 0.34), play_click: bool = true) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.075, 0.105, 0.155, 0.93)
	normal.border_color = Color(accent.r * 0.76, accent.g * 0.78, accent.b * 0.82, 0.85)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(2)

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.135, 0.195, 0.275, 0.96)
	hover.border_color = Color(accent.r, accent.g, accent.b, 1.0)
	hover.set_border_width_all(2)
	hover.set_corner_radius_all(2)

	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.25, 0.13, 0.20, 0.98)
	pressed.border_color = Color(1.0, 0.92, 0.62, 1.0)
	pressed.set_border_width_all(2)
	pressed.set_corner_radius_all(2)

	var disabled := StyleBoxFlat.new()
	disabled.bg_color = Color(0.06, 0.05, 0.08, 0.65)
	disabled.border_color = Color(0.32, 0.30, 0.38, 0.45)
	disabled.set_border_width_all(1)
	disabled.set_corner_radius_all(2)

	for sb_item in [normal, hover, pressed, disabled]:
		sb_item.content_margin_left = 6.0
		sb_item.content_margin_right = 6.0
		sb_item.content_margin_top = 2.0
		sb_item.content_margin_bottom = 2.0

	var focus_sb := StyleBoxFlat.new()
	focus_sb.draw_center = true
	focus_sb.bg_color = Color(accent.r, accent.g, accent.b, 0.12)
	focus_sb.border_color = Color(1.0, 0.92, 0.58, 0.96)
	focus_sb.set_border_width_all(2)
	focus_sb.set_corner_radius_all(2)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", focus_sb)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.68))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.94, 0.68))
	btn.add_theme_color_override("font_disabled_color", Color(0.46, 0.45, 0.52))
	if play_click and not btn.has_meta("_ui_sfx_wired"):
		btn.set_meta("_ui_sfx_wired", true)
		var created_msec := Time.get_ticks_msec()
		btn.focus_entered.connect(func():
			var now_m := Time.get_ticks_msec()
			if now_m - created_msec < 180 or now_m - _last_focus_sfx_msec < 55:
				return
			_last_focus_sfx_msec = now_m
			if Engine.get_main_loop() != null:
				var root := (Engine.get_main_loop() as SceneTree).root
				var cj := root.get_node_or_null("CombatJuice")
				if cj != null and cj.has_method("play_sfx"):
					cj.play_sfx("ui_click", 0.03, -15.0, false, 1.35)
		)
		btn.pressed.connect(func():
			if Engine.get_main_loop() != null:
				var root := (Engine.get_main_loop() as SceneTree).root
				var cj := root.get_node_or_null("CombatJuice")
				if cj != null and cj.has_method("play_sfx"):
					cj.play_sfx("ui_click", 0.04, -7.0)
		)

static func wire_focus_chain(buttons: Array, horizontal: bool = false) -> void:
	var valid: Array[Control] = []
	for b in buttons:
		if is_instance_valid(b) and b is Control:
			var ctrl := b as Control
			if ctrl is BaseButton and (ctrl as BaseButton).disabled:
				continue
			ctrl.focus_mode = Control.FOCUS_ALL
			valid.append(ctrl)
	var n := valid.size()
	if n == 0:
		return
	for i in range(n):
		var cur := valid[i]
		var prev := valid[(i - 1 + n) % n]
		var nxt := valid[(i + 1) % n]
		if horizontal:
			cur.focus_neighbor_left = cur.get_path_to(prev)
			cur.focus_neighbor_right = cur.get_path_to(nxt)
		else:
			cur.focus_neighbor_top = cur.get_path_to(prev)
			cur.focus_neighbor_bottom = cur.get_path_to(nxt)

static func show_narrative_subtitle(hud: CanvasLayer, speaker: String, text: String, accent: Color = Color(0.96, 0.82, 0.42), duration: float = 2.6) -> void:
	if not is_instance_valid(hud):
		return
	if is_instance_valid(_active_subtitle):
		_active_subtitle.queue_free()
		_active_subtitle = null

	var root := Control.new()
	root.size = Vector2(640, 360)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.z_index = 85
	root.modulate.a = 0.0
	hud.add_child(root)
	_active_subtitle = root

	var bar := Panel.new()
	bar.position = Vector2(76, 246)
	bar.size = Vector2(488, 40)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.022, 0.055, 0.86)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.72)
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("panel", sb)
	root.add_child(bar)

	var spk := Label.new()
	spk.text = "❄ %s" % speaker
	spk.position = Vector2(12, 4)
	spk.size = Vector2(464, 14)
	spk.add_theme_font_size_override("font_size", 9)
	spk.add_theme_color_override("font_color", accent)
	spk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spk)

	var line := Label.new()
	line.text = text
	line.position = Vector2(12, 18)
	line.size = Vector2(464, 20)
	line.clip_text = true
	line.add_theme_font_size_override("font_size", 11)
	line.add_theme_color_override("font_color", Color(0.96, 0.94, 0.90))
	line.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.06))
	line.add_theme_constant_override("outline_size", 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(line)

	var tw := root.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(root, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.8, duration - 0.50))
	tw.tween_property(root, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if is_instance_valid(root):
			root.queue_free()
		if _active_subtitle == root:
			_active_subtitle = null
	)


static func wire_grid_focus(rows: Array) -> void:
	var valid_rows: Array = []
	for r in rows:
		var clean_r: Array = []
		for b in r:
			if is_instance_valid(b) and b is Control and not (b is BaseButton and (b as BaseButton).disabled):
				clean_r.append(b)
		if not clean_r.is_empty():
			valid_rows.append(clean_r)
	var rc := valid_rows.size()
	if rc == 0:
		return
	for ri in range(rc):
		var row: Array = valid_rows[ri]
		var prev_row: Array = valid_rows[(ri - 1 + rc) % rc]
		var next_row: Array = valid_rows[(ri + 1) % rc]
		var cols := row.size()
		for ci in range(cols):
			var c: Control = row[ci]
			c.focus_mode = Control.FOCUS_ALL
			var left_c: Control = row[(ci - 1 + cols) % cols]
			var right_c: Control = row[(ci + 1) % cols]
			var up_c: Control = prev_row[mini(ci, prev_row.size() - 1)]
			var down_c: Control = next_row[mini(ci, next_row.size() - 1)]
			if not (c is Range):
				c.focus_neighbor_left = c.get_path_to(left_c)
				c.focus_neighbor_right = c.get_path_to(right_c)
			c.focus_neighbor_top = c.get_path_to(up_c)
			c.focus_neighbor_bottom = c.get_path_to(down_c)

static func ensure_modal_focus(modal_root: Control, fallback: Control) -> void:
	if not is_instance_valid(modal_root) or not modal_root.visible:
		return
	var vp := modal_root.get_viewport()
	if not is_instance_valid(vp):
		return
	var cur := vp.gui_get_focus_owner()
	if is_instance_valid(cur) and modal_root.is_ancestor_of(cur) and cur.is_visible_in_tree() and not (cur is BaseButton and (cur as BaseButton).disabled):
		return
	if is_instance_valid(fallback) and fallback.visible and not (fallback is BaseButton and (fallback as BaseButton).disabled):
		fallback.grab_focus()

static func show_room_banner(hud: CanvasLayer, title: String, subtitle: String = "", accent: Color = Color(0.95, 0.85, 0.45), duration: float = 2.6) -> void:
	if not is_instance_valid(hud):
		return
	var existing := hud.get_node_or_null("RoomBannerRoot")
	if is_instance_valid(existing):
		existing.queue_free()
	var banner_y := 66.0
	var boss_bar := hud.find_child("BossBarRoot", true, false)
	if is_instance_valid(boss_bar) and boss_bar is CanvasItem and (boss_bar as CanvasItem).visible:
		banner_y = 104.0
	var root := Control.new()
	root.name = "RoomBannerRoot"
	root.position = Vector2(100, banner_y)
	root.size = Vector2(440, 54)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.z_index = 45
	root.modulate.a = 0.0
	hud.add_child(root)

	var bg := ColorRect.new()
	bg.size = Vector2(440, 52 if subtitle != "" else 26)
	bg.color = Color(0.04, 0.02, 0.08, 0.72)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var bar := ColorRect.new()
	bar.size = Vector2(440, 2)
	bar.color = Color(accent.r, accent.g, accent.b, 0.75)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)

	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.position = Vector2(8, 3)
	t_lbl.size = Vector2(424, 18)
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.clip_text = true
	t_lbl.add_theme_font_size_override("font_size", 11)
	t_lbl.add_theme_color_override("font_color", accent)
	t_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.08))
	t_lbl.add_theme_constant_override("outline_size", 2)
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(t_lbl)

	if subtitle != "":
		var s_lbl := Label.new()
		s_lbl.text = subtitle
		s_lbl.position = Vector2(10, 21)
		s_lbl.size = Vector2(420, 28)
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s_lbl.clip_text = true
		s_lbl.add_theme_font_size_override("font_size", 9)
		s_lbl.add_theme_constant_override("line_spacing", -1)
		s_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.98))
		s_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.06))
		s_lbl.add_theme_constant_override("outline_size", 1)
		s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(s_lbl)

	var tw := root.create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.18)
	tw.tween_interval(maxf(0.6, duration))
	tw.tween_property(root, "modulate:a", 0.0, 0.35)
	tw.tween_callback(root.queue_free)


static func style_hud_bar_frame(ctrl: Control, accent: Color = Color(0.76, 0.90, 1.0)) -> void:
	if not is_instance_valid(ctrl):
		return
	var existing := ctrl.get_node_or_null("XmasBarFrame")
	if is_instance_valid(existing):
		existing.queue_free()
	var frame := Control.new()
	frame.name = "XmasBarFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size = ctrl.size
	ctrl.add_child(frame)
	var cap := ColorRect.new()
	cap.position = Vector2(0, -1)
	cap.size = Vector2(maxf(4.0, ctrl.size.x), 1)
	cap.color = Color(accent.r, accent.g, accent.b, 0.72)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(cap)
	for px in [0.0, maxf(0.0, ctrl.size.x - 2.0)]:
		var dot := ColorRect.new()
		dot.position = Vector2(px, -1)
		dot.size = Vector2(2, 2)
		dot.color = Color(0.88, 0.20, 0.28, 0.90)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(dot)
