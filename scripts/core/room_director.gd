class_name RoomDirector
extends RefCounted
## 房间建造、前景装饰、入房调度与刷怪数值缩放控制器（从 main.gd 抽离，为后续房间池与预算刷怪器提供清晰挂载点）。

const MODAL_UI := preload("res://scripts/ui/modal_controller.gd")
const CRUMBLING_PLAT_SCRIPT := preload("res://scripts/crumbling_platform.gd")
const BLOOD_BOUNTY_SCRIPT := preload("res://scripts/blood_bounty_mark.gd")
const MIRROR_WATER_SHADER := preload("res://shaders/mirror_water.gdshader")

const BG_DUNGEON := preload("res://assets/sprites/xmas/bg_dungeon_xmas.png")
const BG_BLOODMOON := preload("res://assets/sprites/xmas/bg_bloodmoon_xmas.png")
const BG_ABYSS := preload("res://assets/sprites/xmas/bg_abyss_xmas.png")
const PARALLAX_DUNGEON := preload("res://assets/sprites/xmas/parallax_dungeon_mid_xmas.png")
const PARALLAX_BLOOD := preload("res://assets/sprites/xmas/parallax_blood_mid_xmas.png")
const PARALLAX_ABYSS := preload("res://assets/sprites/xmas/parallax_abyss_mid_xmas.png")

const PROP_TORCH := preload("res://assets/sprites/xmas/prop_candycane_torch.png")
const PROP_BANNER := preload("res://assets/sprites/prop_gothic_banner.png")
const PROP_RUBBLE := preload("res://assets/sprites/prop_rubble_decal.png")
const PROP_FG_PILLAR := preload("res://assets/sprites/xmas/prop_fg_pillar_xmas.png")
const PROP_BONE_TREE := preload("res://assets/sprites/xmas/prop_bone_tree.png")
const PROP_GARLAND_0 := preload("res://assets/sprites/xmas/prop_blood_garland_0.png")
const GIFT_BOX_SCRIPT := preload("res://scripts/hazard_gift_box.gd")
const PROP_PAWN_CURTAIN := preload("res://assets/sprites/prop_pawn_curtain.png")
const PROP_PAWN_SCALE := preload("res://assets/sprites/prop_pawn_scale.png")

const SKELETON_SCRIPT := preload("res://scripts/enemy_skeleton.gd")
const ARCHER_SCRIPT := preload("res://scripts/enemy_archer.gd")
const EYEBALL_SCRIPT := preload("res://scripts/enemy_eyeball.gd")
const WRAITH_SCRIPT := preload("res://scripts/enemy_wraith.gd")
const BOSS_SCRIPT := preload("res://scripts/enemy_boss.gd")
const NECRO_SCRIPT := preload("res://scripts/enemy_necromancer.gd")
const SHIELD_KNIGHT_SCRIPT := preload("res://scripts/enemy_shield_knight.gd")
const RUNEMANCER_SCRIPT := preload("res://scripts/enemy_runemancer.gd")
const SHADOW_HOUND_SCRIPT := preload("res://scripts/enemy_shadow_hound.gd")
const BLOOD_CANTOR_SCRIPT := preload("res://scripts/enemy_blood_cantor.gd")
const MIRROR_SELF_SCRIPT := preload("res://scripts/enemy_mirror_self.gd")
const ABYSS_LORD_SCRIPT := preload("res://scripts/enemy_abyss_lord.gd")

