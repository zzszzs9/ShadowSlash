class_name EnemyBase
extends CharacterBody2D

@export var max_hp: int = 80
@export var is_elite: bool = false
@export var execute_hp_ratio: float = 0.42
@export var base_orb_drops: int = 2
@export var hp_bar_color: Color = Color(0.92, 0.22, 0.32)
@export var spark_color: Color = Color(0.92, 0.9, 0.85)
@export var mark_offset_y: float = -32.0
@export var hp_bar_offset_y: float = -21.0
@export var hp_bar_width: float = 24.0
@export var use_gravity: bool = true
@export var aggro_range: float = 420.0

var hp: int = 80
var facing: int = -1
var speed_mult: float = 1.0
var soul_marked: bool = false
var _is_dead: bool = false
var _awakened: bool = false
var _hitstun_timer: float = 0.0
var _vuln_timer: float = 0.0

var _sprite: Sprite2D
var _base_scale: Vector2 = Vector2.ONE
var _flash_mat: ShaderMaterial
var _flash_tween: Tween = null
var _mark_sprite: Sprite2D
var _hp_bar_fill: ColorRect

const SOUL_ORB_SCRIPT := preload("res://scripts/soul_orb.gd")
const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const SOUL_MARK_TEX := preload("res://assets/sprites/soul_mark.png")

func _init_enemy_base(initial_tex: Texture2D, col_shape: Shape2D, col_offset: Vector2 = Vector2.ZERO, elite_scale: float = 1.22) -> void:
	add_to_group("damageable")
	add_to_group("enemies")
	if is_elite:
		max_hp = int(max_hp * 1.85)
	hp = max_hp

	var col := CollisionShape2D.new()
	col.shape = col_shape
	col.position = col_offset
	add_child(col)
	collision_layer = 4
	collision_mask = 1 if use_gravity else 0

	_sprite = Sprite2D.new()
	_sprite.texture = initial_tex
	if is_elite:
		_sprite.scale = Vector2(elite_scale, elite_scale)
		_sprite.modulate = Color(1.0, 0.86, 1.0)
	_base_scale = _sprite.scale
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH_SHADER
	if is_elite:
		_flash_mat.set_shader_parameter("outline_width", 1.0)
		_flash_mat.set_shader_parameter("outline_color", Color(0.92, 0.45, 1.0, 0.85))
	_sprite.material = _flash_mat
	add_child(_sprite)

	_mark_sprite = Sprite2D.new()
	_mark_sprite.texture = SOUL_MARK_TEX
	_mark_sprite.position = Vector2(0, mark_offset_y)
	_mark_sprite.visible = false
	_mark_sprite.z_index = 30
	add_child(_mark_sprite)

	var bg := ColorRect.new()
	bg.size = Vector2(hp_bar_width, 3)
	bg.position = Vector2(-hp_bar_width * 0.5, hp_bar_offset_y)
	bg.color = Color(0.1, 0.06, 0.12, 0.85)
	add_child(bg)

	_hp_bar_fill = ColorRect.new()
	_hp_bar_fill.size = Vector2(hp_bar_width, 3)
	_hp_bar_fill.position = Vector2(-hp_bar_width * 0.5, hp_bar_offset_y)
	_hp_bar_fill.color = Color(0.75, 0.35, 1.0) if is_elite else hp_bar_color
	add_child(_hp_bar_fill)

func _check_aggro(player: Node2D) -> bool:
	if _awakened:
		return true
	if is_instance_valid(player) and global_position.distance_to(player.global_position) <= aggro_range:
		_awakened = true
		return true
	return false

func _has_floor_ahead(dir: int) -> bool:
	if not is_inside_tree() or dir == 0:
		return true
	var space := get_world_2d().direct_space_state
	if space == null:
		return true
	var from := global_position + Vector2(float(dir) * 14.0, 4.0)
	var to := from + Vector2(0.0, 28.0)
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	return not space.intersect_ray(query).is_empty()

func _apply_enemy_separation(delta: float) -> void:
	if not is_in_group("bosses") and _hitstun_timer <= 0.0:
		var sep_push := 0.0
		for other in get_tree().get_nodes_in_group("enemies"):
			if other != self and is_instance_valid(other) and not other.is_in_group("bosses"):
				var dx: float = global_position.x - (other as Node2D).global_position.x
				var dy: float = absf(global_position.y - (other as Node2D).global_position.y)
				if dy < 24.0 and absf(dx) < 22.0:
					var push_dir: float = 1.0 if dx >= 0.0 else -1.0
					sep_push += push_dir * (22.0 - absf(dx)) * 1.4 * delta
		if sep_push != 0.0:
			global_position.x = clampf(global_position.x + clampf(sep_push, -1.2, 1.2), 30.0, CombatJuice.arena_right_x - 30.0)

