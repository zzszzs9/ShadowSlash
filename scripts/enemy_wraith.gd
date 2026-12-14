extends EnemyBase

const TEX_1 := preload("res://assets/sprites/enemy_wraith_1.png")
const FRAMES_IDLE := [
	preload("res://assets/sprites/enemy_wraith_idle_0.png"),
	preload("res://assets/sprites/enemy_wraith_idle_1.png"),
	preload("res://assets/sprites/enemy_wraith_idle_2.png"),
	preload("res://assets/sprites/enemy_wraith_idle_3.png"),
]

var _blink_cd: float = 2.0
var _lunge_windup: float = 0.0
var _lunge_timer: float = 0.0
var _lunge_dir: Vector2 = Vector2.ZERO
var _lunge_line: Line2D = null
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
	max_hp = 72
	execute_hp_ratio = 0.48
	base_orb_drops = 2
	hp_bar_color = Color(0.96, 0.25, 0.55)
	spark_color = Color(0.95, 0.28, 0.52)
	mark_offset_y = -28.0
	hp_bar_offset_y = -19.0
	use_gravity = false

	var shape := CircleShape2D.new()
	shape.radius = 12.0
	_blink_cd = 2.0 + randf_range(0.0, 0.45)
	_init_enemy_base(TEX_1, shape, Vector2.ZERO, 1.24)
	_lunge_line = Line2D.new()
	_lunge_line.width = 1.8
	_lunge_line.default_color = Color(1.0, 0.28, 0.48, 0.65)
	_lunge_line.material = CombatJuice.get_additive_material()
	_lunge_line.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	_lunge_line.visible = false
	add_child(_lunge_line)

func _on_before_hitstun(_is_crit: bool) -> void:
	_lunge_windup = 0.0
	_lunge_timer = 0.0
	if is_instance_valid(_lunge_line):
		_lunge_line.visible = false
	if is_instance_valid(_flash_mat):
		_set_shader_cached("telegraph_amount", 0.0)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_tick_enemy_base(delta)
	_anim_timer += delta * 8.0
	_sprite.texture = FRAMES_IDLE[int(_anim_timer) % FRAMES_IDLE.size()]
	_blink_cd = max(0.0, _blink_cd - delta * speed_mult)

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
		velocity = Vector2(0.0, sin(Time.get_ticks_msec() * 0.006) * 16.0)
		move_and_slide()
		global_position.x = clampf(global_position.x, 30.0, CombatJuice.arena_right_x - 30.0)
		global_position.y = clampf(global_position.y, 56.0, 296.0)
		return

	var to_player: Vector2 = player.global_position - global_position
	var dist := to_player.length()
	_sprite.flip_h = to_player.x > 0.0

	if _lunge_windup > 0.0:
		_lunge_windup -= delta * speed_mult
		velocity = Vector2.ZERO
		var safe_dir: Vector2 = to_player.normalized() if to_player.length_squared() > 0.001 else Vector2(1.0 if _sprite.flip_h else -1.0, 0.0)
		if is_instance_valid(_lunge_line):
			_lunge_line.visible = true
			_lunge_line.set_point_position(1, safe_dir * minf(120.0, dist))
		if is_instance_valid(_flash_mat):
			_set_shader_cached("telegraph_amount", 0.45 + 0.35 * absf(sin(Time.get_ticks_msec() * 0.028)))
		if _lunge_windup <= 0.0:
			if is_instance_valid(_lunge_line):
				_lunge_line.visible = false
			if is_instance_valid(_flash_mat):
				_set_shader_cached("telegraph_amount", 0.0)
			_lunge_dir = safe_dir
			_lunge_timer = 0.42
			CombatJuice.play_sfx("slash_light", 0.16, -4.0)
	elif _lunge_timer > 0.0:
		_lunge_timer -= delta
		velocity = _lunge_dir * (255.0 * speed_mult)
		if dist < 20.0 and player.has_method("take_damage"):
			player.take_damage(16 if is_elite else 12, Vector2(signf(_lunge_dir.x) * 140.0, -90.0))
			_lunge_timer = 0.0
	else:
		var move_dir := to_player.normalized() if to_player.length_squared() > 0.001 else Vector2.ZERO
		velocity = move_dir * (64.0 * speed_mult) + Vector2(0, sin(Time.get_ticks_msec() * 0.007) * 22.0)
		if _blink_cd <= 0.0 and dist <= 380.0:
			_blink_cd = 2.8 if is_elite else 3.4
			var p_facing: int = int(player.get("facing")) if player.get("facing") != null else 1
			var behind_x := clampf(player.global_position.x - float(p_facing) * 68.0, 56.0, CombatJuice.arena_right_x - 56.0)
			if absf(behind_x - player.global_position.x) < 28.0:
				behind_x = clampf(player.global_position.x + float(p_facing) * 76.0, 56.0, CombatJuice.arena_right_x - 56.0)
			var behind_y := clampf(player.global_position.y - 12.0, 110.0, 292.0)
			CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, Color(0.85, 0.2, 0.45), 10, _get_effects_layer())
			global_position = Vector2(behind_x, behind_y)
			_lunge_windup = 0.35
			flash_sprite(Color(1.0, 0.25, 0.4), 0.9, 0.34)
			CombatJuice.play_sfx("dash", 0.14, -5.0)

	move_and_slide()
	global_position.x = clampf(global_position.x, 30.0, CombatJuice.arena_right_x - 30.0)
	global_position.y = clampf(global_position.y, 56.0, 296.0)

func is_melee_clashable() -> bool:
	return (not _is_dead) and (_lunge_windup > 0.0 or _lunge_timer > 0.0)

func break_guard_on_clash() -> void:
	if _is_dead:
		return
	_lunge_windup = 0.0
	if is_instance_valid(_lunge_line):
		_lunge_line.visible = false
	if is_instance_valid(_flash_mat):
		_set_shader_cached("telegraph_amount", 0.0)
	_lunge_timer = 0.0
	_hitstun_timer = 0.55
	velocity = -_lunge_dir * 160.0
