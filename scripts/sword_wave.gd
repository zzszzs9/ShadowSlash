extends Node2D

var direction: int = 1
var speed: float = 440.0
var lifetime: float = 1.55
var damage: int = 38
var wave_color: Color = Color(1.0, 0.34, 0.48, 0.95)
var homing: bool = false
var apply_mark: bool = false
var _hit_ids: Dictionary = {}
var _sprite: Sprite2D
var _core: Polygon2D
var _light: PointLight2D
var _trail: CPUParticles2D
var _echo_timer: float = 0.0
var _age: float = 0.0
var _bounces_left: int = 2

func _ready() -> void:
	var add_mat := CombatJuice.get_additive_material()

	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/skill_wave.png")
	_sprite.flip_h = direction < 0
	_sprite.scale = Vector2(1.38, 1.38)
	_sprite.material = add_mat
	_sprite.modulate = wave_color
	_sprite.z_index = 25
	add_child(_sprite)

	# Glowing inner crescent blade core
	_core = Polygon2D.new()
	var s := float(direction)
	_core.polygon = PackedVector2Array([
		Vector2(-8.0 * s, -22.0),
		Vector2(14.0 * s, -12.0),
		Vector2(20.0 * s, 0.0),
		Vector2(14.0 * s, 12.0),
		Vector2(-8.0 * s, 22.0),
		Vector2(4.0 * s, 9.0),
		Vector2(8.0 * s, 0.0),
		Vector2(4.0 * s, -9.0),
	])
	_core.color = Color(1.0, 0.95, 0.88, 0.92)
	_core.material = add_mat
	_core.z_index = 26
	add_child(_core)

	# Dynamic traveling light illuminating dungeon walls
	var ltex := CombatJuice.get_radial_light_texture()
	if is_instance_valid(ltex):
		_light = PointLight2D.new()
		_light.texture = ltex
		_light.texture_scale = 1.35
		_light.color = wave_color
		_light.energy = 1.25
		add_child(_light)

	# Continuous additive ember trail
	_trail = CPUParticles2D.new()
	_trail.emitting = true
	_trail.amount = 22
	_trail.lifetime = 0.24
	_trail.direction = Vector2(-float(direction), 0.0)
	_trail.spread = 32.0
	_trail.initial_velocity_min = 45.0
	_trail.initial_velocity_max = 110.0
	_trail.gravity = Vector2(0.0, 30.0)
	_trail.scale_amount_min = 1.6
	_trail.scale_amount_max = 3.4
	_trail.material = add_mat
	_trail.z_index = 24
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.96, 0.88, 1.0))
	grad.add_point(0.35, wave_color)
	grad.set_color(grad.get_point_count() - 1, Color(wave_color.r, wave_color.g, wave_color.b, 0.0))
	_trail.color_ramp = grad
	add_child(_trail)

