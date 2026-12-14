extends CharacterBody2D

signal boss_hp_changed(hp: int, max_hp: int, phase2: bool, boss_title: String)
signal boss_defeated

@export var max_hp: int = 1400
var hp: int = 1400
var facing: int = -1
var phase2: bool = false
var soul_marked: bool = false
var _is_dead: bool = false
var max_posture: float = 180.0
var posture: float = 180.0
var _stagger_timer: float = 0.0
var _mark_timer: float = 0.0

enum State { IDLE, MELEE_WINDUP, MELEE_SWING, CHARGE_WINDUP, CHARGING, SWORD_RAIN, SLAM_WINDUP, SLAM_JUMP, SLAM_FALL, STUNNED }
var _state: State = State.IDLE
var _state_timer: float = 0.8
var _charge_dir: int = -1
var _charge_hit_done: bool = false
var _melee_hit_done: bool = false
var _last_attack: String = ""

const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const SOUL_MARK_TEX := preload("res://assets/sprites/soul_mark.png")
const SKY_SWORD_SCRIPT := preload("res://scripts/sky_sword.gd")
const GROUND_WAVE_SCRIPT := preload("res://scripts/ground_wave.gd")
const SOUL_ORB_SCRIPT := preload("res://scripts/soul_orb.gd")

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
var _sprite: Sprite2D
var _base_scale: Vector2 = Vector2.ONE
var _anim_clock: float = 0.0
const FRAMES_IDLE := [preload("res://assets/sprites/boss_idle_0.png"), preload("res://assets/sprites/boss_idle_1.png"), preload("res://assets/sprites/boss_idle_2.png"), preload("res://assets/sprites/boss_idle_3.png")]
const FRAMES_ATK := [preload("res://assets/sprites/boss_atk_0.png"), preload("res://assets/sprites/boss_atk_1.png"), preload("res://assets/sprites/boss_atk_2.png"), preload("res://assets/sprites/boss_atk_3.png"), preload("res://assets/sprites/boss_atk_4.png"), preload("res://assets/sprites/boss_atk_5.png")]
const FRAMES_RAGE := [preload("res://assets/sprites/boss_rage_0.png"), preload("res://assets/sprites/boss_rage_1.png"), preload("res://assets/sprites/boss_rage_2.png"), preload("res://assets/sprites/boss_rage_3.png")]
var _mark_sprite: Sprite2D
var _telegraph_line: Line2D

func _get_narrative() -> Dictionary:
	return ChapterData.BOSS_NARRATIVE["boss"]

var _player_ref: Node2D = null

func _ready() -> void:
	add_to_group("damageable")
	add_to_group("enemies")
	add_to_group("bosses")
	hp = max_hp

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(28, 42)
	col.shape = shape
	col.position = Vector2(0, 2)
	add_child(col)
	collision_layer = 4
	collision_mask = 1

	_sprite = Sprite2D.new()
	_sprite.texture = FRAMES_IDLE[0]
	_sprite.scale = Vector2(1.15, 1.15)
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH_SHADER
	_sprite.material = _flash_mat
	_base_scale = _sprite.scale
	add_child(_sprite)

	_mark_sprite = Sprite2D.new()
	_mark_sprite.texture = SOUL_MARK_TEX
	_mark_sprite.position = Vector2(0, -40)
	_mark_sprite.scale = Vector2(1.5, 1.5)
	_mark_sprite.visible = false
	_mark_sprite.z_index = 35
	add_child(_mark_sprite)

	_telegraph_line = Line2D.new()
	_telegraph_line.width = 4.0
	_telegraph_line.default_color = Color(1.0, 0.2, 0.25, 0.75)
	_telegraph_line.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	_telegraph_line.visible = false
	_telegraph_line.z_index = 14
	add_child(_telegraph_line)

	boss_hp_changed.emit(hp, max_hp, phase2, str(_get_narrative()["title"]))

