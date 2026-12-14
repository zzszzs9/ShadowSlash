extends CharacterBody2D

# Abyss Shield Knight (深渊盾卫): blocks frontal attacks (-75%), vulnerable to Backstab (1.5x) & Guard-Break (Air Slam / heavy knockup / Chandelier)!
@export var is_elite: bool = false
@export var aggro_range: float = 420.0
var max_hp: int = 165
var hp: int = 165
var facing: int = -1
var speed_mult: float = 1.0
var _is_dead: bool = false
var _awakened: bool = false
var _soul_marked: bool = false
var _vuln_timer: float = 0.0
var _guard_broken_timer: float = 0.0

enum State { PATROL, WINDUP, BASH, RECOVER }
var _state: State = State.PATROL
var _state_timer: float = 0.0
var _bash_cooldown: float = 1.6 + randf_range(0.0, 0.45)
var _bash_hit_done: bool = false
var _anim_clock: float = 0.0
const FRAMES_WALK := [preload("res://assets/sprites/enemy_shield_knight_0.png"), preload("res://assets/sprites/enemy_shield_knight_1.png"), preload("res://assets/sprites/enemy_shield_knight_2.png"), preload("res://assets/sprites/enemy_shield_knight_3.png"), preload("res://assets/sprites/enemy_shield_knight_4.png"), preload("res://assets/sprites/enemy_shield_knight_5.png")]

var _sprite: Sprite2D
var _mark_sprite: Sprite2D
var _hp_bar: ColorRect
var _flash_mat: ShaderMaterial
var _shader_param_cache: Dictionary = {}

func _set_shader_cached(param: String, val: Variant) -> void:
	if not is_instance_valid(_flash_mat):
		return
	if _shader_param_cache.has(param) and _shader_param_cache[param] == val:
		return
	_shader_param_cache[param] = val
	_flash_mat.set_shader_parameter(param, val)
var _flash_tween: Tween = null
var _turn_cd: float = 0.0

const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const MARK_TEX := preload("res://assets/sprites/soul_mark.png")
const SOUL_ORB_SCRIPT := preload("res://scripts/soul_orb.gd")

var _player_ref: Node2D = null

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("damageable")
	collision_layer = 4
	collision_mask = 1

	if is_elite:
		max_hp = 260
	hp = max_hp

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20, 30)
	col.shape = shape
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = FRAMES_WALK[0]
	_sprite.scale = Vector2(1.18, 1.18) if is_elite else Vector2(1.02, 1.02)
	_sprite.z_index = 9
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH_SHADER
	if is_elite:
		_set_shader_cached("outline_width", 1.0)
		_set_shader_cached("outline_color", Color(0.95, 0.72, 0.25, 0.85))
	_sprite.material = _flash_mat
	var _xmas_mob_tint := Color(0.98, 0.88, 0.84)
	_sprite.modulate = _xmas_mob_tint
	add_child(_sprite)

	_mark_sprite = Sprite2D.new()
	_mark_sprite.texture = MARK_TEX
	_mark_sprite.position = Vector2(0, -32)
	_mark_sprite.visible = false
	_mark_sprite.z_index = 20
	add_child(_mark_sprite)

	var bg := ColorRect.new()
	bg.position = Vector2(-18, -24)
	bg.size = Vector2(36, 4)
	bg.color = Color(0.10, 0.08, 0.14, 0.85)
	add_child(bg)

	_hp_bar = ColorRect.new()
	_hp_bar.position = Vector2(-18, -24)
	_hp_bar.size = Vector2(36, 4)
	_hp_bar.color = Color(0.95, 0.72, 0.25) if is_elite else Color(0.45, 0.82, 0.96)
	add_child(_hp_bar)

func can_execute() -> bool:
	if _is_dead:
		return false
	if _soul_marked:
		return true
	var thresh := 0.60 if (is_elite and _vuln_timer > 0.0) else (0.28 if is_elite else 0.35)
	return float(hp) / float(max_hp) <= thresh

func apply_soul_mark() -> void:
	_awakened = true
	if is_elite and float(hp) / float(max_hp) > 0.60:
		_vuln_timer = 4.0
	else:
		_soul_marked = true
	_guard_broken_timer = maxf(_guard_broken_timer, 3.0)

