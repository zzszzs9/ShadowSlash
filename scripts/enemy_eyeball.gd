extends EnemyBase

const TEX_1 := preload("res://assets/sprites/enemy_eyeball_1.png")
const FRAMES_FLY := [
	preload("res://assets/sprites/enemy_eyeball_fly_0.png"),
	preload("res://assets/sprites/enemy_eyeball_fly_1.png"),
	preload("res://assets/sprites/enemy_eyeball_fly_2.png"),
	preload("res://assets/sprites/enemy_eyeball_fly_3.png"),
	preload("res://assets/sprites/enemy_eyeball_fly_4.png"),
	preload("res://assets/sprites/enemy_eyeball_fly_5.png"),
]

@export var hover_speed: float = 82.0

var _dive_windup: float = 0.0
var _dive_timer: float = 0.0
var _dive_cd: float = 1.6
var _is_diving: bool = false
var _dive_dir: Vector2 = Vector2.ZERO
var _flap_timer: float = 0.0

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
	max_hp = 52
	execute_hp_ratio = 0.50
	base_orb_drops = 1
	hp_bar_color = Color(0.88, 0.32, 0.92)
	spark_color = Color(0.85, 0.45, 1.0)
	mark_offset_y = -24.0
	hp_bar_offset_y = -16.0
	hp_bar_width = 20.0
	use_gravity = false

	var shape := CircleShape2D.new()
	shape.radius = 10.0
	_dive_cd = 1.6 + randf_range(0.0, 0.45)
	_init_enemy_base(TEX_1, shape, Vector2.ZERO, 1.25)

func _on_before_hitstun(_is_crit: bool) -> void:
	_dive_windup = 0.0
	_is_diving = false
	if is_instance_valid(_flash_mat):
		_set_shader_cached("telegraph_amount", 0.0)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_tick_enemy_base(delta)
	_flap_timer += delta * 11.0
	_sprite.texture = FRAMES_FLY[int(_flap_timer) % FRAMES_FLY.size()]
	_dive_cd = max(0.0, _dive_cd - delta * speed_mult)

	if _hitstun_timer > 0.0:
		_hitstun_timer -= delta
		velocity = velocity.lerp(Vector2.ZERO, 8.0 * delta)
		move_and_slide()
		global_position.x = clampf(global_position.x, 30.0, CombatJuice.arena_right_x - 30.0)
		global_position.y = clampf(global_position.y, 56.0, 296.0)
		return

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if not is_instance_valid(player) or not _check_aggro(player):
		velocity = Vector2(0.0, sin(Time.get_ticks_msec() * 0.005) * 18.0)
		move_and_slide()
		global_position.x = clampf(global_position.x, 30.0, CombatJuice.arena_right_x - 30.0)
		global_position.y = clampf(global_position.y, 56.0, 296.0)
		return

	var to_player: Vector2 = player.global_position - global_position
	var dist := to_player.length()
	_sprite.flip_h = to_player.x > 0.0

	if _dive_windup > 0.0:
		_dive_windup -= delta * speed_mult
		velocity = velocity.lerp(Vector2.ZERO, 14.0 * delta)
		_set_shader_cached("telegraph_color", Color(1.0, 0.25, 0.78))
		_set_shader_cached("telegraph_amount", 0.65)
		if _dive_windup <= 0.0:
			_set_shader_cached("telegraph_amount", 0.0)
			_is_diving = true
			_dive_timer = 0.55
			_dive_dir = to_player.normalized() if to_player.length_squared() > 0.001 else Vector2(1.0 if _sprite.flip_h else -1.0, 0.0)
	elif _is_diving:
		_dive_timer -= delta
		velocity = _dive_dir * (235.0 * speed_mult)
		if dist < 18.0 and player.has_method("take_damage"):
			player.take_damage(14 if is_elite else 10, Vector2(signf(_dive_dir.x) * 130.0, -90.0))
			_is_diving = false
			_dive_cd = 1.8
		elif _dive_timer <= 0.0:
			_is_diving = false
			_dive_cd = 1.6
	else:
		var target_pos: Vector2 = player.global_position + Vector2(0, -48.0)
		var dir: Vector2 = (target_pos - global_position).normalized()
		velocity = dir * (hover_speed * speed_mult) + Vector2(0, sin(Time.get_ticks_msec() * 0.006) * 28.0)
		if dist < 120.0 and _dive_cd <= 0.0:
			_dive_windup = 0.22
			flash_sprite(Color(1.0, 0.3, 0.8), 0.75, 0.22)

	move_and_slide()
	global_position.x = clampf(global_position.x, 30.0, CombatJuice.arena_right_x - 30.0)
	global_position.y = clampf(global_position.y, 56.0, 296.0)
