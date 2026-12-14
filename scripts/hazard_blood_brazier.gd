extends Node2D

# Blood-Oil Brazier (血油火盆): slash or shoot with Sword Wave to shatter in a crimson flame blast + 4.0s burning pool!
enum State { INTACT, BURNING }

var _state: State = State.INTACT
var _burn_timer: float = 0.0
var _burn_tick: float = 0.0
var _visual_root: Node2D
var _flame_poly: Polygon2D
var _fire_zone: Node2D
var _light: PointLight2D

func _ready() -> void:
	add_to_group("damageable")
	z_index = 4

	_visual_root = Node2D.new()
	add_child(_visual_root)

	# Iron tripod pedestal
	var stand := Polygon2D.new()
	stand.polygon = PackedVector2Array([
		Vector2(-10.0, 0.0),
		Vector2(-5.0, -14.0),
		Vector2(5.0, -14.0),
		Vector2(10.0, 0.0),
		Vector2(6.0, 0.0),
		Vector2(2.0, -10.0),
		Vector2(-2.0, -10.0),
		Vector2(-6.0, 0.0),
	])
	stand.color = Color(0.22, 0.18, 0.26, 1.0)
	_visual_root.add_child(stand)

	# Crimson blood-oil iron bowl
	var bowl := Polygon2D.new()
	bowl.polygon = PackedVector2Array([
		Vector2(-14.0, -24.0),
		Vector2(14.0, -24.0),
		Vector2(10.0, -13.0),
		Vector2(-10.0, -13.0),
	])
	bowl.color = Color(0.36, 0.16, 0.24, 1.0)
	_visual_root.add_child(bowl)

	# Glowing crimson-amber blood oil surface
	var oil := ColorRect.new()
	oil.position = Vector2(-11.0, -25.0)
	oil.size = Vector2(22.0, 3.0)
	oil.color = Color(0.95, 0.20, 0.28, 0.95)
	_visual_root.add_child(oil)

	# Flickering crimson flame core
	_flame_poly = Polygon2D.new()
	_flame_poly.polygon = PackedVector2Array([
		Vector2(-9.0, -24.0),
		Vector2(-5.0, -36.0),
		Vector2(0.0, -44.0),
		Vector2(5.0, -35.0),
		Vector2(9.0, -24.0),
	])
	_flame_poly.color = Color(1.0, 0.30, 0.22, 0.94)
	_flame_poly.material = CombatJuice.get_additive_material()
	_visual_root.add_child(_flame_poly)

	var ltex := CombatJuice.get_radial_light_texture()
	if is_instance_valid(ltex):
		_light = PointLight2D.new()
		_light.position = Vector2(0.0, -28.0)
		_light.texture = ltex
		_light.texture_scale = 1.5
		_light.color = Color(1.0, 0.28, 0.22)
		_light.energy = 1.2
		_visual_root.add_child(_light)

func get_hit_center() -> Vector2:
	return global_position + Vector2(0.0, -20.0)

func take_damage(_amount: int, _knockback: Vector2, _is_crit: bool = false) -> void:
	if _state != State.INTACT:
		return
	_detonate()

