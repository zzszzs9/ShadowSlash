extends Node2D

# Floor Blood-Iron Spikes: damages both players and enemies; knocking enemies into spikes triggers environmental kill bonuses!
var spike_width: float = 128.0
var _hit_cooldowns: Dictionary = {}
var _effects_ref: Node = null
var _player_ref: CharacterBody2D = null

func _ready() -> void:
	var _xmas_haz_tint := Color(0.72, 0.92, 1.0)
	modulate = _xmas_haz_tint
	z_index = 2
	var half_w := spike_width * 0.5
	# Dark iron base strip
	var base := ColorRect.new()
	base.position = Vector2(-half_w, -4.0)
	base.size = Vector2(spike_width, 6.0)
	base.color = Color(0.18, 0.14, 0.22, 1.0)
	add_child(base)

	# Crisp jagged pixel spikes with crimson tips
	var count := int(spike_width / 12.0)
	var step := spike_width / float(maxi(1, count))
	for i in range(count):
		var sx := -half_w + float(i) * step
		var tri := Polygon2D.new()
		tri.polygon = PackedVector2Array([
			Vector2(sx + 1.0, -3.0),
			Vector2(sx + step * 0.5, -17.0),
			Vector2(sx + step - 1.0, -3.0),
		])
		tri.color = Color(0.68, 0.72, 0.82, 1.0)
		add_child(tri)

		var tip := Polygon2D.new()
		tip.polygon = PackedVector2Array([
			Vector2(sx + step * 0.34, -9.0),
			Vector2(sx + step * 0.5, -17.0),
			Vector2(sx + step * 0.66, -9.0),
		])
		tip.color = Color(0.92, 0.20, 0.30, 0.95)
		add_child(tip)

func _physics_process(delta: float) -> void:
	var expired: Array = []
	for k in _hit_cooldowns.keys():
		_hit_cooldowns[k] = float(_hit_cooldowns[k]) - delta
		if float(_hit_cooldowns[k]) <= 0.0:
			expired.append(k)
	for k in expired:
		_hit_cooldowns.erase(k)

	if not is_instance_valid(_effects_ref):
		_effects_ref = get_tree().get_first_node_in_group("effects_layer")
	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as CharacterBody2D

	var half_w := spike_width * 0.5
	var hazard_rect := Rect2(global_position + Vector2(-half_w + 4.0, -24.0), Vector2(spike_width - 8.0, 26.0))
	var effects := _effects_ref

	# 1. Check enemies (high reward for knocking/luring enemies onto spikes!)
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or (bool(node.get("_is_dead")) if ("_is_dead" in node) else false):
			continue
		var id := node.get_instance_id()
		if _hit_cooldowns.has(id):
			continue
		var n2d := node as Node2D
		if hazard_rect.has_point(n2d.global_position + Vector2(0.0, 12.0)):
			_hit_cooldowns[id] = 0.45
			var hit_pos := n2d.global_position
			var was_alive := not bool(node.get("_is_dead")) if ("_is_dead" in node) else true
			if node.has_method("take_damage"):
				node.take_damage(int(round(45.0 * SettingsManager.get_hazard_damage_mult())), Vector2(randf_range(-60.0, 60.0), -175.0), true)
			if is_instance_valid(effects):
				CombatJuice.spawn_hit_sparks(hit_pos, Vector2.UP, Color(1.0, 0.25, 0.38), 14, effects)
				var now_dead := (not is_instance_valid(node)) or (bool(node.get("_is_dead")) if ("_is_dead" in node) else false)
				if was_alive and now_dead:
					CombatJuice.bonus_souls += 5
					CombatJuice.spawn_callout(hit_pos, "地形击杀! +5魂", Color(1.0, 0.84, 0.25), effects)
					if is_instance_valid(_player_ref) and _player_ref.has_method("_gain_soul_flame"):
						_player_ref._gain_soul_flame(16.0)
				else:
					CombatJuice.spawn_callout(hit_pos, "地刺穿刺!", Color(1.0, 0.42, 0.36), effects)
			CombatJuice.play_sfx("crit_impact", 0.14, -4.0)

	# 2. Check player (dashing/invulnerable safely passes over spikes)
	if is_instance_valid(_player_ref):
		var pid := _player_ref.get_instance_id()
		if not _hit_cooldowns.has(pid) and hazard_rect.has_point(_player_ref.global_position + Vector2(0.0, 12.0)):
			_hit_cooldowns[pid] = 0.65
			var p_facing_val: Variant = _player_ref.get("facing")
			var p_facing: float = float(p_facing_val) if p_facing_val != null else 1.0
			_player_ref.take_damage(14, Vector2(-p_facing * 120.0, -220.0))