func _tick_enemy_base(delta: float) -> void:
	if _vuln_timer > 0.0:
		_vuln_timer = maxf(0.0, _vuln_timer - delta)
	_apply_enemy_separation(delta)
	if is_instance_valid(_sprite):
		_sprite.scale = _sprite.scale.lerp(_base_scale, min(1.0, delta * 16.0))
	if use_gravity and not is_on_floor():
		velocity.y += 980.0 * delta
	elif not use_gravity:
		global_position.x = clampf(global_position.x, 30.0, CombatJuice.arena_right_x - 30.0)
		global_position.y = clampf(global_position.y, 56.0, 296.0)

	# Dynamic outline: pulsing bright crimson when executable, else purple-gold for elites
	if is_instance_valid(_flash_mat):
		if can_execute():
			var pulse := 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.018)
			_flash_mat.set_shader_parameter("outline_width", 1.0)
			_flash_mat.set_shader_parameter("outline_color", Color(1.0, 0.22, 0.30, pulse))
		elif is_elite:
			_flash_mat.set_shader_parameter("outline_width", 1.0)
			_flash_mat.set_shader_parameter("outline_color", Color(0.92, 0.45, 1.0, 0.82))
		else:
			_flash_mat.set_shader_parameter("outline_width", 0.0)

	if is_instance_valid(_mark_sprite) and _mark_sprite.visible:
		_mark_sprite.position.y = mark_offset_y + sin(Time.get_ticks_msec() * 0.01) * 2.5

func flash_sprite(col: Color, start_val: float = 1.0, dur: float = 0.12) -> void:
	if not is_instance_valid(_flash_mat):
		return
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	_flash_mat.set_shader_parameter("flash_color", col)
	_flash_mat.set_shader_parameter("flash_amount", start_val)
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float):
		if is_instance_valid(_flash_mat):
			_flash_mat.set_shader_parameter("flash_amount", v)
	, start_val, 0.0, dur)

func apply_soul_mark() -> void:
	if _is_dead:
		return
	_awakened = true
	if is_elite and float(hp) / float(max_hp) > 0.60:
		_vuln_timer = 4.0
		return
	if not soul_marked:
		soul_marked = true
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = true

func can_execute() -> bool:
	if _is_dead:
		return false
	var ratio := float(hp) / float(max_hp)
	var threshold := 0.60 if (is_elite and _vuln_timer > 0.0) else execute_hp_ratio
	return soul_marked or ratio <= threshold

func _on_before_hitstun(_is_crit: bool) -> void:
	pass

func take_damage(amount: int, knockback: Vector2, is_crit: bool = false) -> void:
	if _is_dead:
		return
	_awakened = true
	CombatJuice.register_hit()
	var final_amount := int(round(float(amount) * 1.30)) if _vuln_timer > 0.0 else amount
	hp -= final_amount
	if is_instance_valid(_hp_bar_fill):
		_hp_bar_fill.size.x = hp_bar_width * clampf(float(hp) / float(max_hp), 0.0, 1.0)

	_on_before_hitstun(is_crit)

	var ratio := float(hp) / float(max_hp)
	var threshold := 0.60 if (is_elite and _vuln_timer > 0.0) else execute_hp_ratio
	if ratio <= threshold:
		soul_marked = true
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = true

	_hitstun_timer = 0.24 if is_crit else 0.15
	velocity = knockback

	if is_instance_valid(_sprite):
		_sprite.scale = Vector2(_base_scale.x * 0.72, _base_scale.y * 1.28)
	flash_sprite(Color.WHITE, 1.0, 0.12)

	var effects := _get_effects_layer()
	CombatJuice.spawn_damage_number(global_position, final_amount, is_crit, effects)
	CombatJuice.spawn_hit_sparks(
		global_position,
		knockback,
		Color(1.0, 0.3, 0.38) if is_crit else spark_color,
		14 if is_crit else 8,
		effects
	)

	if hp <= 0:
		_die(effects, false)

func execute_kill(effects_parent: Node) -> void:
	if _is_dead:
		return
	CombatJuice.spawn_damage_number(global_position, max(hp, 99), true, effects_parent)
	_die(effects_parent, true)

func _die(effects_parent: Node, executed: bool) -> void:
	if _is_dead:
		return
	_is_dead = true
	for ch in get_children():
		if ch.has_method("on_host_killed"):
			ch.on_host_killed(global_position)
	remove_from_group("damageable")
	remove_from_group("enemies")
	CombatJuice.register_kill()
	CombatJuice.spawn_hit_sparks(
		global_position,
		Vector2.UP,
		Color(1.0, 0.78, 0.25) if executed else spark_color,
		24 if executed else 16,
		effects_parent
	)
	var orb_count := (base_orb_drops + (2 if is_elite else 0)) + (1 if executed else 0)
	if is_instance_valid(effects_parent):
		for i in range(orb_count):
			var orb := Node2D.new()
			orb.set_script(SOUL_ORB_SCRIPT)
			orb.global_position = global_position + Vector2(randf_range(-8, 8), -6)
			effects_parent.add_child(orb)
	var _eff := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(_eff) and is_instance_valid(_sprite):
		CombatJuice.spawn_dissolve_corpse(_sprite, _eff, Color(1.0, 0.36, 0.24, 1.0))
	queue_free()

func _get_effects_layer() -> Node:
	var layer := get_tree().get_first_node_in_group("effects_layer")
	return layer if is_instance_valid(layer) else get_parent()