static func setup_foreground_and_decor(m: Node) -> void:
	var decor := Node2D.new()
	decor.z_index = -1
	decor.process_mode = Node.PROCESS_MODE_ALWAYS
	m._room_decor_root = decor
	m.add_child(decor)

	var fg := Node2D.new()
	fg.z_index = 26
	fg.process_mode = Node.PROCESS_MODE_ALWAYS
	m._fg_parallax_root = fg
	m.add_child(fg)
	for px in [-6.0, 646.0, 1286.0]:
		var pil := Sprite2D.new()
		pil.texture = PROP_FG_PILLAR
		pil.position = Vector2(px, 180.0)
		pil.modulate = Color(1.0, 1.0, 1.0, 0.72)
		fg.add_child(pil)

	var rain := CPUParticles2D.new()
	rain.position = Vector2(320, -10)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(400, 10)
	rain.amount = 42
	rain.lifetime = 1.15
	rain.direction = Vector2(-0.35, 1.0)
	rain.spread = 8.0
	rain.initial_velocity_min = 260.0
	rain.initial_velocity_max = 340.0
	rain.scale_amount_min = 1.2
	rain.scale_amount_max = 2.2
	rain.color = Color(0.92, 0.16, 0.28, 0.42)
	rain.z_index = 6
	rain.visible = false
	rain.process_mode = Node.PROCESS_MODE_ALWAYS
	m._blood_rain_particles = rain
	m.add_child(rain)

	var mat := ShaderMaterial.new()
	mat.shader = MIRROR_WATER_SHADER
	m._mirror_water_mat = mat

	var p_mir := Sprite2D.new()
	p_mir.flip_v = true
	p_mir.material = mat
	p_mir.z_index = 4
	p_mir.visible = false
	m._player_mirror_spr = p_mir
	m.add_child(p_mir)

	var b_mir := Sprite2D.new()
	b_mir.flip_v = true
	b_mir.material = mat
	b_mir.z_index = 4
	b_mir.visible = false
	m._boss_mirror_spr = b_mir
	m.add_child(b_mir)

static func populate_room_decor(m: Node, is_scrolling: bool, is_pawnshop: bool = false) -> void:
	var decor: Node2D = m._room_decor_root
	if not is_instance_valid(decor):
		return
	for ch in decor.get_children():
		ch.queue_free()
	m._decor_banners.clear()
	m._decor_garlands.clear()

	var act_num: int = int(m._active_room_act)
	var layout_id: String = String(m._current_layout_id)
	var max_x: float = 1240.0 if is_scrolling else 600.0
	var torch_xs: Array[float] = [84.0, 224.0, 416.0, 556.0]
	if is_scrolling:
		torch_xs.append_array([720.0, 920.0, 1140.0])
	for tx in torch_xs:
		var sc := Sprite2D.new()
		sc.texture = PROP_TORCH
		sc.position = Vector2(tx, 174.0)
		decor.add_child(sc)
		var glow_col: Color = Color(1.0, 0.58, 0.24, 0.30)
		if is_pawnshop:
			glow_col = Color(0.86, 0.44, 1.0, 0.34)
		elif act_num == 2:
			glow_col = Color(0.92, 0.44, 0.88, 0.32)
		elif act_num == 3:
			glow_col = Color(0.42, 0.88, 1.0, 0.32)
		elif act_num == 4:
			glow_col = Color(0.84, 0.92, 1.0, 0.32)
		CombatJuice.spawn_additive_glow(Vector2(tx, 166.0), glow_col, 1.15, decor, 0)

	var banner_xs: Array[float] = [154.0, 486.0]
	if is_scrolling:
		banner_xs.append_array([820.0, 1040.0])
	var garland_xs: Array[float] = [160.0, 320.0, 480.0]
	if is_scrolling:
		garland_xs.append_array([720.0, 960.0, 1140.0])
	for gx in garland_xs:
		var gl := Sprite2D.new()
		gl.texture = PROP_GARLAND_0
		gl.position = Vector2(gx, 46.0)
		decor.add_child(gl)
		m._decor_garlands.append(gl)
	var tree_xs: Array[float] = [54.0, 586.0]
	if is_scrolling:
		tree_xs.append(1210.0)
	for trx in tree_xs:
		var bt := Sprite2D.new()
		bt.texture = PROP_BONE_TREE
		bt.position = Vector2(trx, 294.0)
		bt.modulate = Color(0.88, 0.92, 0.98, 0.85)
		decor.add_child(bt)
	for bx in banner_xs:
		var bn := Sprite2D.new()
		bn.texture = PROP_BANNER
		bn.position = Vector2(bx, 118.0)
		decor.add_child(bn)
		m._decor_banners.append(bn)

	var is_boss_room: bool = bool(m._active_room_is_boss)
	var in_forge: bool = bool(m._in_forge_room)
	var in_dojo: bool = bool(m._in_dojo_mode)
	var room_geo: Node2D = m._room_geometry as Node2D
	if not is_pawnshop and not is_boss_room and not in_forge and not in_dojo and is_instance_valid(room_geo):
		var gb_xs: Array[float] = [320.0]
		if is_scrolling:
			gb_xs.append(880.0)
		for gbx in gb_xs:
			var gb: Node2D = GIFT_BOX_SCRIPT.new()
			gb.position = Vector2(gbx, 322.0)
			room_geo.add_child(gb)
		m._xmas_naughty_bell_timer = 10.0 if SettingsManager.has_heat_pact("naughty_list") else -1.0
		m._xmas_naughty_frenzy_timer = 0.0
		m._xmas_naughty_warned = false
	else:
		m._xmas_naughty_bell_timer = -1.0

	if not is_pawnshop:
		var rubble_xs: Array[float] = [128.0, 276.0, 468.0, 560.0]
		if is_scrolling:
			rubble_xs.append_array([710.0, 880.0, 1080.0])
		for rx in rubble_xs:
			if rx < max_x and not (layout_id == "crumbling_bridge" and rx > 200.0 and rx < 440.0):
				var rb := Sprite2D.new()
				rb.texture = PROP_RUBBLE
				rb.position = Vector2(rx, 326.0)
				rb.modulate = Color(1.0, 1.0, 1.0, 0.78)
				decor.add_child(rb)
	else:
		var cur_l := Sprite2D.new()
		cur_l.texture = PROP_PAWN_CURTAIN
		cur_l.position = Vector2(24.0, 74.0)
		decor.add_child(cur_l)
		var cur_r := Sprite2D.new()
		cur_r.texture = PROP_PAWN_CURTAIN
		cur_r.flip_h = true
		cur_r.position = Vector2(616.0, 74.0)
		decor.add_child(cur_r)
		var scl := Sprite2D.new()
		scl.texture = PROP_PAWN_SCALE
		scl.position = Vector2(320.0, 246.0)
		scl.scale = Vector2(1.25, 1.25)
		decor.add_child(scl)
		CombatJuice.spawn_additive_glow(Vector2(320.0, 244.0), Color(0.95, 0.76, 0.34, 0.36), 1.35, decor, 1)

