extends Node2D

# Hanging Soul-Fire Chandelier: slash or shoot with Sword Wave to snap the chain, dropping an AoE explosion + burning fire pool!
enum State { HANGING, FALLING, BURNING }

var anchor_y: float = 0.0
var _state: State = State.HANGING
var _fall_vel: float = 0.0
var _burn_timer: float = 0.0
var _burn_tick: float = 0.0
var _chain: Line2D
var _brazier: Node2D
var _fire_zone: Node2D
var _light: PointLight2D
var _telegraph_line: Line2D

func _ready() -> void:
	var _xmas_haz_tint := Color(1.0, 0.90, 0.56)
	modulate = _xmas_haz_tint
	add_to_group("damageable")
	z_index = 4

	_chain = Line2D.new()
	_chain.width = 2.0
	_chain.default_color = Color(0.56, 0.54, 0.65, 0.9)
	_chain.points = PackedVector2Array([Vector2(0.0, anchor_y - global_position.y), Vector2(0.0, -6.0)])
	add_child(_chain)

	_brazier = Node2D.new()
	add_child(_brazier)

	# Iron bowl
	var bowl := Polygon2D.new()
	bowl.polygon = PackedVector2Array([
		Vector2(-14.0, -4.0),
		Vector2(14.0, -4.0),
		Vector2(9.0, 7.0),
		Vector2(-9.0, 7.0),
	])
	bowl.color = Color(0.30, 0.25, 0.36, 1.0)
	_brazier.add_child(bowl)

	# Glowing soul-fire flame core
	var flame := Polygon2D.new()
	flame.polygon = PackedVector2Array([
		Vector2(-10.0, -4.0),
		Vector2(-5.0, -16.0),
		Vector2(0.0, -22.0),
		Vector2(6.0, -14.0),
		Vector2(10.0, -4.0),
	])
	flame.color = Color(1.0, 0.56, 0.20, 0.95)
	flame.material = CombatJuice.get_additive_material()
	_brazier.add_child(flame)

	var ltex := CombatJuice.get_radial_light_texture()
	if is_instance_valid(ltex):
		_light = PointLight2D.new()
		_light.texture = ltex
		_light.texture_scale = 1.4
		_light.color = Color(1.0, 0.58, 0.22)
		_light.energy = 1.15
		_brazier.add_child(_light)

func take_damage(_amount: int, _knockback: Vector2, _is_crit: bool = false) -> void:
	if _state != State.HANGING:
		return
	_state = State.FALLING
	if is_in_group("damageable"):
		remove_from_group("damageable")
	_chain.visible = false
	_fall_vel = 60.0
	_telegraph_line = Line2D.new()
	_telegraph_line.width = 2.0
	_telegraph_line.default_color = Color(1.0, 0.32, 0.22, 0.72)
	_telegraph_line.points = PackedVector2Array([Vector2(-44.0, 326.0 - global_position.y), Vector2(44.0, 326.0 - global_position.y)])
	_telegraph_line.material = CombatJuice.get_additive_material()
	add_child(_telegraph_line)
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_hit_sparks(global_position + Vector2(0.0, -10.0), Vector2.UP, Color(1.0, 0.85, 0.38), 10, effects)
		CombatJuice.spawn_callout(global_position, "吊灯坠落!", Color(1.0, 0.72, 0.28), effects)
	CombatJuice.play_sfx("parry_clang", 0.12, -3.0)

func _physics_process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if _state == State.HANGING:
		_brazier.rotation = sin(t * 2.4 + global_position.x * 0.03) * 0.06
		if is_instance_valid(_light):
			_light.energy = 1.10 + sin(t * 9.0) * 0.12
	elif _state == State.FALLING:
		_fall_vel += 1350.0 * delta
		global_position.y += _fall_vel * delta
		_brazier.rotation += delta * 6.5
		if is_instance_valid(_telegraph_line):
			var floor_dy := 326.0 - global_position.y
			_telegraph_line.set_point_position(0, Vector2(-44.0, floor_dy))
			_telegraph_line.set_point_position(1, Vector2(44.0, floor_dy))

		# Trigger early if hitting an enemy directly below, or on floor (y >= 322)
		var hit_now := global_position.y >= 322.0
		if not hit_now:
			for node in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(node) and (node as Node2D).global_position.distance_to(global_position) <= 28.0:
					hit_now = true
					break
		if hit_now:
			global_position.y = minf(global_position.y, 324.0)
			_detonate()
	elif _state == State.BURNING:
		_burn_timer -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.50
			for node in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(node):
					var n2d := node as Node2D
					if absf(n2d.global_position.x - global_position.x) <= 68.0 and absf(n2d.global_position.y - global_position.y) <= 46.0:
						if node.has_method("take_damage"):
							node.take_damage(int(round(12.0 * SettingsManager.get_hazard_damage_mult())), Vector2(0.0, -35.0), false)
		if _burn_timer <= 0.6 and is_instance_valid(_fire_zone):
			_fire_zone.modulate.a = clampf(_burn_timer / 0.6, 0.0, 1.0)
		if _burn_timer <= 0.0:
			queue_free()

