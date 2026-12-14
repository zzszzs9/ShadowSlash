extends Node2D

# Spiked Iron Portcullis Gate (铁索闸门): slash the counterweight chain lock to drop the guillotine gate for massive crush dmg, then auto-retracts after 3.2s!
enum State { ARMED, DROPPING, LOCKED, RETRACTING }

var _state: State = State.ARMED
var _gate_y_offset: float = -172.0  # Gate bottom starts high overhead
var _drop_vel: float = 0.0
var _lock_timer: float = 0.0
var _uses_left: int = 2
var _alchemist_triggered: bool = false
var _gate_node: Node2D
var _chain: Line2D
var _lock_wheel: Polygon2D
var _lock_light: PointLight2D
var _telegraph_line: Line2D

func _ready() -> void:
	var _xmas_haz_tint := Color(0.96, 0.80, 0.82)
	modulate = _xmas_haz_tint
	add_to_group("damageable")
	z_index = 4

	# Hanging counterweight chain connecting ceiling to interactive lock wheel (around local y = -110, world y = 216)
	_chain = Line2D.new()
	_chain.width = 2.5
	_chain.default_color = Color(0.62, 0.60, 0.72, 0.92)
	_chain.points = PackedVector2Array([Vector2(0.0, -326.0), Vector2(0.0, -110.0)])
	add_child(_chain)

	# Glowing interactive counterweight lock (positioned right at jump-slash / sword-wave height)
	_lock_wheel = Polygon2D.new()
	_lock_wheel.position = Vector2(0.0, -110.0)
	_lock_wheel.polygon = PackedVector2Array([
		Vector2(-10.0, -10.0),
		Vector2(10.0, -10.0),
		Vector2(12.0, 0.0),
		Vector2(10.0, 10.0),
		Vector2(-10.0, 10.0),
		Vector2(-12.0, 0.0),
	])
	_lock_wheel.color = Color(1.0, 0.66, 0.22, 0.96)
	_lock_wheel.material = CombatJuice.get_additive_material()
	add_child(_lock_wheel)

	var ltex := CombatJuice.get_radial_light_texture()
	if is_instance_valid(ltex):
		_lock_light = PointLight2D.new()
		_lock_light.position = Vector2(0.0, -110.0)
		_lock_light.texture = ltex
		_lock_light.texture_scale = 1.15
		_lock_light.color = Color(1.0, 0.64, 0.20)
		_lock_light.energy = 1.05
		add_child(_lock_light)

	# Spiked iron portcullis gate body
	_gate_node = Node2D.new()
	_gate_node.position = Vector2(0.0, _gate_y_offset)
	add_child(_gate_node)

	var top_beam := ColorRect.new()
	top_beam.position = Vector2(-36.0, -120.0)
	top_beam.size = Vector2(72.0, 12.0)
	top_beam.color = Color(0.24, 0.22, 0.30, 1.0)
	_gate_node.add_child(top_beam)

	var bot_beam := ColorRect.new()
	bot_beam.position = Vector2(-36.0, -24.0)
	bot_beam.size = Vector2(72.0, 10.0)
	bot_beam.color = Color(0.28, 0.26, 0.34, 1.0)
	_gate_node.add_child(bot_beam)

	# Vertical iron bars + bottom guillotine spikes
	for bx in [-28.0, -14.0, 0.0, 14.0, 28.0]:
		var bar := ColorRect.new()
		bar.position = Vector2(bx - 2.5, -114.0)
		bar.size = Vector2(5.0, 96.0)
		bar.color = Color(0.46, 0.48, 0.58, 1.0)
		_gate_node.add_child(bar)

		var spike := Polygon2D.new()
		spike.polygon = PackedVector2Array([
			Vector2(bx - 5.0, -14.0),
			Vector2(bx + 5.0, -14.0),
			Vector2(bx, 2.0),
		])
		spike.color = Color(0.86, 0.22, 0.30, 1.0)
		_gate_node.add_child(spike)

func get_hit_center() -> Vector2:
	return global_position + Vector2(0.0, -110.0)