func _flash_boss(col: Color, start_val: float = 1.0, dur: float = 0.11) -> void:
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

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	if _mark_timer > 0.0:
		_mark_timer -= delta
		if _mark_timer <= 0.0:
			soul_marked = false
	if _stagger_timer > 0.0:
		_stagger_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		if not is_on_floor():
			velocity.y += 1050.0 * delta
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = true
		if _stagger_timer <= 0.0:
			posture = max_posture
			_state = State.IDLE
			_state_timer = 0.45
			if is_instance_valid(_flash_mat):
				_set_shader_cached("outline_width", 1.2 if phase2 else 0.0)
				_set_shader_cached("outline_color", Color(1.0, 0.28, 0.36, 0.9))
			if is_instance_valid(_mark_sprite):
				_mark_sprite.visible = can_execute()
		move_and_slide()
		return
	_anim_clock += delta
	if is_instance_valid(_sprite):
		_sprite.scale = _sprite.scale.lerp(_base_scale, min(1.0, delta * 16.0))
		if _state == State.MELEE_WINDUP or _state == State.MELEE_SWING or _state == State.CHARGING:
			_sprite.texture = FRAMES_ATK[int(_anim_clock * 12.0) % FRAMES_ATK.size()]
		elif phase2 or _state == State.CHARGE_WINDUP or _state == State.SLAM_WINDUP:
			_sprite.texture = FRAMES_RAGE[int(_anim_clock * 10.0) % FRAMES_RAGE.size()]
		else:
			_sprite.texture = FRAMES_IDLE[int(_anim_clock * 6.5) % FRAMES_IDLE.size()]
	if not is_on_floor():
		velocity.y += 1050.0 * delta

	if is_instance_valid(_mark_sprite):
		_mark_sprite.visible = can_execute()
		if _mark_sprite.visible:
			_mark_sprite.position.y = -40.0 + sin(Time.get_ticks_msec() * 0.012) * 3.0

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if not is_instance_valid(player):
		move_and_slide()
		return

	_state_timer -= delta

	match _state:
		State.IDLE:
			var dx: float = player.global_position.x - global_position.x
			facing = 1 if dx > 0.0 else -1
			velocity.x = facing * (96.0 if phase2 else 74.0)
			if _state_timer <= 0.0:
				_choose_next_attack(player)

		State.MELEE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 650.0 * delta)
			if _state_timer <= 0.0:
				_state = State.MELEE_SWING
				_state_timer = 0.24
				_melee_hit_done = false
				_sprite.scale = Vector2(_base_scale.x * 1.32, _base_scale.y * 0.82)
				velocity.x = facing * 135.0
				CombatJuice.play_sfx("slash_heavy", 0.05, -2.0)

		State.MELEE_SWING:
			velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
			if not _melee_hit_done and global_position.distance_to(player.global_position) <= 68.0:
				_melee_hit_done = true
				if player.has_method("take_damage"):
					var push_dir := 1.0 if player.global_position.x >= global_position.x else -1.0
					player.take_damage(20 if phase2 else 16, Vector2(push_dir * 195.0, -125.0))
			if _state_timer <= 0.0:
				_state = State.IDLE
				_state_timer = 0.55 if phase2 else 0.78

		State.CHARGE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			_telegraph_line.visible = true
			_telegraph_line.set_point_position(1, Vector2(_charge_dir * 260.0, 0.0))
			_set_shader_cached("telegraph_color", Color(1.0, 0.2, 0.25))
			_set_shader_cached("telegraph_amount", 0.55 if int(Time.get_ticks_msec() / 65) % 2 == 0 else 0.1)
			if _state_timer <= 0.0:
				if is_instance_valid(_telegraph_line):
					_telegraph_line.visible = false
				_set_shader_cached("telegraph_amount", 0.0)
				_state = State.CHARGING
				_state_timer = 0.42
				_charge_hit_done = false
				CombatJuice.play_sfx("slash_heavy", 0.06, -2.0)

		State.CHARGING:
			velocity.x = _charge_dir * (390.0 if phase2 else 330.0)
			if not _charge_hit_done and global_position.distance_to(player.global_position) <= 38.0:
				_charge_hit_done = true
				if player.has_method("take_damage"):
					player.take_damage(18 if phase2 else 14, Vector2(_charge_dir * 180.0, -120.0))
			if is_on_wall():
				_state = State.STUNNED
				_state_timer = 0.35
				velocity.x = -float(_charge_dir) * 90.0
				CombatJuice.shake(5.5, Vector2(_charge_dir, 0))
				var effects := _get_effects_layer()
				CombatJuice.spawn_hit_sparks(global_position + Vector2(_charge_dir * 14.0, 0), Vector2(-_charge_dir, -0.4), Color(1.0, 0.78, 0.32), 14, effects)
				CombatJuice.spawn_callout(global_position + Vector2(0, -34), "撞墙硬直!", Color(1.0, 0.84, 0.32), effects)
				take_posture_damage(20.0)
			elif _state_timer <= 0.0:
				_state = State.IDLE
				_state_timer = 0.58 if phase2 else 0.85

		State.SWORD_RAIN:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			if _state_timer <= 0.0:
				_state = State.IDLE
				_state_timer = 0.62 if phase2 else 0.90

		State.SLAM_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 650.0 * delta)
			_sprite.scale = Vector2(_base_scale.x * 1.25, _base_scale.y * 0.75)
			if _state_timer <= 0.0:
				_state = State.SLAM_JUMP
				_state_timer = 0.24
				velocity.y = -395.0
				velocity.x = signf(player.global_position.x - global_position.x) * 155.0
				CombatJuice.play_sfx("jump", 0.1, -2.0)

		State.SLAM_JUMP:
			if _state_timer <= 0.0 and velocity.y >= 0.0:
				_state = State.SLAM_FALL
				_state_timer = 1.1
				velocity.y = 480.0

		State.SLAM_FALL:
			if is_on_floor() and global_position.y < 306.0:
				global_position.y += 8.0
				velocity.y = 480.0
			elif (is_on_floor() and global_position.y >= 306.0) or global_position.y >= 312.0 or _state_timer <= 0.0:
				_on_slam_impact()
				_state = State.IDLE
				_state_timer = 0.72

		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
			if _state_timer <= 0.0:
				_state = State.IDLE
				_state_timer = 0.5

	_sprite.flip_h = facing > 0
	move_and_slide()
	global_position.x = clampf(global_position.x, 36.0, CombatJuice.arena_right_x - 36.0)

