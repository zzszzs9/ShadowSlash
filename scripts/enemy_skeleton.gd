extends EnemyBase

@export var move_speed: float = 72.0

var _atk_windup_timer: float = 0.0
var _atk_cd: float = 0.0
var _anim_timer: float = 0.0
var _is_winding_up: bool = false

const TEX_WALK1 := preload("res://assets/sprites/enemy_skeleton_walk1.png")
const TEX_ATK := preload("res://assets/sprites/enemy_skeleton_atk.png")
const FRAMES_WALK := [
	preload("res://assets/sprites/enemy_skeleton_walk_0.png"),
	preload("res://assets/sprites/enemy_skeleton_walk_1.png"),
	preload("res://assets/sprites/enemy_skeleton_walk_2.png"),
	preload("res://assets/sprites/enemy_skeleton_walk_3.png"),
	preload("res://assets/sprites/enemy_skeleton_walk_4.png"),
	preload("res://assets/sprites/enemy_skeleton_walk_5.png"),
]

var _player_ref: Node2D = null

var _shader_param_cache: Dictionary = {}

func _set_shader_cached(param: String, val: Variant) -> void:
	if not is_instance_valid(_flash_mat):
		return
	if _shader_param_cache.has(param) and _shader_param_cache[param] == val:
		return
	_shader_param_cache[param] = val
	_flash_mat.set_shader_parameter(param, val)

func _ready() -> void:
	max_hp = 85
	execute_hp_ratio = 0.42
	base_orb_drops = 2
	hp_bar_color = Color(0.92, 0.22, 0.32)
	spark_color = Color(0.92, 0.9, 0.85)
	if is_elite:
		move_speed *= 1.15

	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 26)
	_atk_cd = randf_range(0.0, 0.45)
	_init_enemy_base(TEX_WALK1, shape, Vector2(0, 2), 1.22)

func _on_before_hitstun(_is_crit: bool) -> void:
	_is_winding_up = false
	if is_instance_valid(_sprite):
		_sprite.texture = TEX_WALK1
	if is_instance_valid(_flash_mat):
		_set_shader_cached("telegraph_amount", 0.0)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_tick_enemy_base(delta)
	_atk_cd = max(0.0, _atk_cd - delta * speed_mult)

	if _hitstun_timer > 0.0:
		_hitstun_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
		move_and_slide()
		global_position.x = clampf(global_position.x, 28.0, CombatJuice.arena_right_x - 28.0)
		return

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if not is_instance_valid(player) or not _check_aggro(player):
		velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
		move_and_slide()
		return

	var dx: float = player.global_position.x - global_position.x
	var dist := global_position.distance_to(player.global_position)

	if _is_winding_up:
		velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
		_atk_windup_timer -= delta * speed_mult
		_set_shader_cached("telegraph_color", Color(1.0, 0.15, 0.2))
		_set_shader_cached("telegraph_amount", 0.55 if int(Time.get_ticks_msec() / 70) % 2 == 0 else 0.1)
		if _atk_windup_timer <= 0.0:
			_is_winding_up = false
			_set_shader_cached("telegraph_amount", 0.0)
			_perform_attack(player)
	else:
		if dist < 34.0 and _atk_cd <= 0.0:
			_is_winding_up = true
			_atk_windup_timer = 0.38
			_sprite.texture = TEX_ATK
		else:
			if absf(dx) > 10.0:
				facing = 1 if dx > 0.0 else -1
			if is_on_floor() and not _has_floor_ahead(facing):
				velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			else:
				velocity.x = facing * move_speed * speed_mult
			_anim_timer += delta * 9.5
			_sprite.texture = FRAMES_WALK[int(_anim_timer) % FRAMES_WALK.size()]

	_sprite.flip_h = facing > 0
	move_and_slide()
	global_position.x = clampf(global_position.x, 28.0, CombatJuice.arena_right_x - 28.0)

func _perform_attack(player: Node) -> void:
	_atk_cd = 1.2
	velocity.x = facing * 115.0
	if global_position.distance_to(player.global_position) <= 44.0 and player.has_method("take_damage"):
		player.take_damage(16 if is_elite else 12, Vector2(facing * 145.0, -105.0))

func is_melee_clashable() -> bool:
	return (not _is_dead) and _is_winding_up

func break_guard_on_clash() -> void:
	if _is_dead:
		return
	_is_winding_up = false
	_hitstun_timer = 0.55
	velocity = Vector2(-float(facing) * 140.0, -70.0)
	if is_instance_valid(_flash_mat):
		_set_shader_cached("telegraph_amount", 0.0)
