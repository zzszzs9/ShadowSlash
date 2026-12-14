extends Node2D

# Shadow Echo (幽影回响): translucent clone left behind on Dash/Weapon-Switch/Blood-Pact.
# Mimics the player's next melee attack or Sword Wave after a 0.36s echo delay!
var owner_player: Node = null
var facing: int = 1
var damage_mult: float = 0.65
var lifetime: float = 2.4
var tint_color: Color = Color(0.45, 0.86, 1.0, 0.72)
var detonate_on_finish: bool = false
var decoy_parry_charges: int = 1

var _armed: bool = true
var _executed: bool = false
var _pending_action: String = ""   # "melee" | "wave"
var _pending_dmg: int = 24
var _pending_reach: Vector2 = Vector2(68, 46)
var _pending_color: Color = Color(0.45, 0.90, 1.0, 0.92)
var _trigger_delay: float = -1.0
var _sprite: Sprite2D
var _ring: Line2D
var _age: float = 0.0

const SWORD_WAVE_SCRIPT := preload("res://scripts/sword_wave.gd")

func _ready() -> void:
	add_to_group("shadow_echoes")
	z_index = 9
	var add_mat := CombatJuice.get_additive_material()

	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/player_idle.png")
	_sprite.offset = Vector2(0, -16)
	_sprite.position = Vector2(0, 16)
	_sprite.flip_h = facing < 0
	_sprite.modulate = tint_color
	_sprite.material = add_mat
	add_child(_sprite)

	# Subtle pulsing ground rune ring under the echo
	_ring = Line2D.new()
	_ring.closed = true
	_ring.width = 2.0
	_ring.default_color = Color(tint_color.r, tint_color.g, tint_color.b, 0.72)
	_ring.material = add_mat
	var pts := PackedVector2Array()
	for i in range(12):
		var a := float(i) / 12.0 * TAU
		var r := 16.0 if (i % 2 == 0) else 8.0
		pts.append(Vector2(cos(a) * r, 14.0 + sin(a) * (r * 0.35)))
	_ring.points = pts
	add_child(_ring)

	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(global_position, 4.0, 26.0, tint_color, 0.20, effects, 2.2, 1.0)

func schedule_echo(action_kind: String, base_dmg: int, reach: Vector2, col: Color, delay_sec: float = 0.36) -> bool:
	if not _armed:
		return false
	_armed = false
	_pending_action = action_kind
	_pending_dmg = maxi(8, int(round(float(base_dmg) * damage_mult)))
	_pending_reach = reach
	_pending_color = col
	_trigger_delay = delay_sec

	# Auto-snap facing toward nearest enemy within 165px so echo combos feel smart & satisfying
	var best_enemy: Node2D = null
	var best_dist := 165.0
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node):
			var n2d := node as Node2D
			var d := global_position.distance_to(n2d.global_position)
			if d < best_dist:
				best_dist = d
				best_enemy = n2d
	if is_instance_valid(best_enemy):
		facing = 1 if best_enemy.global_position.x >= global_position.x else -1
		_sprite.flip_h = facing < 0

	# Draw brief tether flash from player to this echo
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects) and is_instance_valid(owner_player):
		CombatJuice.spawn_blink_line((owner_player as Node2D).global_position, global_position, Color(tint_color.r, tint_color.g, tint_color.b, 0.65), 3.0, 0.22, effects)
	modulate.a = 1.0
	_sprite.texture = preload("res://assets/sprites/player_windup.png")
	_sprite.modulate = Color(1.0, 0.95, 0.98, 0.95)
	return true

func _physics_process(delta: float) -> void:
	if _executed:
		return
	_age += delta
	if decoy_parry_charges > 0:
		for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
			if is_instance_valid(proj) and not proj.is_queued_for_deletion() and proj is Node2D and proj.has_method("parry_destroy"):
				if global_position.distance_to((proj as Node2D).global_position) <= 28.0:
					decoy_parry_charges -= 1
					var ef := get_tree().get_first_node_in_group("effects_layer")
					if is_instance_valid(ef):
						proj.parry_destroy(ef)
					else:
						proj.queue_free()
						CombatJuice.play_sfx("parry_clang", 0.08, -2.0)
					if is_instance_valid(ef):
						CombatJuice.spawn_ring_wave(global_position, 6.0, 38.0, Color(1.0, 0.88, 0.36, 0.92), 0.22, ef, 2.6, 1.0)
						CombatJuice.spawn_callout(global_position + Vector2(-24, -26), "❄ 雪橇替身弹反! +12魂焰", Color(1.0, 0.90, 0.38), ef)
					if is_instance_valid(owner_player) and owner_player.has_method("_gain_soul_flame"):
						owner_player._gain_soul_flame(12.0)
					break
	if _trigger_delay > 0.0:
		_trigger_delay -= delta
		_sprite.scale = Vector2(1.0 + sin(_age * 45.0) * 0.08, 1.0 - sin(_age * 45.0) * 0.06)
		if _trigger_delay <= 0.0:
			_execute_echo()
		return

	lifetime -= delta
	_sprite.position.y = 16.0 + sin(_age * 7.0) * 2.0
	if lifetime < 0.4:
		modulate.a = clampf(lifetime / 0.4, 0.0, 1.0)
	if lifetime <= 0.0:
		remove_from_group("shadow_echoes")
		queue_free()

