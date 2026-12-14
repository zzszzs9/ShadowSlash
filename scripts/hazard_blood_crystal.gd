extends Node2D

# Interactive Blood Crystal Resonator: strike to chain 75% of hit damage + 22 posture damage
# to all enemies within 240px! Safely exits "damageable" group during cooldown.
const CRYSTAL_TEX := preload("res://assets/sprites/prop_blood_crystal.png")
const CHAIN_RADIUS := 240.0
const COOLDOWN_SEC := 4.5

var _cd: float = 0.0
var _pulse_t: float = 0.0
var _sprite: Sprite2D
var _hint: Label

func _ready() -> void:
	add_to_group("damageable")
	z_index = 12

	_sprite = Sprite2D.new()
	_sprite.texture = CRYSTAL_TEX
	_sprite.position = Vector2(0.0, -24.0)
	add_child(_sprite)

	_hint = Label.new()
	_hint.text = "血晶[击打连锁]"
	_hint.position = Vector2(-34.0, -56.0)
	_hint.add_theme_font_size_override("font_size", 8)
	_hint.add_theme_color_override("font_color", Color(1.0, 0.56, 0.68, 0.90))
	add_child(_hint)

func _process(delta: float) -> void:
	_pulse_t += delta
	if _cd > 0.0:
		_cd = maxf(0.0, _cd - delta)
		if _cd <= 0.0 and not is_in_group("damageable"):
			add_to_group("damageable")
		if is_instance_valid(_sprite):
			_sprite.modulate = Color(0.48, 0.42, 0.52, 0.72) if _cd > 0.0 else Color(1.0, 1.0, 1.0, 1.0)
		if is_instance_valid(_hint):
			_hint.visible = (_cd <= 0.0)
	if is_instance_valid(_sprite):
		_sprite.position.y = -24.0 + sin(_pulse_t * 3.4) * 2.5

func get_hit_center() -> Vector2:
	return global_position + Vector2(0.0, -24.0)

func take_damage(amount: int, _knockback: Vector2, is_crit: bool = false) -> void:
	if _cd > 0.0:
		return
	_cd = COOLDOWN_SEC
	if is_in_group("damageable"):
		remove_from_group("damageable")

	var h_mult := SettingsManager.get_hazard_damage_mult()
	var chain_dmg := maxi(16, int(round(float(maxi(amount, 20)) * 0.75 * h_mult)))
	var origin := global_position + Vector2(0.0, -24.0)
	CombatJuice.play_sfx("crystal_pulse", 0.05, -2.0)
	CombatJuice.shake(4.2, Vector2(0.0, -1.0))
	CombatJuice.trigger_shockwave(origin, 0.042, 0.38)
	var ef := get_tree().get_first_node_in_group("effects_layer")
	CombatEventBus.on_hazard_triggered(origin, ef)
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(origin, 8.0, CHAIN_RADIUS, Color(1.0, 0.30, 0.52, 0.90), 0.34, ef, 3.2, 1.0)
		CombatJuice.spawn_flash_light(origin, Color(1.0, 0.44, 0.58), 2.0, 2.0, 0.28, ef)

	var hits := 0
	for en in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(en) and en is Node2D and en.has_method("take_damage"):
			var en_pos: Vector2 = (en as Node2D).global_position
			if origin.distance_to(en_pos) <= CHAIN_RADIUS:
				hits += 1
				var push_dir := (en_pos - origin).normalized()
				en.take_damage(chain_dmg, Vector2(push_dir.x * 165.0, -85.0), is_crit)
				if is_instance_valid(en) and not (bool(en.get("_is_dead")) if ("_is_dead" in en) else false) and en.has_method("take_posture_damage"):
					en.take_posture_damage(22.0 * h_mult)
				if is_instance_valid(ef):
					CombatJuice.spawn_blink_line(origin, en_pos, Color(1.0, 0.42, 0.58, 0.94), 4.5, 0.24, ef)
					CombatJuice.spawn_hit_sparks(en_pos, push_dir, Color(1.0, 0.68, 0.42), 8, ef)

	if is_instance_valid(ef):
		var msg := "✦ 血晶共鸣 · 连锁 %d 敌 (%d伤)!" % [hits, chain_dmg] if hits > 0 else "✦ 血晶共鸣 · 范围内无敌影"
		CombatJuice.spawn_callout(origin + Vector2(-52.0, -24.0), msg, Color(1.0, 0.52, 0.68), ef)
