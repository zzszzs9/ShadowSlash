extends CharacterBody2D

# Abyss Runemancer (符文织者): floats above arena, seals floor/platform zones with glowing Runic Flame Seals & shoots parryable orbs!
@export var is_elite: bool = false
@export var aggro_range: float = 420.0
var max_hp: int = 115
var hp: int = 115
var facing: int = -1
var speed_mult: float = 1.0
var _is_dead: bool = false
var _awakened: bool = false
var _soul_marked: bool = false
var _vuln_timer: float = 0.0

var _base_y: float = 135.0
var _cast_timer: float = 2.2 + randf_range(0.0, 0.45)
var _orb_timer: float = 3.2
var _age: float = 0.0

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
var _cast_windup: float = 0.0
var _cast_target_x: float = 0.0
var _cast_target_y: float = 326.0
var _clash_stun_timer: float = 0.0

const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const MARK_TEX := preload("res://assets/sprites/soul_mark.png")
const BLOOD_ORB_SCRIPT := preload("res://scripts/blood_orb.gd")
const SOUL_ORB_SCRIPT := preload("res://scripts/soul_orb.gd")
const FRAMES_CAST := [preload("res://assets/sprites/enemy_runemancer_0.png"), preload("res://assets/sprites/enemy_runemancer_1.png"), preload("res://assets/sprites/enemy_runemancer_2.png"), preload("res://assets/sprites/enemy_runemancer_3.png"), preload("res://assets/sprites/enemy_runemancer_4.png")]

var _player_ref: Node2D = null

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("damageable")
	collision_layer = 4
	collision_mask = 0
	_base_y = global_position.y

	if is_elite:
		max_hp = 180
	hp = max_hp

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20, 26)
	col.shape = shape
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = FRAMES_CAST[0]
	_sprite.scale = Vector2(1.16, 1.16) if is_elite else Vector2(1.0, 1.0)
	_sprite.z_index = 9
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH_SHADER
	if is_elite:
		_set_shader_cached("outline_width", 1.0)
		_set_shader_cached("outline_color", Color(0.45, 0.92, 1.0, 0.85))
	_sprite.material = _flash_mat
	var _xmas_mob_tint := Color(0.88, 0.86, 1.0)
	_sprite.modulate = _xmas_mob_tint
	add_child(_sprite)

	_mark_sprite = Sprite2D.new()
	_mark_sprite.texture = MARK_TEX
	_mark_sprite.position = Vector2(0, -28)
	_mark_sprite.visible = false
	_mark_sprite.z_index = 20
	add_child(_mark_sprite)

	var bg := ColorRect.new()
	bg.position = Vector2(-16, -22)
	bg.size = Vector2(32, 4)
	bg.color = Color(0.10, 0.08, 0.14, 0.85)
	add_child(bg)

	_hp_bar = ColorRect.new()
	_hp_bar.position = Vector2(-16, -22)
	_hp_bar.size = Vector2(32, 4)
	_hp_bar.color = Color(0.45, 0.92, 1.0)
	add_child(_hp_bar)

func can_execute() -> bool:
	if _is_dead:
		return false
	if _soul_marked:
		return true
	var thresh := 0.60 if (is_elite and _vuln_timer > 0.0) else (0.28 if is_elite else 0.40)
	return float(hp) / float(max_hp) <= thresh

func apply_soul_mark() -> void:
	_awakened = true
	if is_elite and float(hp) / float(max_hp) > 0.60:
		_vuln_timer = 4.0
	else:
		_soul_marked = true

