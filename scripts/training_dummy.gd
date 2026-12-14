class_name TrainingDummy
extends CharacterBody2D

signal dummy_damaged(amount: int, is_crit: bool)

const DUMMY_TEX := preload("res://assets/sprites/prop_training_dummy.png")
const MAX_HP := 9999
const MAX_POSTURE := 120.0

var hp: int = MAX_HP
var max_hp: int = MAX_HP
var posture: float = MAX_POSTURE
var max_posture: float = MAX_POSTURE
var _is_dead: bool = false
var soul_marked: bool = false
var _soul_mark_timer: float = 0.0
var _stagger_timer: float = 0.0
var _clash_cycle: float = 3.2
var _clash_window: float = 0.0
var _shake_t: float = 0.0
var _base_pos: Vector2 = Vector2.ZERO
var _sprite: Sprite2D
var _status_lbl: Label
var _last_status_mode: int = -1
var _posture_fill: ColorRect

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("damageable")
	collision_layer = 4
	collision_mask = 1
	_base_pos = global_position

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24.0, 40.0)
	col.shape = rect
	col.position = Vector2(0.0, -20.0)
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = DUMMY_TEX
	_sprite.position = Vector2(0.0, -22.0)
	add_child(_sprite)

	var p_bg := ColorRect.new()
	p_bg.position = Vector2(-22.0, -52.0)
	p_bg.size = Vector2(44.0, 4.0)
	p_bg.color = Color(0.12, 0.10, 0.18, 0.90)
	add_child(p_bg)

	_posture_fill = ColorRect.new()
	_posture_fill.position = Vector2(-22.0, -52.0)
	_posture_fill.size = Vector2(44.0, 4.0)
	_posture_fill.color = Color(1.0, 0.82, 0.28, 0.95)
	add_child(_posture_fill)

	_status_lbl = Label.new()
	_status_lbl.position = Vector2(-46.0, -68.0)
	_status_lbl.size = Vector2(92.0, 14.0)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 8)
	_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	_status_lbl.text = "斩魂试炼木人"
	add_child(_status_lbl)

func get_hit_center() -> Vector2:
	return global_position + Vector2(0.0, -22.0)

func get_posture_ratio() -> float:
	return clampf(posture / max_posture, 0.0, 1.0)

func can_execute() -> bool:
	return _stagger_timer > 0.0

func is_melee_clashable() -> bool:
	return _clash_window > 0.0

func break_guard_on_clash() -> void:
	_clash_window = 0.0
	take_posture_damage(35.0)

func is_staggered() -> bool:
	return _stagger_timer > 0.0

func apply_soul_mark() -> void:
	_soul_mark_timer = 5.0
	soul_marked = true

func take_posture_damage(amount: float) -> void:
	if _stagger_timer > 0.0:
		return
	posture = maxf(0.0, posture - amount)
	if posture <= 0.0:
		_stagger_timer = 3.2
		var ef := get_tree().get_first_node_in_group("effects_layer")
		if is_instance_valid(ef):
			CombatJuice.spawn_callout(get_hit_center() + Vector2(-32.0, -28.0), "✦ 破韧！按 [%s] 处决练习" % SettingsManager.get_action_prompt("skill_1"), Color(1.0, 0.88, 0.30), ef)

func execute_kill(effects: Node = null) -> void:
	_stagger_timer = 0.0
	posture = max_posture
	hp = max_hp
	dummy_damaged.emit(240, true)
	if is_instance_valid(effects):
		CombatJuice.spawn_damage_number(get_hit_center(), 240, true, effects)
		CombatJuice.spawn_callout(get_hit_center() + Vector2(-26.0, -32.0), "✦ 处决练习完成 · 木人重置", Color(0.45, 0.96, 1.0), effects)

func take_damage(amount: int, _knockback: Vector2, is_crit: bool = false) -> void:
	var eff := int(round(float(amount) * (1.20 if _soul_mark_timer > 0.0 else 1.0)))
	hp = maxi(1, hp - eff)
	if hp <= 1:
		hp = max_hp
	_shake_t = 0.14
	dummy_damaged.emit(eff, is_crit)
	var ef := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(ef):
		CombatJuice.spawn_damage_number(get_hit_center() + Vector2(randf_range(-10.0, 10.0), -10.0), eff, is_crit, ef)
		CombatJuice.spawn_hit_sparks(get_hit_center(), Vector2(0.0, -0.5), Color(1.0, 0.85, 0.36) if is_crit else Color(0.82, 0.88, 1.0), 8, ef)

func _physics_process(delta: float) -> void:
	if _soul_mark_timer > 0.0:
		_soul_mark_timer = maxf(0.0, _soul_mark_timer - delta)
		if _soul_mark_timer <= 0.0:
			soul_marked = false
	if _stagger_timer > 0.0:
		_stagger_timer = maxf(0.0, _stagger_timer - delta)
		if _stagger_timer <= 0.0:
			posture = max_posture
	else:
		_clash_cycle -= delta
		if _clash_cycle <= 0.0:
			_clash_cycle = 4.6
			_clash_window = 0.65
		if _clash_window > 0.0:
			_clash_window = maxf(0.0, _clash_window - delta)
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)
		if is_instance_valid(_sprite):
			_sprite.position = Vector2(randf_range(-3.0, 3.0), -22.0)
	elif is_instance_valid(_sprite):
		_sprite.position = Vector2(0.0, -22.0)
	if is_instance_valid(_sprite):
		if _stagger_timer > 0.0:
			_sprite.modulate = Color(0.55, 0.92, 1.0, 1.0)
		elif _clash_window > 0.0:
			_sprite.modulate = Color(1.0, 0.90, 0.36, 1.0)
		elif _soul_mark_timer > 0.0:
			_sprite.modulate = Color(0.86, 0.56, 1.0, 1.0)
		else:
			_sprite.modulate = Color.WHITE
	if is_instance_valid(_posture_fill):
		_posture_fill.size.x = 44.0 * get_posture_ratio()
	if is_instance_valid(_status_lbl):
		var st_mode := 2 if _stagger_timer > 0.0 else (1 if _clash_window > 0.0 else 0)
		if st_mode != _last_status_mode:
			_last_status_mode = st_mode
			if st_mode == 2:
				_status_lbl.text = "[破韧可处决!]"
				_status_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
			elif st_mode == 1:
				_status_lbl.text = "[闪金可拼刀!]"
				_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36))
			else:
				_status_lbl.text = "斩魂试炼木人"
				_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	global_position = global_position.lerp(_base_pos, minf(1.0, delta * 5.0))
