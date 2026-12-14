extends EnemyBase

const TEX_1 := preload("res://assets/sprites/enemy_runemancer_0.png")
const FRAMES_FLOAT := [
	preload("res://assets/sprites/enemy_runemancer_0.png"),
	preload("res://assets/sprites/enemy_runemancer_1.png"),
	preload("res://assets/sprites/enemy_runemancer_2.png"),
	preload("res://assets/sprites/enemy_runemancer_3.png"),
	preload("res://assets/sprites/enemy_runemancer_4.png"),
]
const BLOOD_ORB_SCRIPT := preload("res://scripts/blood_orb.gd")

enum State { HOVER, CHANTING, STUNNED }

var _state: State = State.HOVER
var _state_timer: float = 0.0
var _chant_cd: float = 2.4
var _anim_timer: float = 0.0
var _halo_ring: Line2D = null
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
	max_hp = 84
	execute_hp_ratio = 0.50
	base_orb_drops = 3
	hp_bar_color = Color(1.0, 0.72, 0.34)
	spark_color = Color(1.0, 0.76, 0.36)
	mark_offset_y = -32.0
	hp_bar_offset_y = -22.0
	use_gravity = false

	var shape := CircleShape2D.new()
	shape.radius = 13.0
	_chant_cd = 2.0 + randf_range(0.0, 0.6)
	_init_enemy_base(TEX_1, shape, Vector2.ZERO, 1.24)
	if is_instance_valid(_sprite):
		_sprite.modulate = Color(1.0, 0.78, 0.62)

	_halo_ring = Line2D.new()
	_halo_ring.width = 2.0
	_halo_ring.default_color = Color(1.0, 0.78, 0.30, 0.85)
	_halo_ring.material = CombatJuice.get_additive_material()
	var pts := PackedVector2Array()
	for i in range(17):
		var a := float(i) / 16.0 * TAU
		pts.append(Vector2(cos(a) * 20.0, sin(a) * 14.0))
	_halo_ring.points = pts
	_halo_ring.visible = false
	add_child(_halo_ring)

func is_melee_clashable() -> bool:
	return (not _is_dead) and (_state == State.CHANTING)

func break_guard_on_clash() -> void:
	_interrupt_chant()

func _interrupt_chant() -> void:
	if _is_dead or _state != State.CHANTING:
		return
	_state = State.STUNNED
	_state_timer = 1.8
	_chant_cd = 3.2
	if is_instance_valid(_halo_ring):
		_halo_ring.visible = false
	_set_shader_cached("telegraph_amount", 0.0)
	apply_soul_mark()
	CombatJuice.unlock_achievement("hunter_bane")
	var ef := _get_effects_layer()
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(global_position, 10.0, 95.0, Color(1.0, 0.82, 0.34, 0.96), 0.28, ef, 4.0, 1.0)
		CombatJuice.spawn_callout(global_position + Vector2(-34.0, -32.0), "✦ 断咏震波 · 破律!", Color(1.0, 0.88, 0.38), ef)
	CombatJuice.play_sfx("bell_toll", 0.08, -4.0)
	for other in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(other) and other != self and (other as Node2D).global_position.distance_to(global_position) <= 95.0:
			if other.has_method("take_damage"):
				other.take_damage(28, Vector2(0.0, -80.0), true)
			if is_instance_valid(other) and not other.is_in_group("bosses") and not (bool(other.get("_is_dead")) if ("_is_dead" in other) else false) and other.has_method("apply_soul_mark"):
				other.apply_soul_mark()

func _on_before_hitstun(_is_crit: bool) -> void:
	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	if _state == State.CHANTING and is_instance_valid(_player_ref) and not (_player_ref as CharacterBody2D).is_on_floor():
		_interrupt_chant()

