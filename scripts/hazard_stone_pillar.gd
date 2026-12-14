extends Node2D

# Cracked Stone Pillar (碎裂石柱): 2 light hits or 1 heavy/crit hit to topple in strike direction, crushing enemies & chain-detonating hazards!
enum State { STANDING, FALLING, RUBBLE }

var _state: State = State.STANDING
var _hits_left: int = 2
var _fall_dir: float = 1.0
var _fall_progress: float = 0.0
var _rubble_timer: float = 0.0
var _pillar_pivot: Node2D
var _crack_line: Line2D
var _shaft: Polygon2D

func _ready() -> void:
	var _xmas_haz_tint := Color(0.76, 0.92, 1.0)
	modulate = _xmas_haz_tint
	add_to_group("damageable")
	z_index = 3

	_pillar_pivot = Node2D.new()
	add_child(_pillar_pivot)

	# Base plinth
	var base := ColorRect.new()
	base.position = Vector2(-15.0, -8.0)
	base.size = Vector2(30.0, 8.0)
	base.color = Color(0.28, 0.27, 0.34, 1.0)
	_pillar_pivot.add_child(base)

	# Tall gothic stone shaft (24x92)
	_shaft = Polygon2D.new()
	_shaft.polygon = PackedVector2Array([
		Vector2(-11.0, -8.0),
		Vector2(11.0, -8.0),
		Vector2(10.0, -90.0),
		Vector2(-10.0, -90.0),
	])
	_shaft.color = Color(0.42, 0.40, 0.48, 1.0)
	_pillar_pivot.add_child(_shaft)

	# Capital crown
	var cap := ColorRect.new()
	cap.position = Vector2(-14.0, -96.0)
	cap.size = Vector2(28.0, 7.0)
	cap.color = Color(0.32, 0.30, 0.38, 1.0)
	_pillar_pivot.add_child(cap)

	# Fissure crack line (glows crimson after 1st hit)
	_crack_line = Line2D.new()
	_crack_line.width = 2.0
	_crack_line.default_color = Color(0.14, 0.12, 0.18, 0.9)
	_crack_line.points = PackedVector2Array([
		Vector2(-9.0, -26.0),
		Vector2(-2.0, -34.0),
		Vector2(5.0, -30.0),
		Vector2(10.0, -40.0),
	])
	_pillar_pivot.add_child(_crack_line)

func get_hit_center() -> Vector2:
	return global_position + Vector2(0.0, -45.0)

func take_damage(amount: int, knockback: Vector2, is_crit: bool = false) -> void:
	if _state != State.STANDING:
		return
	var dir := 1.0
	if absf(knockback.x) > 5.0:
		dir = 1.0 if knockback.x > 0.0 else -1.0
	else:
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if is_instance_valid(p):
			dir = 1.0 if global_position.x >= p.global_position.x else -1.0

	if is_crit or amount >= 42 or absf(knockback.x) >= 165.0:
		_hits_left = 0
	else:
		_hits_left -= 1
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if _hits_left > 0:
		_pillar_pivot.rotation = dir * 0.10
		_crack_line.width = 3.0
		_crack_line.default_color = Color(1.0, 0.36, 0.24, 0.95)
		_shaft.color = Color(0.48, 0.42, 0.46, 1.0)
		if is_instance_valid(effects):
			CombatJuice.spawn_hit_sparks(global_position + Vector2(0.0, -34.0), Vector2(dir, -0.5), Color(0.82, 0.78, 0.74), 12, effects)
			CombatJuice.spawn_callout(global_position + Vector2(0.0, -76.0), "石柱龟裂! 再斩倒塌!", Color(1.0, 0.78, 0.34), effects)
		CombatJuice.shake(3.5, Vector2(dir, 0.0))
		CombatJuice.play_sfx("parry_clang", 0.12, -3.0)
	else:
		_state = State.FALLING
		_fall_dir = dir
		_fall_progress = 0.0
		if is_in_group("damageable"):
			remove_from_group("damageable")
		if is_instance_valid(effects):
			CombatJuice.spawn_hit_sparks(global_position + Vector2(0.0, -34.0), Vector2(dir, -0.4), Color(1.0, 0.72, 0.36), 16, effects)
			CombatJuice.spawn_callout(global_position + Vector2(0.0, -82.0), "石柱倾塌!", Color(1.0, 0.62, 0.26), effects)
		CombatJuice.play_sfx("parry_clang", 0.08, -1.0)