func _choose_next_attack(player: Node2D) -> void:
	var dist := global_position.distance_to(player.global_position)
	# Punish point-blank face-tanking with a telegraphed Melee Cleave
	if dist < 74.0 and _last_attack != "melee" and randf() < 0.60:
		_last_attack = "melee"
		_state = State.MELEE_WINDUP
		facing = 1 if player.global_position.x >= global_position.x else -1
		_state_timer = 0.34 if phase2 else 0.38
		_flash_boss(Color(1.0, 0.45, 0.18), 0.75, _state_timer)
		return

	var options: Array[String] = ["charge", "sword_rain"]
	if phase2 or player.global_position.y < 230.0:
		options.append("slam")
	if options.size() > 1 and options.has(_last_attack):
		options.erase(_last_attack)

	var picked: String = options[randi() % options.size()]
	_last_attack = picked

	match picked:
		"slam":
			_state = State.SLAM_WINDUP
			_state_timer = 0.32
			_flash_boss(Color(0.88, 0.32, 1.0), 0.7, 0.30)
		"charge":
			_state = State.CHARGE_WINDUP
			_charge_dir = 1 if player.global_position.x >= global_position.x else -1
			facing = _charge_dir
			_state_timer = 0.50 if phase2 else 0.62
		"sword_rain":
			_state = State.SWORD_RAIN
			_state_timer = 0.65
			_spawn_sky_swords(player)