func take_damage(amount: int, knockback: Vector2, is_crit: bool = false) -> void:
	if _is_dead:
		return
	_awakened = true
	var final_dmg := int(round(float(amount) * 1.3)) if _vuln_timer > 0.0 else amount
	hp = maxi(0, hp - final_dmg)
	_hp_bar.size.x = 32.0 * clampf(float(hp) / float(max_hp), 0.0, 1.0)
	velocity = knockback * 0.65
	CombatJuice.register_hit()
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_damage_number(global_position, final_dmg, is_crit, effects)
		CombatJuice.spawn_hit_sparks(global_position, knockback.normalized(), Color(0.48, 0.92, 1.0), 10, effects)
	_flash(Color.WHITE)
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
		CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, Color(0.48, 0.92, 1.0), 18, orb_host)
		var orb_count := (4 if is_elite else 3) + (1 if executed else 0)
		for i in range(orb_count):
			var orb := Node2D.new()
			orb.set_script(SOUL_ORB_SCRIPT)
			orb.global_position = global_position + Vector2(randf_range(-10, 10), -6)
			orb_host.add_child(orb)
	for hs in get_tree().get_nodes_in_group("boss_hazards"):
		if is_instance_valid(hs) and hs.get_meta("owner_id", 0) == get_instance_id():
			hs.queue_free()
	var _eff := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(_eff) and is_instance_valid(_sprite):
		CombatJuice.spawn_dissolve_corpse(_sprite, _eff, Color(0.85, 0.42, 1.0, 1.0))
	queue_free()

func _flash(col: Color) -> void:
	if not is_instance_valid(_flash_mat):
		return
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
	_age += delta
	_vuln_timer = maxf(0.0, _vuln_timer - delta)
	if is_instance_valid(_sprite):
		_sprite.texture = FRAMES_CAST[int(_age * 7.5) % FRAMES_CAST.size()]

	var exec_now := can_execute()
	_mark_sprite.visible = exec_now
	if exec_now:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.016)
		_set_shader_cached("outline_width", 1.0)
		_set_shader_cached("outline_color", Color(1.0, 0.22 + 0.30 * pulse, 0.32, 0.95))
	elif is_elite:
		_set_shader_cached("outline_width", 1.0)
		_set_shader_cached("outline_color", Color(0.45, 0.92, 1.0, 0.85))
	else:
		_set_shader_cached("outline_width", 0.0)

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if is_instance_valid(player):
		var dist := global_position.distance_to(player.global_position)
		if not _awakened:
			if dist <= aggro_range:
				_awakened = true
		if not _awakened:
			velocity = Vector2(0.0, (_base_y + sin(_age * 3.0) * 12.0 - global_position.y) * 2.5)
			_apply_enemy_separation(delta)
			move_and_slide()
			return

		_cast_timer -= delta * speed_mult
		_orb_timer -= delta * speed_mult
		facing = 1 if player.global_position.x >= global_position.x else -1
		_sprite.flip_h = facing < 0

		# Gently hover and keep mid-range spacing
		var desired_x := clampf(player.global_position.x - float(facing) * 170.0, 64.0, CombatJuice.arena_right_x - 64.0)
		var target_vx := clampf((desired_x - global_position.x) * 1.4, -75.0, 75.0) * speed_mult
		var target_vy := (_base_y + sin(_age * 3.0) * 16.0 - global_position.y) * 3.0
		velocity.x = move_toward(velocity.x, target_vx, 280.0 * delta)
		velocity.y = move_toward(velocity.y, target_vy, 280.0 * delta)

		if _clash_stun_timer > 0.0:
			_clash_stun_timer -= delta
			velocity = velocity.lerp(Vector2.ZERO, minf(1.0, delta * 8.0))
		elif _cast_windup > 0.0:
			_cast_windup -= delta * speed_mult
			if is_instance_valid(_flash_mat):
				_set_shader_cached("telegraph_amount", 0.45 + 0.35 * absf(sin(Time.get_ticks_msec() * 0.026)))
			if _cast_windup <= 0.0:
				if is_instance_valid(_flash_mat):
					_set_shader_cached("telegraph_amount", 0.0)
				_summon_rune_seal(Vector2(_cast_target_x, _cast_target_y))
		elif _cast_timer <= 0.0 and dist <= 380.0:
			_cast_timer = 3.4 if is_elite else 4.0
			_cast_target_x = clampf(player.global_position.x, 70.0, CombatJuice.arena_right_x - 70.0)
			var sp_r := get_world_2d().direct_space_state
			var qr := PhysicsRayQueryParameters2D.create(Vector2(_cast_target_x, player.global_position.y), Vector2(_cast_target_x, 330.0))
			qr.collision_mask = 1
			var hit_r := sp_r.intersect_ray(qr)
			var sy := float(hit_r["position"].y) if not hit_r.is_empty() else 326.0
			_cast_target_y = clampf(sy, 180.0, 326.0)
			_cast_windup = 0.45
			_flash(Color(0.45, 0.92, 1.0))
		if _clash_stun_timer <= 0.0 and _orb_timer <= 0.0 and dist <= 380.0:
			_orb_timer = 2.8 if is_elite else 3.5
			_fire_rune_orb(player.global_position)

	_apply_enemy_separation(delta)
	move_and_slide()
	global_position.x = clampf(global_position.x, 36.0, CombatJuice.arena_right_x - 36.0)
	global_position.y = clampf(global_position.y, 70.0, 260.0)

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
		global_position.x = clampf(global_position.x + clampf(sep_push, -1.2, 1.2), 36.0, CombatJuice.arena_right_x - 36.0)