func take_damage(amount: int, knockback: Vector2, is_crit: bool = false) -> void:
	if _is_dead:
		return
	_awakened = true
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref

	# Determine true attack travel direction via knockback.x (works for Shadow Echoes, Waves & Player!)
	var hit_travel_dir := int(signf(knockback.x))
	if hit_travel_dir == 0 and is_instance_valid(player):
		hit_travel_dir = 1 if global_position.x >= player.global_position.x else -1
	var hit_from_front := (_guard_broken_timer <= 0.0 and _state != State.RECOVER and hit_travel_dir == -facing)
	var is_backstab := (hit_travel_dir == facing)

	# Heavy vertical knockup (Air Slam / Chandelier) breaks shield immediately & interrupts bash!
	if knockback.y <= -125.0 and _guard_broken_timer <= 0.0:
		_guard_broken_timer = 3.5
		hit_from_front = false
		_state = State.RECOVER
		_state_timer = 0.55
		if is_instance_valid(effects):
			CombatJuice.spawn_callout(global_position, "破盾!", Color(1.0, 0.84, 0.28), effects)
			CombatJuice.spawn_ring_wave(global_position, 6.0, 44.0, Color(1.0, 0.78, 0.28, 0.92), 0.22, effects, 3.0, 1.0)
		CombatJuice.play_sfx("parry_clang", 0.08, -2.0)

	var final_dmg := amount
	var final_crit := is_crit
	if hit_from_front:
		final_dmg = maxi(3, int(round(float(amount) * 0.25)))
		final_crit = false
		velocity.x = knockback.x * 0.25
		if is_instance_valid(effects):
			CombatJuice.spawn_hit_sparks(global_position + Vector2(facing * 12.0, -2.0), Vector2(facing, -0.3), Color(0.55, 0.92, 1.0), 8, effects)
			CombatJuice.spawn_callout(global_position, "正面格挡!", Color(0.65, 0.88, 1.0), effects)
		CombatJuice.play_sfx("parry_clang", 0.16, -4.0)
	else:
		# True backstab bonus (works from Shadow Echo flanking behind the knight!)
		if is_backstab:
			final_dmg = int(round(float(final_dmg) * 1.5))
			final_crit = true
			if is_instance_valid(effects):
				CombatJuice.spawn_callout(global_position + Vector2(0, -14), "背刺 ×1.5!", Color(1.0, 0.78, 0.28), effects)
		if _vuln_timer > 0.0:
			final_dmg = int(round(float(final_dmg) * 1.3))
		velocity = knockback * (0.45 if is_elite else 0.72)
		if is_instance_valid(effects):
			CombatJuice.spawn_hit_sparks(global_position, knockback.normalized(), Color(1.0, 0.45, 0.35), 10, effects)

	hp = maxi(0, hp - final_dmg)
	_hp_bar.size.x = 36.0 * clampf(float(hp) / float(max_hp), 0.0, 1.0)
	CombatJuice.register_hit()
	if is_instance_valid(effects):
		CombatJuice.spawn_damage_number(global_position, final_dmg, final_crit, effects)
	_flash(Color(0.55, 0.92, 1.0) if hit_from_front else Color.WHITE)
	if hp <= 0:
		_die(effects)

func execute_kill(effects: Node) -> void:
	if _is_dead:
		return
	hp = 0
	_die(effects, true)

func _die(effects: Node, executed: bool = false) -> void:
	if _is_dead:
		return
	_is_dead = true
	for ch in get_children():
		if ch.has_method("on_host_killed"):
			ch.on_host_killed(global_position)
	remove_from_group("enemies")
	remove_from_group("damageable")
	CombatJuice.register_kill()
	var orb_host: Node = effects if is_instance_valid(effects) else get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(orb_host):
		CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, Color(0.48, 0.88, 1.0), 18, orb_host)
		var orb_count := (4 if is_elite else 3) + (1 if executed else 0)
		for i in range(orb_count):
			var orb := Node2D.new()
			orb.set_script(SOUL_ORB_SCRIPT)
			orb.global_position = global_position + Vector2(randf_range(-10, 10), -6)
			orb_host.add_child(orb)
	var _eff := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(_eff) and is_instance_valid(_sprite):
		CombatJuice.spawn_dissolve_corpse(_sprite, _eff, Color(0.45, 0.85, 1.0, 1.0))
	queue_free()