static func build_room_geometry(m: Node, layout_id: String) -> void:
	m._current_layout_id = layout_id
	var geom: Node2D = m._room_geometry
	for ch in geom.get_children():
		ch.queue_free()
	CombatJuice.mirror_walls_active = false
	var is_scrolling: bool = layout_id in ["scrolling_gauntlet", "scrolling_cathedral"]
	m._set_arena_width(1280.0 if is_scrolling else 640.0)
	populate_room_decor(m, is_scrolling, false)

	match layout_id:
		"scrolling_gauntlet":
			m._add_solid_platform(220.0, 248.0, 4)
			m._add_solid_platform(540.0, 224.0, 4)
			m._add_solid_platform(860.0, 244.0, 4)
			m._add_solid_platform(1110.0, 212.0, 4)
			m._add_blood_brazier(360.0, 326.0)
			m._add_stone_pillar(640.0, 326.0)
			m._add_iron_gate(940.0, 326.0)
			m._add_blood_brazier(1090.0, 326.0)
			m._add_chandelier(440.0, 130.0)
			m._add_ancient_bell(540.0, 118.0)
			m._add_blood_crystal(740.0, 326.0)
			m._add_chandelier(820.0, 126.0)
		"scrolling_cathedral":
			m._add_solid_platform(190.0, 250.0, 4)
			m._add_crumbling_platform(440.0, 232.0, 3)
			m._add_solid_platform(660.0, 206.0, 5)
			m._add_crumbling_platform(900.0, 232.0, 3)
			m._add_solid_platform(1120.0, 246.0, 4)
			m._add_spikes(440.0, 328.0, 120.0)
			m._add_blood_brazier(345.0, 326.0)
			m._add_stone_pillar(600.0, 326.0)
			m._add_iron_gate(748.0, 326.0)
			m._add_stone_pillar(1020.0, 326.0)
			m._add_blood_brazier(660.0, 201.0)
			m._add_chandelier(340.0, 124.0)
			m._add_ancient_bell(660.0, 114.0)
			m._add_blood_crystal(840.0, 326.0)
			m._add_void_rift(545.0, 326.0)
			m._add_chandelier(960.0, 124.0)
			m._add_cursed_shrine(1140.0, 326.0)
		"crumbling_bridge":
			m._add_solid_platform(96.0, 256.0, 3)
			m._add_solid_platform(544.0, 256.0, 3)
			m._add_crumbling_platform(224.0, 238.0, 3)
			m._add_crumbling_platform(320.0, 238.0, 3)
			m._add_crumbling_platform(416.0, 238.0, 3)
			m._add_spikes(320.0, 328.0, 180.0)
			m._add_chandelier(320.0, 128.0)
		"mirror_hall":
			m._add_mirror_walls()
			m._add_solid_platform(128.0, 250.0, 4)
			m._add_solid_platform(512.0, 250.0, 4)
			m._add_solid_platform(320.0, 186.0, 4)
			m._add_chandelier(320.0, 102.0)
			m._add_blood_brazier(168.0, 326.0)
			m._add_blood_brazier(472.0, 326.0)
			m._add_blood_crystal(320.0, 326.0)
			if not bool(m._active_room_is_boss) and not bool(m._in_boss_rush) and not bool(m._in_secret_act4):
				m._add_cursed_shrine(245.0, 326.0)
		"sanctuary_hub":
			m._add_solid_platform(128.0, 242.0, 4)
			m._add_solid_platform(512.0, 242.0, 4)
		"boss_arena":
			m._add_solid_platform(128.0, 242.0, 4)
			m._add_solid_platform(512.0, 242.0, 4)
			m._add_chandelier(184.0, 132.0)
			m._add_chandelier(456.0, 132.0)
			m._add_blood_brazier(240.0, 326.0)
			m._add_stone_pillar(410.0, 326.0)
		"abyss_throne":
			for px in [136.0, 320.0, 504.0]:
				var bp := StaticBody2D.new()
				bp.set_script(CRUMBLING_PLAT_SCRIPT)
				bp.set("width_tiles", 3)
				bp.set("boss_destructible", true)
				bp.position = Vector2(px, 232.0)
				bp.add_to_group("boss_platforms")
				geom.add_child(bp)
			m._add_chandelier(180.0, 122.0)
			m._add_chandelier(460.0, 122.0)
			m._add_void_rift(320.0, 326.0)
		_:
			m._add_solid_platform(180.0, 248.0, 4)
			m._add_solid_platform(460.0, 212.0, 4)
			m._add_chandelier(330.0, 138.0)