func _fire_rune_orb(target_pos: Vector2) -> void:
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if not is_instance_valid(effects):
		return
	var orb := Node2D.new()
	orb.set_script(BLOOD_ORB_SCRIPT)
	orb.global_position = global_position + Vector2(float(facing) * 14.0, -4.0)
	var dir := (target_pos - orb.global_position).normalized()
	orb.set("velocity", dir * 168.0)
	orb.set("damage", 15 if is_elite else 12)
	effects.add_child(orb)
	CombatJuice.play_sfx("bow_shoot", 0.18, -5.0)

func _summon_rune_seal(seal_pos: Vector2) -> void:
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if not is_instance_valid(effects):
		return
	_flash(Color(0.45, 0.95, 1.0))
	CombatJuice.spawn_callout(global_position, "符文封锁!", Color(0.48, 0.94, 1.0), effects)

	# Single merged sequential tween for zero tween leak
	var seal := Node2D.new()
	seal.add_to_group("enemy_projectiles")
	seal.position = seal_pos
	seal.z_index = 6
	seal.add_to_group("boss_hazards")
	seal.set_meta("owner_id", get_instance_id())
	var warn := ColorRect.new()
	warn.position = Vector2(-42.0, -6.0)
	warn.size = Vector2(84.0, 6.0)
	warn.color = Color(1.0, 0.85, 0.28, 0.55)
	warn.material = CombatJuice.get_additive_material()
	seal.add_child(warn)
	effects.add_child(seal)

	var tick_cb := func():
		if not is_instance_valid(self) or _is_dead or not is_instance_valid(seal) or not seal.is_inside_tree():
			return
		var p := seal.get_tree().get_first_node_in_group("player") as CharacterBody2D
		if is_instance_valid(p):
			if absf(p.global_position.x - seal_pos.x) <= 44.0 and absf(p.global_position.y - seal_pos.y) <= 26.0:
				p.take_damage(11, Vector2(0.0, -135.0))

	var tw := seal.create_tween()
	tw.tween_property(warn, "modulate:a", 1.0, 0.65)
	tw.tween_callback(func():
		if not is_instance_valid(seal) or not seal.is_inside_tree():
			return
		warn.color = Color(0.38, 0.92, 1.0, 0.90)
		warn.position = Vector2(-42.0, -14.0)
		warn.size = Vector2(84.0, 14.0)
		if is_instance_valid(effects):
			CombatJuice.spawn_ground_pillar(seal_pos, 46.0, 26.0, Color(0.42, 0.92, 1.0, 0.88), 0.28, effects)
		CombatJuice.play_sfx("skill_wave", 0.22, -6.0)
		tick_cb.call()
	)
	for _i in range(5):
		tw.tween_interval(0.50)
		tw.tween_callback(tick_cb)
	tw.tween_property(seal, "modulate:a", 0.0, 0.25)
	tw.tween_callback(seal.queue_free)

func is_melee_clashable() -> bool:
	return (not _is_dead) and _cast_windup > 0.0

func break_guard_on_clash() -> void:
	if _is_dead:
		return
	_cast_windup = 0.0
	_clash_stun_timer = 0.65
	_vuln_timer = maxf(_vuln_timer, 3.0)
	if is_instance_valid(_flash_mat):
		_set_shader_cached("telegraph_amount", 0.0)
	var eff := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(eff):
		CombatJuice.spawn_callout(global_position + Vector2(0, -28), "断法破招!", Color(0.45, 0.96, 1.0), eff)