func _spawn_sky_swords(player: Node2D) -> void:
	var effects := _get_effects_layer()
	CombatJuice.play_sfx("boss_roar", 0.1, -4.0)
	var px: float = player.global_position.x
	var offsets := [-130.0, -78.0, -26.0, 26.0, 78.0, 130.0] if phase2 else [-90.0, -30.0, 30.0, 90.0]
	var max_x := CombatJuice.arena_right_x - 36.0
	for off in offsets:
		var sw := Node2D.new()
		sw.set_script(SKY_SWORD_SCRIPT)
		sw.set("target_x", clampf(px + off, 36.0, max_x))
		sw.set("floor_y", 312.0)
		effects.add_child(sw)

func _on_slam_impact() -> void:
	var effects := _get_effects_layer()
	CombatJuice.shake(7.2, Vector2.DOWN)
	CombatJuice.play_sfx("execute_boom", 0.1, -3.0)
	CombatJuice.spawn_hit_sparks(global_position + Vector2(0, 18), Vector2.UP, Color(0.85, 0.3, 1.0), 22, effects)

	# Direct slam body impact hitbox so standing under the Boss is unsafe
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player) and global_position.distance_to(player.global_position) <= 72.0:
		if player.has_method("take_damage"):
			var push_x := 1.0 if player.global_position.x >= global_position.x else -1.0
			player.take_damage(18, Vector2(push_x * 185.0, -140.0))

	# Spawn ground waves at the actual landing elevation (floor or platform)
	var wave_y := global_position.y + 14.0
	for d in [-1, 1]:
		var gw := Node2D.new()
		gw.set_script(GROUND_WAVE_SCRIPT)
		gw.global_position = Vector2(global_position.x, wave_y)
		gw.set("direction", d)
		effects.add_child(gw)

func can_execute() -> bool:
	if _is_dead:
		return false
	return _stagger_timer > 0.0 or float(hp) / float(max_hp) <= 0.15

func take_damage(amount: int, knockback: Vector2, is_crit: bool = false, bypass_phase_cap: bool = false) -> void:
	if _is_dead:
		return
	CombatJuice.register_hit()
	if soul_marked:
		amount = int(round(float(amount) * 1.20))
	if not bypass_phase_cap:
		amount = mini(amount, maxi(1, int(round(float(max_hp) * 0.22))))
	hp -= amount
	if not phase2 and not bypass_phase_cap and hp <= int(float(max_hp) * 0.50):
		hp = maxi(1, int(float(max_hp) * 0.50))
	elif not phase2 and bypass_phase_cap:
		hp = maxi(1, hp)
	var entering_phase2 := (not phase2 and hp > 0 and float(hp) / float(max_hp) <= 0.5)
	if not bypass_phase_cap and hp > 0 and not entering_phase2:
		take_posture_damage(float(amount) * 0.28)
	if hp > 0 and float(hp) / float(max_hp) <= 0.15:
		apply_soul_mark()

	var narr := _get_narrative()
	# Trigger Phase 2 at 50% HP BEFORE emitting HUD signal!
	if entering_phase2:
		phase2 = true
		if is_instance_valid(_telegraph_line):
			_telegraph_line.visible = false
		if is_instance_valid(_flash_mat):
			_set_shader_cached("telegraph_amount", 0.0)
			if _stagger_timer <= 0.0:
				_set_shader_cached("outline_width", 1.2)
				_set_shader_cached("outline_color", Color(1.0, 0.28, 0.36, 0.9))
		CombatJuice.play_sfx("boss_roar", 0.04, -1.0, true, -1.0, true)
		CombatJuice.shake(7.5, Vector2.UP)
		CombatJuice.trigger_shockwave(global_position, 0.038, 0.36)
		CombatEventBus.boss_phase2_entered.emit(str(narr["title"]), str(narr["phase2"]), Color(0.56, 0.92, 1.0))
		var ef_x := get_tree().get_first_node_in_group("effects_layer")
		if is_instance_valid(ef_x):
			CombatJuice.spawn_ring_wave(global_position, 14.0, 150.0, Color(0.56, 0.94, 1.0, 0.92), 0.35, ef_x, 4.5, 1.0)
			CombatJuice.spawn_hit_sparks(global_position, Vector2(0, -1), Color(1.0, 0.86, 0.36), 14, ef_x)
		if _stagger_timer <= 0.0:
			_state = State.STUNNED
			_state_timer = 1.15
			var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
			if is_instance_valid(player):
				if global_position.distance_to(player.global_position) <= 125.0:
					var push_dir := 1.0 if player.global_position.x >= global_position.x else -1.0
					player.velocity = Vector2(push_dir * 260.0, -145.0)
				_spawn_sky_swords(player)

	boss_hp_changed.emit(maxi(0, hp), max_hp, phase2, str(narr["title_p2"] if phase2 else narr["title"]))

	# Boss has poise: only slightly nudged by knockback
	velocity.x += knockback.x * 0.16

	_sprite.scale = Vector2(_base_scale.x * 0.72, _base_scale.y * 1.28)
	_flash_boss(Color.WHITE, 1.0, 0.11)

	var effects := _get_effects_layer()
	CombatJuice.spawn_damage_number(global_position, amount, is_crit, effects)
	CombatJuice.spawn_hit_sparks(global_position, knockback, Color(1.0, 0.3, 0.4) if is_crit else Color(0.95, 0.92, 0.85), 10, effects)

	if hp <= 0:
		_die(effects, false)

