extends Node2D

# Interactive Christmas Gift Box Hazard (圣诞惊喜礼盒)
# Player melee/wave opens it:
# - 45%: +12 bonus souls
# - 35%: +28 soul flame
# - 20%: 0.85s fuse knockable gift bomb (60 dmg + 25 posture to enemies; never instant-explodes!)

var _opened: bool = false
var _armed_bomb: bool = false
var _fuse_timer: float = 0.0
var _idle_t: float = 0.0
var _vel: Vector2 = Vector2.ZERO
var _spr: Sprite2D = null
var _fuse_lbl: Label = null

const GIFT_TEX := preload("res://assets/sprites/xmas/prop_gift_box.png")
const BOMB_RADIUS := 128.0
const BOMB_FUSE_MAX := 0.85

func _ready() -> void:
	add_to_group("hazards")
	add_to_group("xmas_gift_boxes")
	z_index = 6
	_idle_t = RunRng.fx().randf() * TAU

	_spr = Sprite2D.new()
	_spr.texture = GIFT_TEX
	_spr.position = Vector2(0, -12)
	add_child(_spr)

	_fuse_lbl = Label.new()
	_fuse_lbl.position = Vector2(-24, -36)
	_fuse_lbl.size = Vector2(48, 16)
	_fuse_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fuse_lbl.add_theme_font_size_override("font_size", 9)
	_fuse_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	_fuse_lbl.text = "❄ 礼盒"
	add_child(_fuse_lbl)

func trigger_by_player(hit_dir: float = 1.0) -> void:
	if _armed_bomb:
		# Knock the armed gift bomb toward enemies with crisp squash & stretch!
		_vel = Vector2(hit_dir * 260.0, -90.0)
		if is_instance_valid(_spr):
			_spr.scale = Vector2(1.36, 0.72)
		CombatJuice.play_sfx("hit_impact", 0.08, -3.0)
		var ef_k := get_tree().get_first_node_in_group("effects_layer")
		if is_instance_valid(ef_k):
			CombatJuice.spawn_hit_sparks(global_position + Vector2(0, -10), Vector2(hit_dir, -0.4), Color(1.0, 0.78, 0.34), 8, ef_k)
		return
	if _opened:
		return
	_opened = true
	CombatJuice.play_sfx("gift_burst", 0.06, -2.0)
	var ef := get_tree().get_first_node_in_group("effects_layer")
	var player := get_tree().get_first_node_in_group("player")
	CombatEventBus.on_hazard_triggered(global_position, ef, true)

	var roll := RunRng.loot().randf()
	if roll < 0.45:
		CombatJuice.bonus_souls += 12
		if is_instance_valid(ef):
			CombatJuice.spawn_hit_sparks(global_position + Vector2(0, -10), Vector2(0, -1), Color(1.0, 0.86, 0.36), 14, ef)
			CombatJuice.spawn_callout(global_position + Vector2(-28, -32), "❄ 礼盒! +12 灵魂", Color(1.0, 0.88, 0.38), ef)
		queue_free()
	elif roll < 0.80:
		if is_instance_valid(player) and player.has_method("_gain_soul_flame"):
			player._gain_soul_flame(28.0)
		if is_instance_valid(ef):
			CombatJuice.spawn_hit_sparks(global_position + Vector2(0, -10), Vector2(0, -1), Color(0.45, 0.94, 1.0), 14, ef)
			CombatJuice.spawn_callout(global_position + Vector2(-28, -32), "❄ 礼盒! +28 魂焰", Color(0.52, 0.94, 1.0), ef)
		queue_free()
	else:
		# 0.85s fuse knockable bomb — safe, readable, rewarding!
		_armed_bomb = true
		_fuse_timer = BOMB_FUSE_MAX
		_vel = Vector2(hit_dir * 165.0, -70.0)
		if is_instance_valid(_spr):
			_spr.scale = Vector2(1.32, 0.74)
		if is_instance_valid(_fuse_lbl):
			_fuse_lbl.text = "💥 0.8s!"
			_fuse_lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.36))
		if is_instance_valid(ef):
			CombatJuice.spawn_callout(global_position + Vector2(-34, -36), "❄ 礼盒炸弹! 可击飞!", Color(1.0, 0.42, 0.36), ef)
		queue_redraw()