func _physics_process(delta: float) -> void:
	if _state == State.FALLING:
		_fall_progress = minf(1.0, _fall_progress + delta / 0.28)
		var eased := _fall_progress * _fall_progress
		_pillar_pivot.rotation = lerpf(_fall_dir * 0.10, _fall_dir * (PI * 0.5), eased)
		if _fall_progress >= 1.0:
			_on_pillar_impact()
	elif _state == State.RUBBLE:
		_rubble_timer -= delta
		if _rubble_timer <= 0.7:
			modulate.a = clampf(_rubble_timer / 0.7, 0.0, 1.0)
		if _rubble_timer <= 0.0:
			queue_free()

func _on_pillar_impact() -> void:
	_state = State.RUBBLE
	_rubble_timer = 2.8
	var impact_center := global_position + Vector2(_fall_dir * 56.0, -8.0)
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(impact_center, 12.0, 96.0, Color(0.92, 0.84, 0.70, 0.92), 0.30, effects, 5.0, 0.34)
		CombatJuice.spawn_hit_sparks(impact_center, Vector2.UP, Color(0.84, 0.78, 0.70), 28, effects)
	CombatJuice.shake(8.5, Vector2.DOWN)
	CombatJuice.hitstop(0.06, 0.04)
	CombatJuice.trigger_shockwave(impact_center, 0.035, 0.34)
	CombatJuice.play_sfx("execute_boom", 0.08, -1.5)
	CombatEventBus.on_hazard_triggered(impact_center, effects)

	var min_x := minf(global_position.x - 10.0, global_position.x + _fall_dir * 114.0)
	var max_x := maxf(global_position.x + 10.0, global_position.x + _fall_dir * 114.0)
	# Chain-trigger hazards (braziers/other pillars) in crushed zone
	for other in get_tree().get_nodes_in_group("damageable"):
		if other == self or not is_instance_valid(other) or other.is_in_group("enemies") or other.is_in_group("cursed_shrines") or other.is_in_group("training_dummy"):
			continue
		if other is Node2D:
			var opos := (other as Node2D).global_position
			if opos.x >= min_x and opos.x <= max_x and absf(opos.y - global_position.y) <= 65.0 and other.has_method("take_damage"):
				other.take_damage(60, Vector2(_fall_dir * 200.0, -140.0), true)

	var p := get_tree().get_first_node_in_group("player")
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or (bool(node.get("_is_dead")) if ("_is_dead" in node) else false):
			continue
		var n2d := node as Node2D
		if n2d.global_position.x >= min_x and n2d.global_position.x <= max_x and n2d.global_position.y >= 230.0:
			var enemy_pos := n2d.global_position
			var was_alive := not bool(node.get("_is_dead")) if ("_is_dead" in node) else true
			if node.has_method("break_guard_on_clash"):
				node.break_guard_on_clash()
			var hm := SettingsManager.get_hazard_damage_mult()
			var target_max_hp := float(node.get("max_hp")) if node.get("max_hp") != null else 100.0
			var raw_dmg := (75.0 + target_max_hp * 0.22) * hm
			if node.is_in_group("bosses"):
				raw_dmg = minf(raw_dmg, 220.0 * hm)
			if node.has_method("take_damage"):
				node.take_damage(int(round(raw_dmg)), Vector2(_fall_dir * 220.0, -185.0), true)
			var now_dead := (not is_instance_valid(node)) or (bool(node.get("_is_dead")) if ("_is_dead" in node) else false)
			if not now_dead and node.has_method("take_posture_damage"):
				node.take_posture_damage(40.0 * hm * CombatEventBus.get_posture_mult())
			if was_alive and now_dead and is_instance_valid(effects):
				CombatJuice.bonus_souls += 5
				CombatJuice.spawn_callout(enemy_pos, "石柱碾杀! +5魂", Color(1.0, 0.84, 0.25), effects)
				if is_instance_valid(p) and p.has_method("_gain_soul_flame"):
					p._gain_soul_flame(18.0)