func _flash(col: Color) -> void:
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	_flash_mat.set_shader_parameter("flash_color", col)
	_flash_mat.set_shader_parameter("flash_amount", 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float):
		if is_instance_valid(_flash_mat):
			_flash_mat.set_shader_parameter("flash_amount", v)
	, 1.0, 0.0, 0.14)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_vuln_timer = maxf(0.0, _vuln_timer - delta)
	_guard_broken_timer = maxf(0.0, _guard_broken_timer - delta)
	_bash_cooldown = maxf(0.0, _bash_cooldown - delta * speed_mult)
	_anim_clock += delta * (13.0 if _state == State.BASH else 8.5)
	if is_instance_valid(_sprite):
		_sprite.texture = FRAMES_WALK[int(_anim_clock) % FRAMES_WALK.size()]

	var exec_now := can_execute()
	_mark_sprite.visible = exec_now
	if exec_now:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.016)
		_set_shader_cached("outline_width", 1.0)
		_set_shader_cached("outline_color", Color(1.0, 0.22 + 0.30 * pulse, 0.32, 0.95))
	elif _guard_broken_timer > 0.0:
		_set_shader_cached("outline_width", 1.0)
		_set_shader_cached("outline_color", Color(1.0, 0.85, 0.25, 0.85))
	elif is_elite:
		_set_shader_cached("outline_width", 1.0)
		_set_shader_cached("outline_color", Color(0.95, 0.72, 0.25, 0.85))
	else:
		_set_shader_cached("outline_width", 0.0)

	if not is_on_floor():
		velocity.y += 980.0 * delta

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if is_instance_valid(player):
		if not _awakened:
			if global_position.distance_to(player.global_position) <= aggro_range:
				_awakened = true
		if not _awakened:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			_apply_enemy_separation(delta)
			move_and_slide()
			return
		var dx := player.global_position.x - global_position.x
		var dy := player.global_position.y - global_position.y
		_turn_cd = maxf(0.0, _turn_cd - delta)
		match _state:
			State.PATROL:
				if is_instance_valid(_flash_mat):
					_set_shader_cached("telegraph_amount", 0.0)
				if _guard_broken_timer <= 0.0 and absf(dx) > 14.0 and _turn_cd <= 0.0 and absf(dy) <= 40.0:
					var new_f := 1 if dx > 0.0 else -1
					if new_f != facing:
						facing = new_f
						_turn_cd = 0.32
				var spd := (52.0 if _guard_broken_timer > 0.0 else 72.0) * speed_mult
				velocity.x = move_toward(velocity.x, float(facing) * spd, 420.0 * delta)
				if absf(dx) <= 105.0 and absf(dy) <= 36.0 and _bash_cooldown <= 0.0 and _guard_broken_timer <= 0.0:
					_state = State.WINDUP
					_state_timer = 0.48
					velocity.x = 0.0
					_flash(Color(1.0, 0.78, 0.28))
			State.WINDUP:
				_state_timer -= delta * speed_mult
				velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
				if is_instance_valid(_flash_mat):
					_set_shader_cached("telegraph_amount", 0.40 + 0.40 * absf(sin(Time.get_ticks_msec() * 0.022)))
				if _state_timer <= 0.0:
					if is_instance_valid(_flash_mat):
						_set_shader_cached("telegraph_amount", 0.0)
					_state = State.BASH
					_state_timer = 0.28
					_bash_hit_done = false
					velocity.x = float(facing) * (265.0 * speed_mult)
					CombatJuice.play_sfx("slash_heavy", 0.12, -4.0)
			State.BASH:
				_state_timer -= delta
				if is_on_floor() and global_position.y < 300.0:
					var sp := get_world_2d().direct_space_state
					var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(float(facing) * 18.0, 2.0), global_position + Vector2(float(facing) * 18.0, 32.0))
					q.collision_mask = 1
					if sp.intersect_ray(q).is_empty():
						velocity.x = 0.0
						_state = State.RECOVER
						_state_timer = 0.35
				if not _bash_hit_done and absf(dy) <= 36.0 and player.global_position.distance_to(global_position) <= 30.0:
					_bash_hit_done = true
					player.take_damage(20 if is_elite else 15, Vector2(float(facing) * 210.0, -110.0))
				if _state_timer <= 0.0:
					_state = State.RECOVER
					_state_timer = 0.75
					_bash_cooldown = 2.2
			State.RECOVER:
				if is_instance_valid(_flash_mat):
					_set_shader_cached("telegraph_amount", 0.0)
				_state_timer -= delta
				velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
				if _state_timer <= 0.0:
					_state = State.PATROL

	_sprite.flip_h = facing < 0
	_apply_enemy_separation(delta)
	move_and_slide()
	global_position.x = clampf(global_position.x, 28.0, CombatJuice.arena_right_x - 28.0)

func _apply_enemy_separation(delta: float) -> void:
	var sep_push := 0.0
	for other in get_tree().get_nodes_in_group("enemies"):
		if other != self and is_instance_valid(other) and not other.is_in_group("bosses"):
			var dx: float = global_position.x - (other as Node2D).global_position.x
			var dy: float = absf(global_position.y - (other as Node2D).global_position.y)
			if dy < 24.0 and absf(dx) < 22.0:
				var push_dir: float = 1.0 if dx >= 0.0 else -1.0
				sep_push += push_dir * (22.0 - absf(dx)) * 1.4 * delta
	if sep_push != 0.0:
		global_position.x = clampf(global_position.x + clampf(sep_push, -1.2, 1.2), 28.0, CombatJuice.arena_right_x - 28.0)

func is_melee_clashable() -> bool:
	return (not _is_dead) and (_state == State.WINDUP or _state == State.BASH)

func break_guard_on_clash() -> void:
	if _is_dead:
		return
	_guard_broken_timer = maxf(_guard_broken_timer, 3.2)
	if is_instance_valid(_flash_mat):
		_set_shader_cached("telegraph_amount", 0.0)
	_state = State.RECOVER
	_state_timer = 0.65