static func start_room(m: Node, idx: int) -> void:
	var p: Player = m.player
	var hud_node: CanvasLayer = m.hud
	var fx_layer: Node2D = m.effects_layer
	var enemies_node: Node2D = m.enemy_container
	var rooms_arr: Array = m.ROOMS

	m._cursed_trial_active = false
	m._cursed_trial_timer = 0.0
	m._clear_blood_moon_event(false)
	CombatJuice.set_combat_bgm_intensity(true)
	if is_instance_valid(m._ghost_runner):
		m._ghost_runner.set_room(idx, CombatJuice.get_run_seconds())
	if is_instance_valid(p) and p.has_method("reset_room_combat_limits"):
		p.reset_room_combat_limits()
	m._current_room = idx
	m._room_cleared = false
	var active_mod: String = String(m._next_route_mod)
	m._active_route_mod = active_mod
	m._next_route_mod = "normal"
	m._void_altar_asura_hp_boost = bool(m._next_void_altar_asura_boost)
	m._next_void_altar_asura_boost = false
	CombatJuice.mirror_gambit_active = (active_mod == "mirror_gambit")
	m._clear_portals()
	for echo in m.get_tree().get_nodes_in_group("shadow_echoes"):
		if is_instance_valid(echo):
			echo.queue_free()
	for proj in m.get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()
	CombatJuice.clear_active_vfx()
	for ef in fx_layer.get_children():
		if is_instance_valid(ef) and not ef.has_meta("_vfx_pooled"):
			ef.queue_free()
	for en in enemies_node.get_children():
		if is_instance_valid(en):
			en.queue_free()
	m._active_boss = null
	if is_instance_valid(p):
		var cam: Node = p.get_node_or_null("Camera2D")
		if is_instance_valid(cam) and cam.get("active_boss") != null:
			cam.set("active_boss", null)

	var dummy: Node2D = m.training_dummy
	if is_instance_valid(dummy):
		dummy.visible = (idx == 0)
		if idx == 0 and dummy.has_method("reset_onboarding"):
			dummy.reset_onboarding()
			MODAL_UI.show_narrative_subtitle(hud_node, "圣夜低语", "「永夜霜庭的门扉已启——先以雪木桩试刃，再赴血雪圣殿。」", Color(0.62, 0.94, 1.0), 2.6)
		if idx == 0 and not dummy.is_in_group("damageable"):
			dummy.add_to_group("damageable")
		elif idx != 0 and dummy.is_in_group("damageable"):
			dummy.remove_from_group("damageable")

	p.global_position = Vector2(90, 300)
	p.velocity = Vector2.ZERO
	m._play_room_fade_in()
	m._boss_bar_root.visible = false
	m._last_boss_ratio = 1.0
	m._boss_hp_lag_fill.size.x = 316.0

	m._pending_wave2.clear()
	var base_room: Dictionary = rooms_arr[idx]
	var act_num: int = int(base_room.get("act", 1))
	m._active_room_act = act_num
	var is_boss_room: bool = bool(base_room.get("is_boss", false))
	m._active_room_is_boss = is_boss_room
	m._room_is_soul_vault = false
	var room_data: Dictionary = base_room
	if not is_boss_room and active_mod == "memory_rift" and ChapterData.MEMORY_RIFT_ROOMS.has(act_num):
		room_data = ChapterData.MEMORY_RIFT_ROOMS[act_num]
	elif not is_boss_room and active_mod == "soul_vault" and ChapterData.SOUL_VAULT_ROOMS.has(act_num):
		room_data = ChapterData.SOUL_VAULT_ROOMS[act_num]
		m._room_is_soul_vault = true
	else:
		room_data = EncounterDirector.compose_room_encounter(base_room, idx, act_num, active_mod, int(m._endless_loop), SettingsManager.heat_level, String(m._current_layout_id))

	var layout_id: String = String(room_data.get("layout", "classic"))
	build_room_geometry(m, layout_id)

	var endless_loop: int = int(m._endless_loop)
	var route_suffix: String = ""
	if active_mod == "blood_surge":
		route_suffix = " [血契狂潮]"
	elif active_mod == "blood_trial":
		route_suffix = " [血祭试炼]"
	elif active_mod == "memory_rift":
		route_suffix = " [记忆裂隙]"
	elif active_mod == "soul_vault":
		route_suffix = " [魂火宝库]"
	elif active_mod == "mirror_gambit":
		route_suffix = " [镜渊赌约]"
	elif active_mod == "void_altar":
		route_suffix = " [虚空祭坛]"
	elif active_mod == "no_sanctuary_boss":
		route_suffix = " [孤勇血战]"
	var law_tag: String = SettingsManager.get_endless_law_name(endless_loop)
	var loop_tag: String = (" [Loop %d · %s]" % [endless_loop, law_tag]) if endless_loop > 1 else ""
	var heat_tag: String = (" [业火%d]" % SettingsManager.heat_level) if SettingsManager.heat_level > 0 else ""
	var shard_tag: String = "✦残片:%d/3" % int(m._memory_shards)
	m._room_label.text = "%s (%d/%d)" % [String(room_data["name"]), idx + 1, rooms_arr.size()]
	if endless_loop == 1 and not bool(m._in_boss_rush) and not CombatJuice.in_dojo_mode and CombatJuice.lifetime_kills < 60 and idx <= 2:
		m._show_onboarding_tip(idx)
	if is_instance_valid(m._room_sub_label):
		var sub_parts: Array[String] = []
		if route_suffix != "":
			sub_parts.append(route_suffix.strip_edges())
		if loop_tag != "":
			sub_parts.append(loop_tag.strip_edges())
		if heat_tag != "":
			sub_parts.append(heat_tag.strip_edges())
		sub_parts.append(shard_tag)
		if endless_loop > 1 and not CombatJuice.active_endless_affixes.is_empty():
			var af_hud: Array[String] = []
			for aid in CombatJuice.active_endless_affixes:
				af_hud.append(String(AffixData.get_affix(aid).get("name", aid)))
			sub_parts.append("词缀:" + "/".join(af_hud))
		m._room_sub_label.text = " · ".join(sub_parts)

	var bg_tex: Texture2D = BG_ABYSS if act_num == 3 else (BG_BLOODMOON if act_num == 2 else BG_DUNGEON)
	var para_tex: Texture2D = PARALLAX_ABYSS if act_num == 3 else (PARALLAX_BLOOD if act_num == 2 else PARALLAX_DUNGEON)
	m.background.texture = bg_tex
	if is_instance_valid(m._background_ext):
		m._background_ext.texture = bg_tex
	if is_instance_valid(m._parallax_mid):
		m._parallax_mid.texture = para_tex
		m._parallax_mid.modulate = Color.WHITE
	if is_instance_valid(m._parallax_mid_ext):
		m._parallax_mid_ext.texture = para_tex
		m._parallax_mid_ext.modulate = Color.WHITE
	if is_instance_valid(m._ambient_particles):
		m._ambient_particles.color = Color(0.42, 0.90, 1.0, 0.42) if act_num == 3 else (Color(1.0, 0.28, 0.36, 0.45) if act_num == 2 else Color(0.55, 0.78, 1.0, 0.35))
	if is_boss_room:
		CombatJuice.play_bgm_track("bgm_boss", 0.55)
	else:
		CombatJuice.play_bgm_track("bgm_abyss" if act_num == 3 else ("bgm_blood_castle" if act_num == 2 else "bgm_dungeon"), 0.75)
	m._apply_act_atmosphere(act_num)
	if act_num == 2 and idx == 4:
		CombatJuice.flash_screen_vignette(hud_node, Color(0.55, 0.05, 0.14, 0.55), 0.55)
	elif act_num == 3 and idx == 8:
		CombatJuice.flash_screen_vignette(hud_node, Color(0.08, 0.25, 0.48, 0.58), 0.60)
	if not is_boss_room:
		MODAL_UI.show_room_banner(hud_node, String(room_data["name"]), String(room_data.get("hint", "")), Color(0.95, 0.85, 0.45), 2.8)
	m._debt_collector_room_active = false
	if bool(m._pawnshop_debt_owed) and idx > 0 and not bool(m._in_pawnshop_room):
		m._pawnshop_debt_owed = false
		m._debt_collector_room_active = true
		spawn_enemy(m, "wraith", 430.0, 224.0, true)
		spawn_enemy(m, "wraith", 530.0, 240.0, true)
		CombatJuice.play_sfx("boss_roar", 0.05, -3.0)
		MODAL_UI.show_narrative_subtitle(hud_node, "坎卜斯双讨债人", "「胆敢赊顽皮清单的账？双影讨债人降临！（清房额外 +45 灵魂）」", Color(1.0, 0.30, 0.42), 2.8)
	if endless_loop >= 3:
		CombatJuice.mirror_walls_active = true
		if layout_id != "mirror_hall":
			m._add_mirror_walls()
	m._moon_event_countdown = 11.0 if (not is_boss_room and idx > 0 and RunRng.map().randf() < 0.35) else -1.0
	m._moon_event_active_timer = 0.0
	m._moon_event_warned = false
	CombatJuice.blood_moon_frenzy_active = false

	for s in room_data["spawns"]:
		spawn_enemy(m, String(s["type"]), float(s["x"]), float(s["y"]), bool(s["elite"]))
	if not is_boss_room:
		var should_mark_bounty: bool = (float(p.hp) / maxf(1.0, float(p.max_hp)) <= 0.78) or (active_mod in ["blood_surge", "blood_trial"]) or (SettingsManager.heat_level > 0) or (idx >= 1)
		if should_mark_bounty:
			var candidates: Array[Node] = []
			for en in enemies_node.get_children():
				if is_instance_valid(en) and not en.is_in_group("bosses"):
					candidates.append(en)
			if not candidates.is_empty():
				var target_en: Node = candidates[candidates.size() - 1]
				var mark := Node2D.new()
				mark.set_script(BLOOD_BOUNTY_SCRIPT)
				target_en.add_child(mark)

	if room_data.has("spawns_wave2"):
		for s2 in room_data["spawns_wave2"]:
			m._pending_wave2.append(s2)

	if CombatJuice.has_endless_affix("soul_tithe") and not is_boss_room and not bool(m._in_dojo_mode) and is_instance_valid(p):
		if SettingsManager.challenge_trial != "one_hp_asura":
			var tithe_sac: int = maxi(1, int(round(float(p.hp) * 0.10)))
			p.hp = maxi(1, p.hp - tithe_sac)
		p.soul_flame = minf(100.0, p.soul_flame + 50.0)
		p._flame_decay_delay = 3.5
		p._emit_stats()
		CombatJuice.bonus_souls += 25
		CombatJuice.spawn_callout(p.global_position + Vector2(-46, -34), "✦ 血魂什一税：+50%魂焰 · +25灵魂", Color(0.94, 0.48, 0.78), fx_layer)
	if active_mod == "mirror_gambit":
		var mg_kind: String = "blood_cantor" if act_num == 3 else ("shadow_hound" if act_num == 2 else "skeleton")
		var mg_x: float = 760.0 if CombatJuice.arena_right_x > 660.0 else 535.0
		var mg_y: float = 140.0 if mg_kind == "blood_cantor" else 280.0
		spawn_enemy(m, mg_kind, mg_x, mg_y, true)
		CombatJuice.spawn_callout(Vector2(180, 172), "✦ 镜渊赌约开启！拼刀/处决 +10魂 · 通关赠遗物+50魂！", Color(0.76, 0.44, 1.0), fx_layer)
	if active_mod == "blood_surge":
		var bonus_kind: String = "blood_cantor" if act_num == 3 else ("shadow_hound" if act_num == 2 else "skeleton")
		var bx1: float = 780.0 if CombatJuice.arena_right_x > 660.0 else 555.0
		var bx2: float = 1020.0 if CombatJuice.arena_right_x > 660.0 else 510.0
		var by: float = 140.0 if bonus_kind == "blood_cantor" else 280.0
		spawn_enemy(m, bonus_kind, bx1, by, true)
		m._pending_wave2.append({"type": bonus_kind, "x": bx2, "y": by, "elite": true})
		CombatJuice.spawn_callout(Vector2(240, 178), "血契狂潮：双波精英增援！通关连选 2 次魂印", Color(1.0, 0.34, 0.45), fx_layer)