func execute_kill(effects_parent: Node) -> void:
	if _is_dead:
		return
	if _stagger_timer > 0.0 and float(hp) > float(max_hp) * 0.15:
		_stagger_timer = 0.0
		posture = max_posture
		_state = State.IDLE
		_state_timer = 0.45
		var p_node := get_tree().get_first_node_in_group("player")
		var pct := CombatEventBus.get_boss_phase_execute_pct(0.18, p_node)
		var phase_dmg := int(round(float(max_hp) * pct))
		if is_instance_valid(_flash_mat):
			_set_shader_cached("outline_width", 1.2 if phase2 else 0.0)
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = can_execute()
		CombatJuice.unlock_achievement("posture_king")
		CombatJuice.spawn_callout(global_position + Vector2(0, -34), "破韧吞噬 -%d!" % phase_dmg, Color(1.0, 0.84, 0.24), effects_parent)
		CombatJuice.spawn_callout(global_position + Vector2(0, -52), str(_get_narrative()["devour"]), Color(0.96, 0.76, 0.88), effects_parent)
		take_damage(phase_dmg, Vector2.ZERO, true, true)
		return
	_execute_lethal_kill(effects_parent)

func _execute_lethal_kill(effects_parent: Node) -> void:
	if _is_dead:
		return
	hp = 0
	boss_hp_changed.emit(0, max_hp, phase2, str(_get_narrative()["title_p2" if phase2 else "title"]))
	CombatJuice.spawn_damage_number(global_position, 999, true, effects_parent)
	_die(effects_parent, true)

func _die(effects_parent: Node, executed: bool) -> void:
	if _is_dead:
		return
	_is_dead = true
	if is_instance_valid(_mark_sprite):
		_mark_sprite.visible = false
	for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()
	remove_from_group("damageable")
	remove_from_group("enemies")
	CombatJuice.register_kill()
	CombatJuice.hitstop(0.22 if executed else 0.14, 0.02)
	CombatJuice.shake(9.0, Vector2.UP)
	CombatJuice.play_sfx("victory_fanfare", 0.0, -2.0)
	CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, Color(1.0, 0.82, 0.25), 36, effects_parent)
	CombatJuice.spawn_callout(global_position + Vector2(0, -32), str(_get_narrative()["death"]), Color(1.0, 0.86, 0.56), effects_parent)
	for i in range(6):
		var orb := Node2D.new()
		orb.set_script(SOUL_ORB_SCRIPT)
		orb.global_position = global_position + Vector2(randf_range(-16, 16), -12)
		effects_parent.add_child(orb)
	boss_defeated.emit()
	var _eff := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(_eff) and is_instance_valid(_sprite):
		CombatJuice.spawn_dissolve_corpse(_sprite, _eff, Color(1.0, 0.72, 0.24, 1.0))
	queue_free()

