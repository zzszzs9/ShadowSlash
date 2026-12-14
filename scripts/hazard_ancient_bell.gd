extends Node2D

# Interactive Hanging Ancient Bell: strike with jump slash or sword wave to toll!
# Shatters all enemy projectiles and staggers/shreds posture of all enemies on screen.
var _cd: float = 0.0
var _swing_angle: float = 0.0
var _swing_vel: float = 0.0
var _sprite: Sprite2D
var _hint: Label

func _ready() -> void:
	add_to_group("damageable")
	z_index = 14

	var chain := ColorRect.new()
	chain.position = Vector2(-1, -68)
	chain.size = Vector2(2, 68)
	chain.color = Color(0.55, 0.48, 0.60, 0.85)
	add_child(chain)

	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/prop_ancient_bell.png")
	_sprite.offset = Vector2(0, 12)
	_sprite.position = Vector2(0, -10)
	add_child(_sprite)

	_hint = Label.new()
	_hint.text = "古钟[击打震慑]"
	_hint.position = Vector2(-36, -34)
	_hint.add_theme_font_size_override("font_size", 8)
	_hint.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44, 0.85))
	add_child(_hint)

func _process(delta: float) -> void:
	if _cd > 0.0:
		_cd = maxf(0.0, _cd - delta)
		if _cd <= 0.0 and not is_in_group("damageable"):
			add_to_group("damageable")
		if is_instance_valid(_sprite):
			_sprite.modulate = Color(0.62, 0.62, 0.70, 0.85) if _cd > 0.0 else Color(1.0, 1.0, 1.0, 1.0)
		if is_instance_valid(_hint):
			_hint.visible = (_cd <= 0.0)

	var spring := -_swing_angle * 95.0
	_swing_vel += spring * delta
	_swing_vel *= pow(0.16, delta)
	_swing_angle += _swing_vel * delta
	if is_instance_valid(_sprite):
		_sprite.rotation = _swing_angle

func take_damage(_amount: int, knockback: Vector2, _is_crit: bool = false) -> void:
	if _cd > 0.0:
		return
	_cd = 8.0
	if is_in_group("damageable"):
		remove_from_group("damageable")
	_swing_vel += (1.0 if knockback.x >= 0.0 else -1.0) * 14.0
	CombatJuice.play_sfx("bell_toll", 0.03, 0.0)
	CombatJuice.shake(5.0, Vector2(0, 1))
	CombatJuice.trigger_shockwave(global_position, 0.05, 0.48)
	var ef := get_tree().get_first_node_in_group("effects_layer")
	CombatEventBus.on_hazard_triggered(global_position, ef)
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(global_position, 10.0, 190.0, Color(1.0, 0.86, 0.36, 0.92), 0.42, ef, 3.6, 1.0)
		CombatJuice.spawn_callout(global_position + Vector2(-46, -24), "✦ 古钟长鸣 · 弹道尽碎 & 敌阵震慑！", Color(1.0, 0.88, 0.38), ef)

	for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(proj):
			if proj.has_method("parry_destroy") and is_instance_valid(ef):
				proj.parry_destroy(ef)
			else:
				proj.queue_free()

	for en in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(en):
			if en.has_method("take_posture_damage"):
				en.take_posture_damage(48.0)
			if en.has_method("take_damage"):
				en.take_damage(18, Vector2(0, -120), false)