func _detonate() -> void:
	_state = State.BURNING
	_burn_timer = 4.5
	_burn_tick = 0.35
	_brazier.visible = false
	if is_instance_valid(_telegraph_line):
		_telegraph_line.queue_free()
	var floor_pos := Vector2(global_position.x, 326.0)
	global_position = floor_pos

	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(floor_pos, 10.0, 92.0, Color(1.0, 0.55, 0.20, 0.96), 0.30, effects, 4.5, 0.36)
		CombatJuice.spawn_ground_pillar(floor_pos, 72.0, 30.0, Color(1.0, 0.48, 0.18, 0.94), 0.30, effects)
		CombatJuice.spawn_flash_light(floor_pos + Vector2(0.0, -14.0), Color(1.0, 0.52, 0.22), 2.4, 2.4, 0.34, effects)
		CombatJuice.spawn_hit_sparks(floor_pos, Vector2.UP, Color(1.0, 0.62, 0.22), 26, effects)
	CombatJuice.shake(7.2, Vector2.DOWN)
	CombatJuice.hitstop(0.06, 0.04)
	CombatJuice.play_sfx("execute_boom", 0.10, -2.0)
	CombatEventBus.on_hazard_triggered(floor_pos, effects)

	# Heavy AoE damage + posture shred to enemies; tight inner crush zone also poses dodgeable risk to player
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and (node as Node2D).global_position.distance_to(floor_pos) <= 94.0:
			var push_x := 1.0 if (node as Node2D).global_position.x >= floor_pos.x else -1.0
			var hm := SettingsManager.get_hazard_damage_mult()
			if node.has_method("take_damage"):
				node.take_damage(int(round(75.0 * hm)), Vector2(push_x * 180.0, -165.0), true)
			if is_instance_valid(node) and not (bool(node.get("_is_dead")) if ("_is_dead" in node) else false) and node.has_method("take_posture_damage"):
				node.take_posture_damage(32.0 * hm * CombatEventBus.get_posture_mult())
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(p) and p.global_position.distance_to(floor_pos) <= 42.0 and p.has_method("take_damage"):
		var p_push := 1.0 if p.global_position.x >= floor_pos.x else -1.0
		p.take_damage(14, Vector2(p_push * 150.0, -110.0))

	# Leave a burning Soul-Fire pool on the floor
	_fire_zone = Node2D.new()
	add_child(_fire_zone)
	var glow := ColorRect.new()
	glow.position = Vector2(-64.0, -6.0)
	glow.size = Vector2(128.0, 6.0)
	glow.color = Color(1.0, 0.48, 0.18, 0.78)
	glow.material = CombatJuice.get_additive_material()
	_fire_zone.add_child(glow)

	var sparks := CPUParticles2D.new()
	sparks.position = Vector2(0.0, -4.0)
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(58.0, 4.0)
	sparks.amount = 24
	sparks.lifetime = 0.55
	sparks.direction = Vector2.UP
	sparks.spread = 22.0
	sparks.initial_velocity_min = 24.0
	sparks.initial_velocity_max = 62.0
	sparks.gravity = Vector2(0.0, -20.0)
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 4.2
	sparks.material = CombatJuice.get_additive_material()
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.94, 0.72, 1.0))
	grad.add_point(0.4, Color(1.0, 0.45, 0.16, 0.9))
	grad.set_color(grad.get_point_count() - 1, Color(0.85, 0.15, 0.12, 0.0))
	sparks.color_ramp = grad
	_fire_zone.add_child(sparks)