func _detonate() -> void:
	_state = State.BURNING
	_burn_timer = 4.0
	_burn_tick = 0.40
	if is_in_group("damageable"):
		remove_from_group("damageable")
	_visual_root.visible = false

	var center := global_position + Vector2(0.0, -14.0)
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(center, 8.0, 88.0, Color(1.0, 0.24, 0.28, 0.96), 0.28, effects, 4.5, 0.40)
		CombatJuice.spawn_ground_pillar(global_position, 68.0, 32.0, Color(1.0, 0.28, 0.22, 0.92), 0.30, effects)
		CombatJuice.spawn_flash_light(center, Color(1.0, 0.26, 0.22), 2.5, 2.5, 0.32, effects)
		CombatJuice.spawn_hit_sparks(center, Vector2.UP, Color(1.0, 0.38, 0.26), 24, effects)
		CombatJuice.spawn_callout(center + Vector2(0.0, -18.0), "血油爆燃!", Color(1.0, 0.42, 0.28), effects)

	CombatJuice.shake(6.8, Vector2.UP)
	CombatJuice.hitstop(0.055, 0.04)
	CombatJuice.play_sfx("execute_boom", 0.12, -3.0)
	CombatEventBus.on_hazard_triggered(center, effects)

	var p := get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and p.has_method("_gain_soul_flame"):
		p._gain_soul_flame(20.0)

	# Chain-reaction detonation on nearby non-enemy hazards (other braziers / pillars / chandeliers)
	for other in get_tree().get_nodes_in_group("damageable"):
		if other == self or not is_instance_valid(other) or other.is_in_group("enemies") or other.is_in_group("cursed_shrines") or other.is_in_group("training_dummy"):
			continue
		if other is Node2D:
			var o_pos: Vector2 = other.get_hit_center() if other.has_method("get_hit_center") else (other as Node2D).global_position
			if o_pos.distance_to(center) <= 95.0 and other.has_method("take_damage"):
				var push_x := 1.0 if o_pos.x >= center.x else -1.0
				other.take_damage(50, Vector2(push_x * 180.0, -120.0), true)

	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		var n2d := node as Node2D
		if n2d.global_position.distance_to(center) <= 85.0:
			var enemy_pos := n2d.global_position
			var push_x := 1.0 if enemy_pos.x >= center.x else -1.0
			var was_alive := not bool(node.get("_is_dead")) if ("_is_dead" in node) else true
			var hm := SettingsManager.get_hazard_damage_mult()
			var target_max_hp := float(node.get("max_hp")) if node.get("max_hp") != null else 100.0
			var raw_dmg := (55.0 + target_max_hp * 0.15) * hm
			if node.is_in_group("bosses"):
				raw_dmg = minf(raw_dmg, 220.0 * hm)
			if node.has_method("take_damage"):
				node.take_damage(int(round(raw_dmg)), Vector2(push_x * 200.0, -165.0), true)
			var now_dead := (not is_instance_valid(node)) or (bool(node.get("_is_dead")) if ("_is_dead" in node) else false)
			if not now_dead and node.has_method("take_posture_damage"):
				node.take_posture_damage(28.0 * hm * CombatEventBus.get_posture_mult())
			if was_alive and now_dead and is_instance_valid(effects):
				CombatJuice.bonus_souls += 5
				CombatJuice.spawn_callout(enemy_pos, "血油击杀! +5魂", Color(1.0, 0.84, 0.25), effects)

	# Spawn 4.0s crimson burning ground fire zone
	_fire_zone = Node2D.new()
	add_child(_fire_zone)
	var glow := ColorRect.new()
	glow.position = Vector2(-62.0, -6.0)
	glow.size = Vector2(124.0, 6.0)
	glow.color = Color(1.0, 0.24, 0.26, 0.80)
	glow.material = CombatJuice.get_additive_material()
	_fire_zone.add_child(glow)

	var sparks := CPUParticles2D.new()
	sparks.position = Vector2(0.0, -4.0)
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(56.0, 4.0)
	sparks.amount = 22
	sparks.lifetime = 0.50
	sparks.direction = Vector2.UP
	sparks.spread = 24.0
	sparks.initial_velocity_min = 24.0
	sparks.initial_velocity_max = 60.0
	sparks.gravity = Vector2(0.0, -18.0)
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 4.0
	sparks.material = CombatJuice.get_additive_material()
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.65, 1.0))
	grad.add_point(0.4, Color(1.0, 0.25, 0.22, 0.9))
	grad.set_color(grad.get_point_count() - 1, Color(0.65, 0.08, 0.14, 0.0))
	sparks.color_ramp = grad
	_fire_zone.add_child(sparks)

func _physics_process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if _state == State.INTACT:
		if is_instance_valid(_flame_poly):
			_flame_poly.scale = Vector2(1.0 + sin(t * 11.0 + global_position.x) * 0.08, 1.0 + cos(t * 9.0) * 0.12)
		if is_instance_valid(_light):
			_light.energy = 1.15 + sin(t * 10.0) * 0.15
	elif _state == State.BURNING:
		_burn_timer -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.45
			for node in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(node):
					var n2d := node as Node2D
					if absf(n2d.global_position.x - global_position.x) <= 64.0 and absf(n2d.global_position.y - global_position.y) <= 44.0:
						if node.has_method("take_damage"):
							node.take_damage(int(round(12.0 * SettingsManager.get_hazard_damage_mult())), Vector2(0.0, -30.0), false)
		if _burn_timer <= 0.6 and is_instance_valid(_fire_zone):
			_fire_zone.modulate.a = clampf(_burn_timer / 0.6, 0.0, 1.0)
		if _burn_timer <= 0.0:
			queue_free()