func _execute_echo() -> void:
	if _executed:
		return
	_executed = true
	remove_from_group("shadow_echoes")
	var effects := get_tree().get_first_node_in_group("effects_layer")
	_sprite.texture = preload("res://assets/sprites/player_atk3.png")
	_sprite.scale = Vector2(1.32, 0.80)
	CombatJuice.play_sfx("slash_light", 0.12, -8.5)

	if _pending_action == "wave":
		if is_instance_valid(effects):
			var wave := Node2D.new()
			wave.set_script(SWORD_WAVE_SCRIPT)
			wave.global_position = global_position + Vector2(facing * 18.0, -2.0)
			wave.set("direction", facing)
			wave.set("damage", _pending_dmg)
			wave.set("wave_color", Color(0.52, 0.86, 1.0, 0.95))
			effects.add_child(wave)
			CombatJuice.spawn_ring_wave(global_position, 6.0, 36.0, Color(0.52, 0.86, 1.0, 0.9), 0.20, effects, 2.6, 1.0)
			CombatJuice.spawn_callout(global_position, "幽影剑气!", Color(0.55, 0.92, 1.0), effects)
	else:
		# Echo melee slash burst
		var center := global_position + Vector2(facing * (_pending_reach.x * 0.50), -2.0)
		var hit_rect := Rect2(center - _pending_reach * 0.5, _pending_reach).grow(14.0)
		if is_instance_valid(effects):
			CombatJuice.spawn_slash_beam(center, 0.22 if facing > 0 else (PI - 0.22), _pending_reach.x * 1.45, 18.0, _pending_color, 0.20, effects)
			CombatJuice.spawn_slash_beam(center, -0.22 if facing > 0 else (PI + 0.22), _pending_reach.x * 1.25, 13.0, Color(0.75, 0.42, 1.0, 0.90), 0.18, effects)
			CombatJuice.spawn_hit_sparks(center, Vector2(facing, -0.2), _pending_color, 10, effects)

		var hits := 0
		for node in get_tree().get_nodes_in_group("damageable"):
			if not is_instance_valid(node):
				continue
			var n2d := node as Node2D
			var hc: Vector2 = node.get_hit_center() if node.has_method("get_hit_center") else n2d.global_position
			var target_box := Rect2(hc - Vector2(14.0, 18.0), Vector2(28.0, 36.0))
			if hit_rect.intersects(target_box):
				node.take_damage(_pending_dmg, Vector2(facing * 125.0, -55.0), true)
				hits += 1
		if hits > 0 and is_instance_valid(owner_player):
			if owner_player.has_method("_recover_rally"):
				owner_player._recover_rally(float(hits) * 5.0)
			if owner_player.has_method("_gain_soul_flame"):
				owner_player._gain_soul_flame(float(hits) * 6.0)
			if is_instance_valid(effects):
				CombatJuice.spawn_callout(global_position, "幽影回响!", Color(0.55, 0.92, 1.0), effects)

	# Boon synergy: echo_detonate (影爆裂魂) — AoE shadow rupture + apply Soul Mark!
	if detonate_on_finish and is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(global_position, 8.0, 74.0, Color(0.78, 0.36, 1.0, 0.95), 0.26, effects, 3.6, 1.0)
		CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, Color(0.82, 0.42, 1.0), 16, effects)
		CombatJuice.play_sfx("hit_impact", 0.10, -7.5)
		var d_mult := float(owner_player._get_damage_mult()) if (is_instance_valid(owner_player) and owner_player.has_method("_get_damage_mult")) else 1.0
		if SettingsManager.challenge_trial == "echo_puppeteer" and not CombatJuice.in_dojo_mode:
			d_mult /= 0.55
		var boom_dmg := int(round(48.0 * d_mult))
		var p_mult := CombatEventBus.get_posture_mult(owner_player)
		for node in get_tree().get_nodes_in_group("damageable"):
			if not is_instance_valid(node) or node.is_queued_for_deletion() or (("_is_dead" in node) and bool(node.get("_is_dead"))):
				continue
			if (node as Node2D).global_position.distance_to(global_position) <= 74.0:
				var push_x := 1.0 if (node as Node2D).global_position.x >= global_position.x else -1.0
				node.take_damage(boom_dmg, Vector2(push_x * 130.0, -85.0), true)
				var alive_after := is_instance_valid(node) and not node.is_queued_for_deletion() and not (("_is_dead" in node) and bool(node.get("_is_dead")))
				if alive_after and node.has_method("take_posture_damage"):
					node.take_posture_damage(14.0 * p_mult)
				if alive_after and node.has_method("apply_soul_mark"):
					node.apply_soul_mark()

	# Fade out smoothly after echoing
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	tw.tween_callback(queue_free)