func _get_effects_layer() -> Node:
	var layer := get_tree().get_first_node_in_group("effects_layer")
	return layer if is_instance_valid(layer) else get_parent()

func get_posture_ratio() -> float:
	if _stagger_timer > 0.0:
		return clampf(_stagger_timer / 3.2, 0.0, 1.0)
	return clampf(posture / maxf(1.0, max_posture), 0.0, 1.0)

func is_staggered() -> bool:
	return _stagger_timer > 0.0

func apply_soul_mark() -> void:
	if _is_dead:
		return
	soul_marked = true
	_mark_timer = 5.0
	take_posture_damage(22.0)

func take_posture_damage(amount: float) -> void:
	if _is_dead or hp <= 0 or _stagger_timer > 0.0:
		return
	posture = maxf(0.0, posture - amount)
	if posture <= 0.0:
		_stagger_timer = 3.2
		_state = State.IDLE
		_state_timer = 0.45
		velocity.x = 0.0
		if is_instance_valid(_telegraph_line):
			_telegraph_line.visible = false
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = true
		if is_instance_valid(_flash_mat):
			_set_shader_cached("telegraph_amount", 0.0)
			_set_shader_cached("outline_width", 2.0)
			_set_shader_cached("outline_color", Color(1.0, 0.86, 0.24, 1.0))
		var effects := _get_effects_layer()
		CombatJuice.hitstop(0.085, 0.03)
		CombatJuice.shake(7.2, Vector2.UP)
		CombatJuice.zoom_punch(0.08)
		CombatJuice.trigger_shockwave(global_position, 0.036, 0.36)
		CombatJuice.trigger_impact_frame(0.060)
		CombatEventBus.boss_posture_broken.emit(self, global_position)
		CombatJuice.play_sfx("aegis_break", 0.06, -1.0)
		CombatJuice.spawn_callout(global_position + Vector2(0, -28), "魂韧崩解! 可处决!", Color(1.0, 0.88, 0.26), effects)
		CombatJuice.spawn_ring_wave(global_position, 10.0, 96.0, Color(1.0, 0.86, 0.28, 0.95), 0.30, effects, 4.5, 1.0)

func is_melee_clashable() -> bool:
	if _is_dead:
		return false
	return _state == State.MELEE_WINDUP or _state == State.MELEE_SWING or (_state == State.CHARGE_WINDUP and _state_timer <= 0.18) or _state == State.CHARGING

func break_guard_on_clash() -> void:
	if _is_dead or not is_melee_clashable():
		return
	_state = State.STUNNED
	_state_timer = 0.42
	if phase2:
		CombatJuice.unlock_achievement("phase2_breaker")
		take_posture_damage(18.0)
		var p2_ef := _get_effects_layer()
		if is_instance_valid(p2_ef):
			CombatJuice.spawn_ring_wave(global_position, 10.0, 96.0, Color(1.0, 0.84, 0.30, 0.96), 0.28, p2_ef, 4.4, 1.0)
			CombatJuice.spawn_callout(global_position + Vector2(-42.0, -44.0), "★ 二阶破招 · 魂韧溃散!", Color(1.0, 0.90, 0.36), p2_ef)
	_telegraph_line.visible = false
	if is_instance_valid(_flash_mat):
		_set_shader_cached("telegraph_amount", 0.0)
	velocity.x = -float(facing) * 110.0
	_flash_boss(Color(1.0, 0.92, 0.36), 1.0, 0.18)
	take_posture_damage(28.0)
	CombatJuice.spawn_callout(global_position + Vector2(0, -34), "拼刀破招!", Color(1.0, 0.92, 0.36), _get_effects_layer())