func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
	if homing:
		var best_y := position.y
		var best_dist := 280.0
		for h_node in get_tree().get_nodes_in_group("damageable"):
			if not is_instance_valid(h_node) or h_node.is_queued_for_deletion() or _hit_ids.has(h_node.get_instance_id()):
				continue
			if (("_is_dead" in h_node) and bool(h_node.get("_is_dead"))) or (("is_dead" in h_node) and bool(h_node.get("is_dead"))):
				continue
			var h2d := h_node as Node2D
			var h_pos: Vector2 = h_node.get_hit_center() if h_node.has_method("get_hit_center") else h2d.global_position
			var dx := (h_pos.x - global_position.x) * float(direction)
			var d := h_pos.distance_to(global_position)
			if dx >= -24.0 and d < best_dist:
				best_dist = d
				best_y = h_pos.y
		position.y = clampf(move_toward(position.y, best_y, 175.0 * delta), 64.0, 316.0)
	if CombatJuice.mirror_walls_active and _bounces_left > 0:
		if (direction > 0 and global_position.x >= CombatJuice.arena_right_x - 22.0) or (direction < 0 and global_position.x <= 22.0):
			_bounces_left -= 1
			direction = -direction
			global_position.x = clampf(global_position.x, 24.0, CombatJuice.arena_right_x - 24.0)
			damage = int(round(float(damage) * 1.35))
			lifetime = maxf(lifetime, 0.72)
			_hit_ids.clear()
			wave_color = Color(0.42, 0.96, 1.0, 0.98)
			_sprite.flip_h = direction < 0
			_sprite.modulate = wave_color
			var s := float(direction)
			_core.polygon = PackedVector2Array([
				Vector2(-8.0 * s, -22.0), Vector2(14.0 * s, -12.0), Vector2(20.0 * s, 0.0),
				Vector2(14.0 * s, 12.0), Vector2(-8.0 * s, 22.0), Vector2(4.0 * s, 9.0),
				Vector2(8.0 * s, 0.0), Vector2(4.0 * s, -9.0),
			])
			if is_instance_valid(_light):
				_light.color = wave_color
			if is_instance_valid(_trail):
				_trail.direction = Vector2(-float(direction), 0.0)
			var effects := get_parent()
			if is_instance_valid(effects):
				CombatJuice.spawn_ring_wave(global_position, 8.0, 48.0, Color(0.45, 0.96, 1.0, 0.95), 0.22, effects, 3.2, 1.2)
				CombatJuice.spawn_hit_sparks(global_position, Vector2(direction, 0.0), Color(0.55, 0.96, 1.0), 14, effects)
				CombatJuice.spawn_callout(global_position, "镜面折射 +35%!", Color(0.45, 0.96, 1.0), effects)
			CombatJuice.play_sfx("parry_clang", 0.10, -3.0)
	lifetime -= delta
	_age += delta
	_echo_timer -= delta
	if lifetime <= 0.0:
		queue_free()
		return

	var pulse := 1.0 + sin(_age * 38.0) * 0.08
	_sprite.scale = Vector2(1.38 * pulse, 1.38 * pulse)
	_core.scale = Vector2(pulse, pulse)

	if _echo_timer <= 0.0 and is_instance_valid(get_parent()):
		_echo_timer = 0.032
		CombatJuice.spawn_afterimage(_sprite, get_parent(), Color(wave_color.r, wave_color.g, wave_color.b, 0.45))

	if lifetime < 0.22:
		var a := clampf(lifetime / 0.22, 0.0, 1.0)
		_sprite.modulate.a = a
		_core.modulate.a = a
		if is_instance_valid(_light):
			_light.energy = 1.25 * a

	for node in get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if (("_is_dead" in node) and bool(node.get("_is_dead"))) or (("is_dead" in node) and bool(node.get("is_dead"))):
			continue
		var id := node.get_instance_id()
		if _hit_ids.has(id):
			continue
		var n2d := node as Node2D
		var target_pos: Vector2 = node.get_hit_center() if node.has_method("get_hit_center") else n2d.global_position
		if target_pos.distance_to(global_position) <= 38.0:
			_hit_ids[id] = true
			node.take_damage(damage, Vector2(direction * 220.0, -90.0), true)
			var alive_after := is_instance_valid(node) and not node.is_queued_for_deletion() and not (("_is_dead" in node) and bool(node.get("_is_dead"))) and not (("is_dead" in node) and bool(node.get("is_dead")))
			if apply_mark and alive_after and node.has_method("apply_soul_mark"):
				node.apply_soul_mark()
			CombatJuice.add_style_points("skill", 18.0)
			if alive_after and node.has_method("take_posture_damage"):
				var shred := CombatEventBus.get_sword_wave_posture_shred(damage)
				if shred > 0.0:
					node.take_posture_damage(shred * CombatEventBus.get_posture_mult())
			var effects := get_parent()
			CombatJuice.spawn_slash_beam(n2d.global_position, randf_range(-0.65, 0.65), 68.0, 14.0, wave_color, 0.16, effects)
			CombatJuice.spawn_hit_sparks(n2d.global_position, Vector2(direction, -0.3), wave_color, 12, effects)
			CombatJuice.hitstop(0.035, 0.08)
			CombatJuice.shake(4.2, Vector2(direction, 0))
			CombatJuice.play_sfx("crit_impact", 0.14, -4.0)
