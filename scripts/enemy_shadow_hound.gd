extends EnemyBase

const TEX_1 := preload("res://assets/sprites/enemy_wraith_1.png")
const FRAMES_PROWL := [
	preload("res://assets/sprites/enemy_wraith_idle_0.png"),
	preload("res://assets/sprites/enemy_wraith_idle_1.png"),
	preload("res://assets/sprites/enemy_wraith_idle_2.png"),
	preload("res://assets/sprites/enemy_wraith_idle_3.png"),
]

enum State { PROWL, POUNCE_WINDUP, POUNCING, STUNNED, RECOVER }

var _state: State = State.PROWL
var _state_timer: float = 0.0
var _pounce_cd: float = 1.6
var _pounce_dir: Vector2 = Vector2.ZERO
var _pounce_hit_done: bool = false
var _pounce_line: Line2D = null
var _anim_timer: float = 0.0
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
	max_hp = 88
	execute_hp_ratio = 0.45
	base_orb_drops = 3
	hp_bar_color = Color(1.0, 0.30, 0.44)
	spark_color = Color(1.0, 0.36, 0.48)
	mark_offset_y = -26.0
	hp_bar_offset_y = -18.0
	use_gravity = true

	var shape := CapsuleShape2D.new()
	shape.radius = 11.0
	shape.height = 18.0
	_pounce_cd = 1.4 + randf_range(0.0, 0.5)
	_init_enemy_base(TEX_1, shape, Vector2(0.0, 2.0), 1.18)
	if is_instance_valid(_sprite):
		_sprite.scale = Vector2(1.42, 0.88) * (1.18 if is_elite else 1.0)
		_base_scale = _sprite.scale
		_sprite.modulate = Color(1.0, 0.52, 0.58)

	_pounce_line = Line2D.new()
	_pounce_line.width = 2.4
	_pounce_line.default_color = Color(1.0, 0.86, 0.32, 0.82)
	_pounce_line.material = CombatJuice.get_additive_material()
	_pounce_line.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	_pounce_line.visible = false
	add_child(_pounce_line)

func is_melee_clashable() -> bool:
	return (not _is_dead) and (_state == State.POUNCE_WINDUP or _state == State.POUNCING)

func break_guard_on_clash() -> void:
	if _is_dead or not is_melee_clashable():
		return
	_state = State.STUNNED
	_state_timer = 1.65
	velocity = Vector2(-signf(_pounce_dir.x if absf(_pounce_dir.x) > 0.01 else 1.0) * 140.0, -90.0)
	if is_instance_valid(_pounce_line):
		_pounce_line.visible = false
	_set_shader_cached("telegraph_amount", 0.0)
	apply_soul_mark()
	CombatJuice.unlock_achievement("hunter_bane")
	var ef := _get_effects_layer()
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(global_position, 8.0, 62.0, Color(1.0, 0.86, 0.34, 0.96), 0.24, ef, 3.6, 1.0)
		CombatJuice.spawn_callout(global_position + Vector2(-24.0, -30.0), "✦ 破猎 · 魂印!", Color(1.0, 0.88, 0.34), ef)

func _on_before_hitstun(_is_crit: bool) -> void:
	if _state == State.POUNCE_WINDUP or _state == State.POUNCING:
		_state = State.RECOVER
		_state_timer = 0.35
	if is_instance_valid(_pounce_line):
		_pounce_line.visible = false
	_set_shader_cached("telegraph_amount", 0.0)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_tick_enemy_base(delta)
	_anim_timer += delta * 11.0
	if is_instance_valid(_sprite):
		_sprite.texture = FRAMES_PROWL[int(_anim_timer) % FRAMES_PROWL.size()]
	_pounce_cd = maxf(0.0, _pounce_cd - delta * speed_mult)

	if not is_on_floor():
		velocity.y = minf(velocity.y, 520.0)

	if _hitstun_timer > 0.0:
		_hitstun_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
		move_and_slide()
		global_position.x = clampf(global_position.x, 30.0, CombatJuice.arena_right_x - 30.0)
		return

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if not is_instance_valid(player) or not _check_aggro(player):
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
		move_and_slide()
		global_position.x = clampf(global_position.x, 30.0, CombatJuice.arena_right_x - 30.0)
		return

	var to_player: Vector2 = player.global_position - global_position
	var dist := to_player.length()
	var dir_x := 1.0 if to_player.x >= 0.0 else -1.0

	match _state:
		State.PROWL:
			_sprite.flip_h = dir_x > 0.0
			velocity.x = dir_x * (108.0 * speed_mult)
			if _pounce_cd <= 0.0 and dist <= 220.0 and dist >= 44.0 and is_on_floor():
				_state = State.POUNCE_WINDUP
				_state_timer = 0.44
				_pounce_dir = to_player.normalized() if to_player.length_squared() > 0.001 else Vector2(dir_x, -0.25)
				_pounce_hit_done = false
				CombatJuice.play_sfx("dash", 0.08, -7.0, false, 1.35)
				flash_sprite(Color(1.0, 0.86, 0.34), 0.85, 0.38)
		State.POUNCE_WINDUP:
			_state_timer -= delta * speed_mult
			velocity.x = move_toward(velocity.x, 0.0, 720.0 * delta)
			_pounce_dir = to_player.normalized() if to_player.length_squared() > 0.001 else Vector2(dir_x, -0.2)
			_sprite.flip_h = _pounce_dir.x > 0.0
			if is_instance_valid(_pounce_line):
				_pounce_line.visible = true
				_pounce_line.set_point_position(1, _pounce_dir * minf(160.0, dist + 24.0))
			_set_shader_cached("telegraph_color", Color(1.0, 0.84, 0.30))
			_set_shader_cached("telegraph_amount", 0.55 + 0.35 * absf(sin(Time.get_ticks_msec() * 0.032)))
			if _state_timer <= 0.0:
				if is_instance_valid(_pounce_line):
					_pounce_line.visible = false
				_set_shader_cached("telegraph_amount", 0.0)
				_state = State.POUNCING
				_state_timer = 0.38
				velocity = Vector2(_pounce_dir.x * 320.0 * speed_mult, minf(-155.0, _pounce_dir.y * 240.0))
				CombatJuice.play_sfx("slash_heavy", 0.14, -4.5)
		State.POUNCING:
			_state_timer -= delta
			if not _pounce_hit_done and dist < 24.0 and player.has_method("take_damage"):
				_pounce_hit_done = true
				player.take_damage(18 if is_elite else 14, Vector2(signf(_pounce_dir.x) * 165.0, -105.0))
				_state = State.RECOVER
				_state_timer = 0.45
				_pounce_cd = 2.1 if is_elite else 2.6
			elif _state_timer <= 0.0:
				_state = State.RECOVER
				_state_timer = 0.40
				_pounce_cd = 2.1 if is_elite else 2.6
		State.STUNNED:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			if _state_timer <= 0.0:
				_state = State.PROWL
				_pounce_cd = 1.6
		State.RECOVER:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 560.0 * delta)
			if _state_timer <= 0.0:
				_state = State.PROWL

	move_and_slide()
	global_position.x = clampf(global_position.x, 30.0, CombatJuice.arena_right_x - 30.0)