static func spawn_enemy(m: Node, kind: String, x: float, y: float, elite: bool) -> void:
	var e := CharacterBody2D.new()
	match kind:
		"skeleton":
			e.set_script(SKELETON_SCRIPT)
			e.set("is_elite", elite)
		"archer":
			e.set_script(ARCHER_SCRIPT)
			e.set("is_elite", elite)
		"eyeball":
			e.set_script(EYEBALL_SCRIPT)
			e.set("is_elite", elite)
		"wraith":
			e.set_script(WRAITH_SCRIPT)
			e.set("is_elite", elite)
		"boss":
			e.set_script(BOSS_SCRIPT)
			m._active_boss = e
			e.boss_hp_changed.connect(m._on_boss_hp_changed)
			e.boss_defeated.connect(m._on_boss_defeated)
			m._show_boss_bar()
			CombatJuice.play_sfx("boss_roar", 0.04, -2.0)
			var nb1: Dictionary = ChapterData.BOSS_NARRATIVE.get("boss", {})
			m._play_boss_intro_banner(String(nb1.get("title", "骸骨领主 · 瓦尔戈斯")), String(nb1.get("intro", "ACT I · ABYSSAL KNIGHT")))
		"necromancer":
			e.set_script(NECRO_SCRIPT)
			m._active_boss = e
			e.boss_hp_changed.connect(m._on_boss_hp_changed)
			e.boss_defeated.connect(m._on_boss_defeated)
			m._show_boss_bar()
			CombatJuice.play_sfx("boss_roar", 0.02, -1.0)
			var nb2: Dictionary = ChapterData.BOSS_NARRATIVE.get("necromancer", {})
			m._play_boss_intro_banner(String(nb2.get("title", "血月祭司 · 莫尔甘")), String(nb2.get("intro", "ACT II · BLOODMOON NECROMANCER")))
		"shield_knight":
			e.set_script(SHIELD_KNIGHT_SCRIPT)
			e.set("is_elite", elite)
		"runemancer":
			e.set_script(RUNEMANCER_SCRIPT)
			e.set("is_elite", elite)
		"shadow_hound":
			e.set_script(SHADOW_HOUND_SCRIPT)
			e.set("is_elite", elite)
		"blood_cantor":
			e.set_script(BLOOD_CANTOR_SCRIPT)
			e.set("is_elite", elite)
		"mirror_self":
			e.set_script(MIRROR_SELF_SCRIPT)
			m._active_boss = e
			e.boss_hp_changed.connect(m._on_boss_hp_changed)
			e.boss_defeated.connect(m._on_boss_defeated)
			var nb4: Dictionary = ChapterData.BOSS_NARRATIVE.get("mirror_self", {})
			m._play_boss_intro_banner(String(nb4.get("title", "镜渊双生 · 暗影自我")), String(nb4.get("intro", "SECRET ACT IV · THE MIRROR SELF")))
		"abyss_lord":
			e.set_script(ABYSS_LORD_SCRIPT)
			m._active_boss = e
			e.boss_hp_changed.connect(m._on_boss_hp_changed)
			e.boss_defeated.connect(m._on_boss_defeated)
			m._show_boss_bar()
			CombatJuice.play_sfx("boss_roar", 0.01, -0.5)
			var nb3: Dictionary = ChapterData.BOSS_NARRATIVE.get("abyss_lord", {})
			m._play_boss_intro_banner(String(nb3.get("title", "虚空审判者 · 终焉领主")), String(nb3.get("intro", "ACT III · LORD OF THE VOID")))
	e.position = Vector2(x, y)
	m.enemy_container.add_child(e)
	var p: Player = m.player
	if m._active_boss == e and is_instance_valid(p):
		var cam: Node = p.get_node_or_null("Camera2D")
		if is_instance_valid(cam):
			cam.set("active_boss", e)
	var endless_loop: int = int(m._endless_loop)
	var active_mod: String = String(m._active_route_mod)
	var scale_hp: float = SettingsManager.get_heat_hp_mult() * (1.0 + float(maxi(0, endless_loop - 1)) * 0.35)
	if scale_hp > 6.0:
		scale_hp = minf(9.5, 6.0 + (scale_hp - 6.0) * 0.40)
	if CombatJuice.has_endless_affix("domino_reaper"):
		scale_hp *= 1.15
	if active_mod == "void_altar":
		scale_hp *= 1.15
		if bool(m._void_altar_asura_hp_boost):
			scale_hp *= 1.25
	elif active_mod == "mirror_gambit":
		scale_hp *= 1.20
	if scale_hp > 1.001 and e.get("max_hp") != null:
		var new_max: int = int(round(float(e.get("max_hp")) * scale_hp))
		e.set("max_hp", new_max)
		e.set("hp", new_max)
	if e.get("max_posture") != null:
		var posture_scale: float = 1.0
		if SettingsManager.has_heat_pact("swift_foes"):
			posture_scale *= 1.20
		if SettingsManager.has_heat_pact("boss_enrage") and e.is_in_group("bosses"):
			posture_scale *= 1.25
		if CombatJuice.has_endless_affix("shatter_resonance"):
			posture_scale *= 1.20
		if CombatJuice.has_endless_affix("mirror_frenzy"):
			posture_scale *= 1.20
		if posture_scale > 1.001:
			var new_p: float = float(e.get("max_posture")) * posture_scale
			e.set("max_posture", new_p)
			e.set("posture", new_p)
	if endless_loop >= 2:
		if e.get("speed_mult") != null:
			e.set("speed_mult", float(e.get("speed_mult")) * 1.15)
		elif e.get("move_speed") != null:
			e.set("move_speed", float(e.get("move_speed")) * 1.15)
	if CombatJuice.has_endless_affix("affix_blood_frenzy"):
		if e.get("speed_mult") != null:
			e.set("speed_mult", float(e.get("speed_mult")) * 1.12)
		elif e.get("move_speed") != null:
			e.set("move_speed", float(e.get("move_speed")) * 1.12)
	if CombatJuice.pawn_time_active:
		if e.get("speed_mult") != null:
			e.set("speed_mult", float(e.get("speed_mult")) * 1.18)
		elif e.get("move_speed") != null:
			e.set("move_speed", float(e.get("move_speed")) * 1.18)
	if scale_hp > 1.001 and e.has_signal("boss_hp_changed") and e.get("max_hp") != null:
		m._on_boss_hp_changed(int(e.get("hp")), int(e.get("max_hp")), bool(e.get("phase2")), String(m._boss_name_label.text))