func take_damage(_amount: int, _knockback: Vector2, _is_crit: bool = false) -> void:
	if _state != State.ARMED:
		return
	_state = State.DROPPING
	_drop_vel = 120.0
	if is_in_group("damageable"):
		remove_from_group("damageable")
	_lock_wheel.visible = false
	if is_instance_valid(_lock_light):
		_lock_light.visible = false

	_telegraph_line = Line2D.new()
	_telegraph_line.width = 2.5
	_telegraph_line.default_color = Color(1.0, 0.24, 0.24, 0.85)
	_telegraph_line.points = PackedVector2Array([Vector2(-38.0, 0.0), Vector2(38.0, 0.0)])
	_telegraph_line.material = CombatJuice.get_additive_material()
	add_child(_telegraph_line)

	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_hit_sparks(global_position + Vector2(0.0, -110.0), Vector2.UP, Color(1.0, 0.82, 0.34), 14, effects)
		CombatJuice.spawn_callout(global_position + Vector2(0.0, -126.0), "铁闸断索!", Color(1.0, 0.56, 0.28), effects)
	CombatJuice.play_sfx("parry_clang", 0.08, -2.0)

func _physics_process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if _state == State.ARMED:
		_lock_wheel.rotation = sin(t * 3.0) * 0.18
		if is_instance_valid(_lock_light):
			_lock_light.energy = 0.95 + sin(t * 7.0) * 0.18
	elif _state == State.DROPPING:
		_drop_vel += 1850.0 * delta
		_gate_y_offset = minf(0.0, _gate_y_offset + _drop_vel * delta)
		_gate_node.position.y = _gate_y_offset
		if _gate_y_offset >= 0.0:
			_on_gate_slam()
	elif _state == State.LOCKED:
		_lock_timer -= delta
		if _lock_timer <= 0.0:
			_state = State.RETRACTING
	elif _state == State.RETRACTING:
		_gate_y_offset = maxf(-172.0, _gate_y_offset - 86.0 * delta)
		_gate_node.position.y = _gate_y_offset
		if _gate_y_offset <= -172.0:
			_uses_left -= 1
			if _uses_left > 0:
				_state = State.ARMED
				_lock_wheel.visible = true
				if is_instance_valid(_lock_light):
					_lock_light.visible = true
				if not is_in_group("damageable"):
					add_to_group("damageable")
			else:
				_state = State.LOCKED
				_lock_timer = 9999.0

func _on_gate_slam() -> void:
	_state = State.LOCKED
	_lock_timer = 1.2
	if is_instance_valid(_telegraph_line):
		_telegraph_line.queue_free()

	var slam_pos := global_position
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(slam_pos, 10.0, 90.0, Color(1.0, 0.34, 0.30, 0.95), 0.28, effects, 5.0, 0.32)
		CombatJuice.spawn_hit_sparks(slam_pos, Vector2.UP, Color(1.0, 0.65, 0.34), 28, effects)
	CombatJuice.shake(9.0, Vector2.DOWN)
	CombatJuice.hitstop(0.065, 0.04)
	CombatJuice.trigger_shockwave(slam_pos, 0.04, 0.36)
	CombatJuice.play_sfx("execute_boom", 0.06, -1.0)
	if not _alchemist_triggered:
		_alchemist_triggered = true
		CombatEventBus.on_hazard_triggered(slam_pos, effects)

	var p := get_tree().get_first_node_in_group("player")
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or (bool(node.get("_is_dead")) if ("_is_dead" in node) else false):
			continue
		var n2d := node as Node2D
		if absf(n2d.global_position.x - slam_pos.x) <= 44.0 and n2d.global_position.y >= 150.0:
			var enemy_pos := n2d.global_position
			var push_x := 1.0 if enemy_pos.x >= slam_pos.x else -1.0
			var was_alive := not bool(node.get("_is_dead")) if ("_is_dead" in node) else true
			if node.has_method("break_guard_on_clash"):
				node.break_guard_on_clash()
			var hm := SettingsManager.get_hazard_damage_mult()
			var target_max_hp := float(node.get("max_hp")) if node.get("max_hp") != null else 100.0
			var raw_dmg := (90.0 + target_max_hp * 0.28) * hm
			if node.is_in_group("bosses"):
				raw_dmg = minf(raw_dmg, 220.0 * hm)
			if node.has_method("take_damage"):
				node.take_damage(int(round(raw_dmg)), Vector2(push_x * 160.0, -140.0), true)
			var now_dead := (not is_instance_valid(node)) or (bool(node.get("_is_dead")) if ("_is_dead" in node) else false)
			if not now_dead and node.has_method("take_posture_damage"):
				node.take_posture_damage(45.0 * hm * CombatEventBus.get_posture_mult())
			if was_alive and now_dead and is_instance_valid(effects):
				CombatJuice.bonus_souls += 6
				CombatJuice.spawn_callout(enemy_pos, "铁闸斩首! +6魂", Color(1.0, 0.84, 0.25), effects)
				if is_instance_valid(p) and p.has_method("_gain_soul_flame"):
					p._gain_soul_flame(20.0)