func _draw() -> void:
	if not _armed_bomb:
		return
	var prog := clampf(1.0 - (_fuse_timer / BOMB_FUSE_MAX), 0.0, 1.0)
	var pulse := 0.55 + 0.35 * sin(_fuse_timer * 24.0) if not SettingsManager.reduced_screen_fx else 0.55
	var center := Vector2(0.0, -10.0)
	# Outer blast radius telegraph ring (128px)
	var ring_col := Color(1.0, 0.30, 0.34, 0.28 + 0.30 * prog)
	draw_arc(center, BOMB_RADIUS, 0.0, TAU, 36, ring_col, 1.5, false)
	# Expanding inner fill ring tracking fuse countdown
	draw_arc(center, BOMB_RADIUS * prog, 0.0, TAU, 28, Color(1.0, 0.72, 0.28, 0.36 * pulse), 2.0, false)

func _physics_process(delta: float) -> void:
	if not _armed_bomb:
		if not _opened and is_instance_valid(_spr) and not SettingsManager.reduced_screen_fx:
			_idle_t += delta * 2.6
			var bob := sin(_idle_t)
			_spr.position.y = -12.0 + bob * 1.4
			_spr.scale = Vector2(1.0 + bob * 0.03, 1.0 - bob * 0.03)
		return
	_fuse_timer -= delta
	_vel.y += 420.0 * delta
	global_position += _vel * delta
	global_position.x = clampf(global_position.x, 36.0, CombatJuice.arena_right_x - 36.0)
	if global_position.y > 322.0:
		global_position.y = 322.0
		_vel.y = -absf(_vel.y) * 0.35
		_vel.x *= 0.82
		if is_instance_valid(_spr):
			_spr.scale = Vector2(1.18, 0.84)
	if is_instance_valid(_spr):
		_spr.scale = _spr.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))
		if not SettingsManager.reduced_screen_fx:
			_spr.rotation += clampf(_vel.x * 0.018, -6.0, 6.0) * delta
			_spr.modulate = Color(1.0, 0.45, 0.45) if int(_fuse_timer * 18.0) % 2 == 0 else Color(1.0, 0.95, 0.85)
		else:
			_spr.modulate = Color(1.0, 0.65, 0.55)
	if is_instance_valid(_fuse_lbl):
		_fuse_lbl.text = "💥 %.1fs" % maxf(0.0, _fuse_timer)
	queue_redraw()
	if _fuse_timer <= 0.0:
		_explode_bomb()

func _explode_bomb() -> void:
	_armed_bomb = false
	CombatJuice.play_sfx("execute_boom", 0.06, -2.0)
	CombatJuice.shake(5.5, Vector2(0, -1))
	var ef := get_tree().get_first_node_in_group("effects_layer")
	var player := get_tree().get_first_node_in_group("player")
	var p_mult := float(player._get_damage_mult()) if (is_instance_valid(player) and player.has_method("_get_damage_mult")) else 1.0
	var b_dmg := int(round(60.0 * p_mult))
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(global_position, 10.0, BOMB_RADIUS, Color(1.0, 0.36, 0.32, 0.94), 0.30, ef, 4.5, 1.0)
		CombatJuice.spawn_hit_sparks(global_position, Vector2(0, -1), Color(1.0, 0.84, 0.34), 18, ef)
		CombatJuice.spawn_hit_sparks(global_position, Vector2(0, -1), Color(0.96, 0.24, 0.34), 14, ef)
	var hit_any := false
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and (node as Node2D).global_position.distance_to(global_position) <= BOMB_RADIUS:
			hit_any = true
			var px := 1.0 if (node as Node2D).global_position.x >= global_position.x else -1.0
			if node.has_method("take_damage"):
				node.take_damage(b_dmg, Vector2(px * 180.0, -130.0), true)
			if is_instance_valid(node) and node.has_method("take_posture_damage"):
				node.take_posture_damage(25.0 * CombatEventBus.get_posture_mult(player))
	if hit_any:
		CombatJuice.hitstop(0.035)
	queue_free()