func _release_bell_pulse(player: Node2D) -> void:
	var ef := _get_effects_layer()
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(global_position, 10.0, 110.0, Color(1.0, 0.36, 0.50, 0.90), 0.30, ef, 3.4, 1.0)
	CombatJuice.play_sfx("bell_toll", 0.12, -5.0)
	# Fire 2 slow parryable blood orbs toward player
	var base_dir: Vector2 = (player.global_position - global_position).normalized()
	if base_dir.length_squared() < 0.001:
		base_dir = Vector2(-1.0, 0.2).normalized()
	var angles := [-0.18, 0.18] if is_elite else [-0.12, 0.12]
	var spd := 155.0 if is_elite else 135.0
	for a in angles:
		var orb := Node2D.new()
		orb.set_script(BLOOD_ORB_SCRIPT)
		orb.global_position = global_position
		orb.set("velocity", base_dir.rotated(a) * spd)
		orb.set("damage", 14 if is_elite else 11)
		if is_instance_valid(ef):
			ef.add_child(orb)
		else:
			orb.queue_free()

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_tick_enemy_base(delta)
	_anim_timer += delta * 7.5
	if is_instance_valid(_sprite):
		_sprite.texture = FRAMES_FLOAT[int(_anim_timer) % FRAMES_FLOAT.size()]
	_chant_cd = maxf(0.0, _chant_cd - delta * speed_mult)

	if _hitstun_timer > 0.0:
		_hitstun_timer -= delta
		velocity = velocity.lerp(Vector2.ZERO, 8.0 * delta)
		move_and_slide()
		global_position.x = clampf(global_position.x, 34.0, CombatJuice.arena_right_x - 34.0)
		global_position.y = clampf(global_position.y, 82.0, 260.0)
		return

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if not is_instance_valid(player) or not _check_aggro(player):
		velocity = Vector2(0.0, sin(Time.get_ticks_msec() * 0.005) * 14.0)
		move_and_slide()
		global_position.x = clampf(global_position.x, 34.0, CombatJuice.arena_right_x - 34.0)
		global_position.y = clampf(global_position.y, 82.0, 260.0)
		return

	var to_player: Vector2 = player.global_position - global_position
	var dist := to_player.length()
	_sprite.flip_h = to_player.x > 0.0

	match _state:
		State.HOVER:
			var desired_x := clampf(player.global_position.x + (125.0 if global_position.x >= player.global_position.x else -125.0), 56.0, CombatJuice.arena_right_x - 56.0)
			var desired_y := clampf(135.0 + sin(Time.get_ticks_msec() * 0.004) * 20.0, 96.0, 178.0)
			var delta_pos := Vector2(desired_x - global_position.x, desired_y - global_position.y)
			velocity = delta_pos.limit_length(82.0 * speed_mult)
			if _chant_cd <= 0.0 and dist <= 340.0:
				_state = State.CHANTING
				_state_timer = 0.85
				if is_instance_valid(_halo_ring):
					_halo_ring.visible = true
				CombatJuice.play_sfx("boon_chime", 0.08, -8.0, false, 0.72)
				flash_sprite(Color(1.0, 0.84, 0.34), 0.75, 0.55)
		State.CHANTING:
			_state_timer -= delta * speed_mult
			velocity = Vector2(0.0, sin(Time.get_ticks_msec() * 0.015) * 10.0)
			if is_instance_valid(_halo_ring):
				_halo_ring.rotation += delta * 4.5
			_set_shader_cached("telegraph_color", Color(1.0, 0.82, 0.32))
			_set_shader_cached("telegraph_amount", 0.45 + 0.35 * absf(sin(Time.get_ticks_msec() * 0.026)))
			if _state_timer <= 0.0:
				if is_instance_valid(_halo_ring):
					_halo_ring.visible = false
				_set_shader_cached("telegraph_amount", 0.0)
				_release_bell_pulse(player)
				_state = State.HOVER
				_chant_cd = 2.8 if is_elite else 3.4
		State.STUNNED:
			_state_timer -= delta
			velocity = Vector2(0.0, move_toward(velocity.y, 40.0, 120.0 * delta))
			if _state_timer <= 0.0:
				_state = State.HOVER

	move_and_slide()
	global_position.x = clampf(global_position.x, 34.0, CombatJuice.arena_right_x - 34.0)
	global_position.y = clampf(global_position.y, 82.0, 260.0)
