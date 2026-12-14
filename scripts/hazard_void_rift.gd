extends Node2D

# Interactive Void Rift Anchor (Loop 5 v17.0, hardened in Loop 6):
# Strike to open a 2.8s abyssal vortex pulling enemies within 220px toward the center
# and applying Soul Mark + posture shred (Bosses have pull resistance & no free Soul Mark).
const RIFT_TEX := preload("res://assets/sprites/prop_void_rift.png")
const PULL_RADIUS := 220.0
const ACTIVE_DUR := 2.8
const COOLDOWN_SEC := 6.5

var _cd: float = 0.0
var _active_timer: float = 0.0
var _pulse_t: float = 0.0
var _sprite: Sprite2D
var _hint: Label

func _ready() -> void:
	add_to_group("damageable")
	z_index = 12

	_sprite = Sprite2D.new()
	_sprite.texture = RIFT_TEX
	_sprite.position = Vector2(0.0, -24.0)
	add_child(_sprite)

	_hint = Label.new()
	_hint.text = "虚空裂隙[击打聚怪]"
	_hint.position = Vector2(-38.0, -56.0)
	_hint.add_theme_font_size_override("font_size", 8)
	_hint.add_theme_color_override("font_color", Color(0.68, 0.48, 1.0, 0.90))
	add_child(_hint)

func get_hit_center() -> Vector2:
	return global_position + Vector2(0.0, -24.0)

func _physics_process(delta: float) -> void:
	if _active_timer <= 0.0:
		return
	var origin := get_hit_center()
	for en in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(en) and en is Node2D and not (bool(en.get("_is_dead")) if ("_is_dead" in en) else false):
			var en2d := en as Node2D
			var dist := origin.distance_to(en2d.global_position)
			var dx := origin.x - en2d.global_position.x
			if dist <= PULL_RADIUS and absf(dx) > 10.0:
				var pull_spd := 35.0 if en.is_in_group("bosses") else 135.0
				var step := signf(dx) * minf(absf(dx) - 8.0, pull_spd * delta)
				if en2d is CharacterBody2D:
					(en2d as CharacterBody2D).move_and_collide(Vector2(step, 0.0))
					en2d.global_position.x = clampf(en2d.global_position.x, 28.0, CombatJuice.arena_right_x - 28.0)
				else:
					en2d.global_position.x = clampf(en2d.global_position.x + step, 28.0, CombatJuice.arena_right_x - 28.0)

func _process(delta: float) -> void:
	_pulse_t += delta
	if _active_timer > 0.0:
		_active_timer = maxf(0.0, _active_timer - delta)
		if is_instance_valid(_sprite):
			_sprite.scale = Vector2(1.18 + sin(_pulse_t * 14.0) * 0.12, 1.18 - sin(_pulse_t * 14.0) * 0.12)
			_sprite.modulate = Color(0.86, 0.72, 1.0, 1.0)
	else:
		if is_instance_valid(_sprite):
			_sprite.scale = Vector2.ONE
			_sprite.position.y = -24.0 + sin(_pulse_t * 2.8) * 2.2
		if _cd > 0.0:
			_cd = maxf(0.0, _cd - delta)
			if _cd <= 0.0 and not is_in_group("damageable"):
				add_to_group("damageable")
			if is_instance_valid(_sprite):
				_sprite.modulate = Color(0.45, 0.40, 0.56, 0.68) if _cd > 0.0 else Color(1.0, 1.0, 1.0, 1.0)
			if is_instance_valid(_hint):
				_hint.visible = (_cd <= 0.0)

func take_damage(_amount: int, _knockback: Vector2, _is_crit: bool = false) -> void:
	if _cd > 0.0 or _active_timer > 0.0:
		return
	_active_timer = ACTIVE_DUR
	_cd = COOLDOWN_SEC
	if is_in_group("damageable"):
		remove_from_group("damageable")
	if is_instance_valid(_hint):
		_hint.visible = false

	var origin := get_hit_center()
	var h_mult := SettingsManager.get_hazard_damage_mult()
	var p_mult := CombatEventBus.get_posture_mult()
	CombatJuice.play_sfx("void_pull", 0.04, -2.0)
	CombatJuice.shake(4.5, Vector2(0.0, 1.0))
	CombatJuice.trigger_shockwave(origin, 0.045, 0.42)

	var ef := get_tree().get_first_node_in_group("effects_layer")
	CombatEventBus.on_hazard_triggered(origin, ef)
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(origin, PULL_RADIUS * 0.75, 16.0, Color(0.62, 0.36, 1.0, 0.92), 0.40, ef, 3.8, 1.0)
		CombatJuice.spawn_flash_light(origin, Color(0.68, 0.44, 1.0), 2.2, 2.2, 0.36, ef)

	var marked := 0
	for en in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(en) and en is Node2D and not (bool(en.get("_is_dead")) if ("_is_dead" in en) else false):
			if origin.distance_to((en as Node2D).global_position) <= PULL_RADIUS:
				marked += 1
				var is_boss := en.is_in_group("bosses")
				if not is_boss and en.has_method("apply_soul_mark"):
					en.apply_soul_mark()
				if en.has_method("take_posture_damage"):
					var base_p := 14.0 if is_boss else 26.0
					en.take_posture_damage(base_p * h_mult * p_mult)

	if is_instance_valid(ef):
		var msg := "✦ 虚空裂隙开启 · 牵引并震慑 %d 敌!" % marked if marked > 0 else "✦ 虚空裂隙开启 · 范围内无敌影"
		CombatJuice.spawn_callout(origin + Vector2(-56.0, -24.0), msg, Color(0.72, 0.54, 1.0), ef)
