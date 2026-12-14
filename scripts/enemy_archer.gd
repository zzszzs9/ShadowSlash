extends EnemyBase

@export var move_speed: float = 55.0

var _aim_timer: float = 0.0
var _shoot_cd: float = 1.2
var _is_aiming: bool = false
var _aim_dir: Vector2 = Vector2.LEFT
const FRAMES_AIM := [preload("res://assets/sprites/enemy_archer_0.png"), preload("res://assets/sprites/enemy_archer_1.png"), preload("res://assets/sprites/enemy_archer_2.png")]
const TEX_IDLE := preload("res://assets/sprites/enemy_archer_idle.png")
const TEX_AIM := preload("res://assets/sprites/enemy_archer_aim.png")

var _aim_line: Line2D

const ARROW_SCRIPT := preload("res://scripts/bone_arrow.gd")

var _player_ref: Node2D = null

func _ready() -> void:
	max_hp = 62
	execute_hp_ratio = 0.45
	base_orb_drops = 2
	hp_bar_color = Color(0.32, 0.92, 0.56)
	spark_color = Color(0.45, 0.95, 0.65)
	hp_bar_width = 22.0

	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, 26)
	_shoot_cd = 1.2 + randf_range(0.0, 0.45)
	_init_enemy_base(TEX_IDLE, shape, Vector2(0, 2), 1.2)

	_aim_line = Line2D.new()
	_aim_line.width = 1.5
	_aim_line.default_color = Color(0.95, 0.2, 0.25, 0.75)
	_aim_line.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	_aim_line.visible = false
	_aim_line.z_index = 15
	add_child(_aim_line)

func _on_before_hitstun(_is_crit: bool) -> void:
	_is_aiming = false
	_aim_line.visible = false
	_sprite.texture = TEX_IDLE

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_tick_enemy_base(delta)
	_shoot_cd = max(0.0, _shoot_cd - delta * speed_mult)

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
		velocity.x = move_toward(velocity.x, 0.0, 450.0 * delta)
		move_and_slide()
		return

	var to_player: Vector2 = player.global_position - global_position
	var dist := to_player.length()
	facing = 1 if to_player.x > 0.0 else -1
	_sprite.flip_h = facing > 0

	if _is_aiming:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_aim_timer -= delta * speed_mult
		if _aim_timer > 0.25:
			_aim_dir = to_player.normalized()
		_aim_line.visible = true
		_aim_line.set_point_position(1, _aim_dir * 210.0)
		var aim_prog := clampf(1.0 - (_aim_timer / 0.65), 0.0, 0.99)
		_sprite.texture = FRAMES_AIM[mini(FRAMES_AIM.size() - 1, int(aim_prog * float(FRAMES_AIM.size())))]
		_aim_line.default_color = Color(1.0, 0.9, 0.3, 0.9) if _aim_timer < 0.2 else Color(0.95, 0.2, 0.25, 0.65)
		if _aim_timer <= 0.0:
			_is_aiming = false
			_aim_line.visible = false
			_sprite.texture = TEX_IDLE
			_fire_arrow()
	else:
		var move_dir := 0
		if dist < 110.0:
			move_dir = -facing
		elif dist > 260.0:
			move_dir = facing
		if move_dir != 0:
			if is_on_floor() and not _has_floor_ahead(move_dir):
				velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
			else:
				velocity.x = float(move_dir) * move_speed * speed_mult
		else:
			velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)

		if _shoot_cd <= 0.0 and dist <= 320.0:
			_is_aiming = true
			_aim_timer = 0.72
			_sprite.texture = TEX_AIM
			_aim_dir = to_player.normalized()

	move_and_slide()
	global_position.x = clampf(global_position.x, 28.0, CombatJuice.arena_right_x - 28.0)

func _fire_arrow() -> void:
	_shoot_cd = 1.65 if is_elite else 2.1
	var arrow := Node2D.new()
	arrow.set_script(ARROW_SCRIPT)
	arrow.global_position = global_position + Vector2(facing * 12.0, -2.0)
	arrow.set("velocity", _aim_dir * (270.0 if is_elite else 235.0))
	arrow.set("damage", 15 if is_elite else 11)
	_get_effects_layer().add_child(arrow)
	CombatJuice.play_sfx("bow_shoot", 0.12, -4.0)
