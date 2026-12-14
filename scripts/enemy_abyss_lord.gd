extends CharacterBody2D

# Act 3 Final Boss: 虚空审判者 · 终焉领主 (Abyssal Arbiter)
# Destroys arena platforms with Void Shatter Slam, blinks for Cross Slashes, fires Void Orbs, and unleashes Phase 2 Judgement Pillars!
signal boss_hp_changed(hp: int, max_hp: int, phase2: bool, boss_title: String)
signal boss_defeated

var max_hp: int = 3200
var hp: int = 3200
var phase2: bool = false
var facing: int = -1
var soul_marked: bool = false
var _is_dead: bool = false
var max_posture: float = 240.0
var posture: float = 240.0
var _stagger_timer: float = 0.0
var _mark_timer: float = 0.0

enum State { IDLE, SHATTER_WINDUP, SHATTER_SLAM, BLINK_WINDUP, BLINK_STRIKE, PILLAR_CAST, ORB_CAST }
var _state: State = State.IDLE
var _state_timer: float = 1.1
var _last_move: int = -1
var _target_plat: Node = null
var _target_x: float = 320.0
var _warn_node: Node2D = null

var _sprite: Sprite2D
var _mark_sprite: Sprite2D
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
var _age: float = 0.0
const FRAMES_IDLE := [preload("res://assets/sprites/boss_abyss_idle_0.png"), preload("res://assets/sprites/boss_abyss_idle_1.png"), preload("res://assets/sprites/boss_abyss_idle_2.png"), preload("res://assets/sprites/boss_abyss_idle_3.png"), preload("res://assets/sprites/boss_abyss_idle_4.png"), preload("res://assets/sprites/boss_abyss_idle_5.png")]
const FRAMES_ATK := [preload("res://assets/sprites/boss_abyss_atk_0.png"), preload("res://assets/sprites/boss_abyss_atk_1.png"), preload("res://assets/sprites/boss_abyss_atk_2.png"), preload("res://assets/sprites/boss_abyss_atk_3.png"), preload("res://assets/sprites/boss_abyss_atk_4.png"), preload("res://assets/sprites/boss_abyss_atk_5.png")]

const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const MARK_TEX := preload("res://assets/sprites/soul_mark.png")
const BLOOD_ORB_SCRIPT := preload("res://scripts/blood_orb.gd")
const GROUND_WAVE_SCRIPT := preload("res://scripts/ground_wave.gd")

func _get_narrative() -> Dictionary:
	return ChapterData.BOSS_NARRATIVE["abyss_lord"]

var _player_ref: Node2D = null

func _exit_tree() -> void:
	_clear_warn()

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	add_to_group("damageable")
	collision_layer = 4
	collision_mask = 0

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(32, 46)
	col.shape = shape
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = FRAMES_IDLE[0]
	_sprite.scale = Vector2(1.22, 1.22)
	_sprite.z_index = 11
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH_SHADER
	_set_shader_cached("outline_width", 1.0)
	_set_shader_cached("outline_color", Color(0.45, 0.90, 1.0, 0.78))
	_sprite.material = _flash_mat
	add_child(_sprite)

	_mark_sprite = Sprite2D.new()
	_mark_sprite.texture = MARK_TEX
	_mark_sprite.position = Vector2(0, -48)
	_mark_sprite.scale = Vector2(1.6, 1.6)
	_mark_sprite.visible = false
	_mark_sprite.z_index = 22
	add_child(_mark_sprite)

	_emit_hp()

func can_execute() -> bool:
	return (not _is_dead) and (_stagger_timer > 0.0 or float(hp) / float(max_hp) <= 0.14)

func take_damage(amount: int, knockback: Vector2, is_crit: bool = false, bypass_phase_cap: bool = false) -> void:
	if _is_dead:
		return
	if soul_marked:
		amount = int(round(float(amount) * 1.20))
	if not bypass_phase_cap:
		amount = mini(amount, maxi(1, int(round(float(max_hp) * 0.22))))
	hp = maxi(0, hp - amount)
	if not phase2 and not bypass_phase_cap and hp <= int(float(max_hp) * 0.55):
		hp = maxi(1, int(float(max_hp) * 0.55))
	elif not phase2 and bypass_phase_cap:
		hp = maxi(1, hp)
	var entering_phase2 := (hp > 0 and not phase2 and float(hp) / float(max_hp) <= 0.55)
	if not bypass_phase_cap and hp > 0 and not entering_phase2:
		take_posture_damage(float(amount) * 0.28)
	CombatJuice.register_hit()
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_damage_number(global_position, amount, is_crit, effects)
		CombatJuice.spawn_hit_sparks(global_position, knockback.normalized(), Color(0.45, 0.92, 1.0), 10, effects)
	_flash(Color.WHITE)

	var narr := _get_narrative()
	if entering_phase2:
		phase2 = true
		_clear_warn()
		if _stagger_timer <= 0.0:
			_state = State.IDLE
			_state_timer = 0.95
			velocity.x = 0.0
		CombatJuice.duck_bgm(0.42)
		CombatJuice.trigger_screen_impact(0.011, 0.45, 0.32)
		CombatJuice.shake(8.5, Vector2.UP)
		CombatJuice.play_sfx("boss_roar", 0.02, -1.0, true, -1.0, true)
		if is_instance_valid(effects):
			CombatJuice.spawn_ring_wave(global_position, 14.0, 160.0, Color(1.0, 0.32, 0.52, 0.98), 0.40, effects, 5.0, 1.0)
			CombatJuice.trigger_shockwave(global_position, 0.042, 0.40)
		CombatEventBus.boss_phase2_entered.emit(str(narr["title"]), str(narr["phase2"]), Color(0.42, 0.96, 0.82))
		var ef_a2 := get_tree().get_first_node_in_group("effects_layer")
		if is_instance_valid(ef_a2):
			CombatJuice.spawn_ring_wave(global_position, 16.0, 175.0, Color(0.36, 0.92, 0.86, 0.92), 0.38, ef_a2, 4.6, 1.0)
		if is_instance_valid(_flash_mat):
			_set_shader_cached("outline_color", Color(1.0, 0.30, 0.48, 0.92))

	_emit_hp()
	if hp <= 0:
		_die(effects)

func execute_kill(effects: Node) -> void:
	if _is_dead:
		return
	if _stagger_timer > 0.0 and float(hp) > float(max_hp) * 0.14:
		_stagger_timer = 0.0
		posture = max_posture
		_state = State.IDLE
		_state_timer = 0.45
		var p_node := get_tree().get_first_node_in_group("player")
		var pct := CombatEventBus.get_boss_phase_execute_pct(0.15, p_node)
		var phase_dmg := int(round(float(max_hp) * pct))
		if is_instance_valid(_flash_mat):
			_set_shader_cached("outline_width", 1.2 if phase2 else 1.0)
			_set_shader_cached("outline_color", Color(1.0, 0.30, 0.48, 0.92) if phase2 else Color(0.45, 0.90, 1.0, 0.78))
		CombatJuice.unlock_achievement("posture_king")
		CombatJuice.spawn_callout(global_position + Vector2(0, -34), "破韧吞噬 -%d!" % phase_dmg, Color(1.0, 0.84, 0.24), effects)
		CombatJuice.spawn_callout(global_position + Vector2(0, -52), str(_get_narrative()["devour"]), Color(0.65, 0.92, 1.0), effects)
		take_damage(phase_dmg, Vector2.ZERO, true, true)
		return
	_execute_lethal_kill(effects)

func _execute_lethal_kill(effects: Node) -> void:
	if _is_dead:
		return
	hp = 0
	_emit_hp()
	_die(effects)

func _die(effects: Node) -> void:
	if _is_dead:
		return
	_is_dead = true
	remove_from_group("enemies")
	remove_from_group("damageable")
	_clear_warn()
	for haz in get_tree().get_nodes_in_group("boss_hazards"):
		if is_instance_valid(haz):
			haz.queue_free()
	for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()
	CombatJuice.register_kill()
	CombatJuice.bonus_souls += 35
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(global_position, 12.0, 180.0, Color(1.0, 0.84, 0.32, 0.98), 0.48, effects, 5.5, 1.0)
		CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, Color(0.45, 0.94, 1.0), 36, effects)
		CombatJuice.spawn_callout(global_position + Vector2(0, -28), str(_get_narrative()["death"]), Color(1.0, 0.86, 0.34), effects)
	CombatJuice.play_sfx("victory_fanfare", 0.02, -1.0)
	boss_defeated.emit()
	var _eff := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(_eff) and is_instance_valid(_sprite):
		CombatJuice.spawn_dissolve_corpse(_sprite, _eff, Color(0.45, 0.92, 1.0, 1.0))
	queue_free()

func _emit_hp() -> void:
	var narr := _get_narrative()
	var title := str(narr["title_p2"] if phase2 else narr["title"])
	boss_hp_changed.emit(hp, max_hp, phase2, title)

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

func _clear_warn() -> void:
	if is_instance_valid(_warn_node):
		_warn_node.queue_free()
		_warn_node = null
	if is_instance_valid(_flash_mat):
		_set_shader_cached("telegraph_amount", 0.0)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	if _mark_timer > 0.0:
		_mark_timer -= delta
		if _mark_timer <= 0.0:
			soul_marked = false
	if _stagger_timer > 0.0:
		_stagger_timer -= delta
		velocity = Vector2.ZERO
		global_position.y = move_toward(global_position.y, 292.0, 280.0 * delta)
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = true
		if _stagger_timer <= 0.0:
			posture = max_posture
			_state = State.IDLE
			_state_timer = 0.45
			if is_instance_valid(_flash_mat):
				_set_shader_cached("outline_width", 1.2 if phase2 else 1.0)
				_set_shader_cached("outline_color", Color(1.0, 0.30, 0.48, 0.92) if phase2 else Color(0.45, 0.90, 1.0, 0.78))
			if is_instance_valid(_mark_sprite):
				_mark_sprite.visible = can_execute()
		return
	_age += delta
	var exec_now := can_execute()
	_mark_sprite.visible = exec_now
	if exec_now:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.018)
		_set_shader_cached("outline_color", Color(1.0, 0.22 + 0.35 * pulse, 0.32, 0.98))

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if not is_instance_valid(player):
		return

	facing = 1 if player.global_position.x >= global_position.x else -1
	_sprite.flip_h = facing < 0
	if _state == State.IDLE:
		_sprite.texture = FRAMES_IDLE[int(_age * 8.5) % FRAMES_IDLE.size()]
	else:
		_sprite.texture = FRAMES_ATK[int(_age * 11.0) % FRAMES_ATK.size()]

	var max_x := CombatJuice.arena_right_x - 110.0

	match _state:
		State.IDLE:
			_state_timer -= delta
			var hover_y := 168.0 + sin(_age * 3.2) * 14.0
			var desired_x := clampf(player.global_position.x - float(facing) * 140.0, 110.0, max_x)
			global_position.x = move_toward(global_position.x, desired_x, (130.0 if phase2 else 95.0) * delta)
			global_position.y = move_toward(global_position.y, hover_y, 120.0 * delta)
			if _state_timer <= 0.0:
				_choose_next_move(player)

		State.SHATTER_WINDUP:
			_state_timer -= delta
			global_position.x = move_toward(global_position.x, _target_x, 420.0 * delta)
			global_position.y = move_toward(global_position.y, 108.0, 320.0 * delta)
			if _state_timer <= 0.0:
				_clear_warn()
				_state = State.SHATTER_SLAM
				CombatJuice.play_sfx("slash_heavy", 0.06, -2.0)

		State.SHATTER_SLAM:
			global_position.y += 740.0 * delta
			if global_position.y >= 292.0:
				global_position.y = 292.0
				_on_shatter_impact(player)
				_state = State.IDLE
				_state_timer = 1.05 if phase2 else 1.45

		State.BLINK_WINDUP:
			_state_timer -= delta
			if is_instance_valid(_flash_mat):
				_set_shader_cached("telegraph_amount", 0.45 + 0.35 * absf(sin(Time.get_ticks_msec() * 0.025)))
			if _state_timer <= 0.0:
				_clear_warn()
				if is_instance_valid(_flash_mat):
					_set_shader_cached("telegraph_amount", 0.0)
				_perform_cross_slash(player)
				_state = State.BLINK_STRIKE
				_state_timer = 0.18

		State.BLINK_STRIKE:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.IDLE
				_state_timer = 0.85 if phase2 else 1.20

		State.ORB_CAST:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_fire_void_orb_spread(player)
				_state = State.IDLE
				_state_timer = 0.80 if phase2 else 1.10

		State.PILLAR_CAST:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.IDLE
				_state_timer = 0.65

func _try_hijack_player_echo(player: Node2D) -> void:
	if not phase2:
		return
	var echoes := get_tree().get_nodes_in_group("shadow_echoes")
	if echoes.is_empty():
		return
	var target_e: Node2D = null
	for e in echoes:
		if is_instance_valid(e) and bool(e.get("_armed")) and not e.has_meta("hijack_pending"):
			target_e = e as Node2D
			break
	if not is_instance_valid(target_e):
		return
	target_e.set_meta("hijack_pending", true)
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_callout(target_e.global_position + Vector2(0, -26), "残像将被劫持!", Color(1.0, 0.34, 0.46), effects)
		CombatJuice.spawn_ring_wave(target_e.global_position, 6.0, 48.0, Color(1.0, 0.24, 0.42, 0.95), 0.45, effects, 3.0, 1.0)
	var tw := create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(func():
		if _is_dead or is_staggered() or not is_instance_valid(target_e) or target_e.is_queued_for_deletion() or not is_instance_valid(player):
			return
		var epos := target_e.global_position
		target_e.remove_from_group("shadow_echoes")
		target_e.queue_free()
		if not is_inside_tree():
			return
		var eff := get_tree().get_first_node_in_group("effects_layer")
		if is_instance_valid(eff):
			CombatJuice.spawn_callout(epos + Vector2(0, -24), "残像劫持! 劈碎反击!", Color(1.0, 0.26, 0.42), eff)
			CombatJuice.spawn_ring_wave(epos, 8.0, 64.0, Color(1.0, 0.22, 0.42, 0.95), 0.28, eff, 3.8, 1.0)
		var orb := Node2D.new()
		orb.set_script(BLOOD_ORB_SCRIPT)
		orb.global_position = epos
		orb.set("velocity", (player.global_position - epos).normalized() * 230.0)
		orb.set("damage", 24)
		orb.add_to_group("hijacked_echo_proj")
		var host: Node = eff if is_instance_valid(eff) else get_tree().current_scene
		if is_instance_valid(host):
			host.add_child(orb)
	)

func _choose_next_move(player: Node2D) -> void:
	_try_hijack_player_echo(player)
	# Pick non-repeating Boss pattern (3 moves in P1, 4 moves in P2)
	var pool: Array[int] = [0, 1, 3]
	if phase2:
		pool.append(2)
	pool.erase(_last_move)
	var choice: int = pool[randi() % pool.size()]
	_last_move = choice
	var effects := get_tree().get_first_node_in_group("effects_layer")
	var arena_w := CombatJuice.arena_right_x

	if choice == 0:
		# Move 1: Void Platform Shatter Slam! Targets nearest intact platform (or player X)
		_target_plat = null
		_target_x = clampf(player.global_position.x, 120.0, arena_w - 120.0)
		var best_d := 9999.0
		for plat in get_tree().get_nodes_in_group("boss_platforms"):
			if is_instance_valid(plat) and plat.has_method("is_intact") and plat.is_intact():
				var d := absf((plat as Node2D).global_position.x - player.global_position.x)
				if d < best_d:
					best_d = d
					_target_plat = plat
					_target_x = (plat as Node2D).global_position.x
		_state = State.SHATTER_WINDUP
		_state_timer = 0.56 if phase2 else 0.70
		_clear_warn()
		if is_instance_valid(effects):
			_warn_node = Node2D.new()
			_warn_node.position = Vector2(_target_x, 0.0)
			var beam := ColorRect.new()
			beam.position = Vector2(-28.0, 40.0)
			beam.size = Vector2(56.0, 288.0)
			beam.color = Color(1.0, 0.25, 0.42, 0.30)
			beam.material = CombatJuice.get_additive_material()
			_warn_node.add_child(beam)
			effects.add_child(_warn_node)
			CombatJuice.spawn_callout(global_position, "虚空碎台斩!", Color(1.0, 0.42, 0.52), effects)
		_flash(Color(1.0, 0.32, 0.48))

	elif choice == 1:
		# Move 2: Void Blink + Cross Slash + Parryable Void Orbs
		var old_pos := global_position
		var side := -1.0 if player.global_position.x > arena_w * 0.5 else 1.0
		global_position = Vector2(clampf(player.global_position.x + side * 86.0, 68.0, arena_w - 68.0), clampf(player.global_position.y - 10.0, 120.0, 285.0))
		facing = -1 if player.global_position.x < global_position.x else 1
		if is_instance_valid(_sprite):
			_sprite.flip_h = facing < 0
		if is_instance_valid(effects):
			CombatJuice.spawn_blink_line(old_pos, global_position, Color(0.45, 0.92, 1.0, 0.90), 6.0, 0.25, effects)
			CombatJuice.spawn_callout(global_position, "虚空十字刃!", Color(0.48, 0.94, 1.0), effects)
		_flash(Color(0.48, 0.94, 1.0))
		_clear_warn()
		if is_instance_valid(effects):
			var w_root := Node2D.new()
			var c_pos := global_position + Vector2(facing * 34.0, 0.0)
			for ang_i in range(2):
				var ln := Line2D.new()
				var ang := 0.45 if ang_i == 0 else -0.45
				var dv := Vector2(cos(ang), sin(ang)) * 65.0
				ln.points = PackedVector2Array([c_pos - dv, c_pos + dv])
				ln.width = 2.4
				ln.default_color = Color(0.45, 0.94, 1.0, 0.55) if ang_i == 0 else Color(1.0, 0.34, 0.68, 0.55)
				ln.material = CombatJuice.get_additive_material()
				w_root.add_child(ln)
			effects.add_child(w_root)
			_warn_node = w_root
		_state = State.BLINK_WINDUP
		_state_timer = 0.38 if phase2 else 0.48

	elif choice == 3:
		# Move 3 (P1 & P2): 3 Deflectable Void Orbs
		_state = State.ORB_CAST
		_state_timer = 0.38 if phase2 else 0.46
		_flash(Color(0.62, 0.46, 1.0))
		if is_instance_valid(effects):
			CombatJuice.spawn_callout(global_position, "虚空魔弹!", Color(0.66, 0.54, 1.0), effects)

	else:
		# Move 4 (Phase 2): Triple Judgement Void Pillars
		_state = State.PILLAR_CAST
		_state_timer = 1.05
		_flash(Color(1.0, 0.84, 0.28))
		if is_instance_valid(effects):
			CombatJuice.spawn_callout(global_position, "终焉审判落雷!", Color(1.0, 0.82, 0.28), effects)
			var spacing := minf(125.0, maxf(64.0, (arena_w - 120.0) * 0.5))
			var cx := clampf(player.global_position.x, 60.0 + spacing, arena_w - 60.0 - spacing)
			var xs := [cx - spacing, cx, cx + spacing]
			for x_val in xs:
				_spawn_judgement_pillar(float(x_val), effects)

func _fire_void_orb_spread(player: Node2D) -> void:
	var ef_a := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(ef_a):
		CombatJuice.spawn_ring_wave(global_position, 8.0, 68.0, Color(0.32, 0.92, 0.78, 0.85), 0.24, ef_a, 2.8, 1.0)
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if not is_instance_valid(effects):
		effects = get_parent()
	CombatJuice.play_sfx("skill_wave", 0.12, -3.5)
	var base_dir := (player.global_position - global_position).normalized()
	for ang in [-0.26, 0.0, 0.26]:
		var orb := Node2D.new()
		orb.set_script(BLOOD_ORB_SCRIPT)
		orb.global_position = global_position + Vector2(float(facing) * 16.0, -4.0)
		orb.set("velocity", base_dir.rotated(ang) * (205.0 if phase2 else 175.0))
		orb.set("damage", 16)
		effects.add_child(orb)

func _on_shatter_impact(player: Node2D) -> void:
	var effects := get_tree().get_first_node_in_group("effects_layer")
	var floor_pos := Vector2(global_position.x, 326.0)
	CombatJuice.shake(8.0, Vector2.DOWN)
	CombatJuice.play_sfx("execute_boom", 0.08, -1.5)
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(floor_pos, 12.0, 120.0, Color(1.0, 0.30, 0.48, 0.96), 0.32, effects, 4.8, 0.32)
		CombatJuice.spawn_ground_pillar(floor_pos, 96.0, 42.0, Color(1.0, 0.28, 0.45, 0.92), 0.34, effects)
		CombatJuice.spawn_flash_light(floor_pos + Vector2(0, -18), Color(1.0, 0.32, 0.48), 2.5, 2.5, 0.34, effects)
		CombatJuice.spawn_hit_sparks(floor_pos, Vector2.UP, Color(1.0, 0.55, 0.35), 26, effects)
		# Twin ground shockwaves
		for dir in [-1, 1]:
			var gw := Node2D.new()
			gw.set_script(GROUND_WAVE_SCRIPT)
			gw.global_position = Vector2(global_position.x + float(dir) * 20.0, 314.0)
			gw.set("direction", dir)
			gw.set("speed", 240.0 if phase2 else 195.0)
			effects.add_child(gw)

	# Actually shatter the targeted platform for 6.0 seconds!
	if is_instance_valid(_target_plat) and _target_plat.has_method("force_shatter"):
		_target_plat.force_shatter(6.0)
		if is_instance_valid(effects):
			CombatJuice.spawn_callout((_target_plat as Node2D).global_position, "平台碎裂!", Color(1.0, 0.72, 0.28), effects)

	if player.global_position.distance_to(global_position) <= 68.0:
		var push_x := 1.0 if player.global_position.x >= global_position.x else -1.0
		player.take_damage(22, Vector2(push_x * 230.0, -150.0))

func _perform_cross_slash(player: Node2D) -> void:
	var effects := get_tree().get_first_node_in_group("effects_layer")
	CombatJuice.play_sfx("slash_heavy", 0.10, -2.0)
	CombatJuice.shake(5.0, Vector2(facing, 0))
	if is_instance_valid(effects):
		CombatJuice.spawn_slash_beam(global_position + Vector2(float(facing) * 34.0, 0.0), 0.45, 130.0, 20.0, Color(0.45, 0.92, 1.0, 0.96), 0.22, effects)
		CombatJuice.spawn_slash_beam(global_position + Vector2(float(facing) * 34.0, 0.0), -0.45, 130.0, 20.0, Color(1.0, 0.32, 0.50, 0.96), 0.22, effects)
		# Fire 2 parryable Void Orbs so player can parry for bonus Soul Flame & counter-waves!
		for ang in [-0.18, 0.18]:
			var orb := Node2D.new()
			orb.set_script(BLOOD_ORB_SCRIPT)
			orb.global_position = global_position + Vector2(float(facing) * 18.0, -4.0)
			var dir := (player.global_position - orb.global_position).normalized().rotated(ang)
			orb.set("velocity", dir * (205.0 if phase2 else 175.0))
			orb.set("damage", 16)
			effects.add_child(orb)

	if player.global_position.distance_to(global_position + Vector2(float(facing) * 28.0, 0.0)) <= 66.0:
		player.take_damage(18, Vector2(float(facing) * 210.0, -110.0))

func _spawn_judgement_pillar(x_pos: float, effects: Node) -> void:
	var holder := Node2D.new()
	holder.add_to_group("enemy_projectiles")
	holder.add_to_group("boss_hazards")
	holder.position = Vector2(x_pos, 0.0)
	holder.z_index = 18
	var warn := ColorRect.new()
	warn.position = Vector2(-22.0, 20.0)
	warn.size = Vector2(44.0, 308.0)
	warn.color = Color(1.0, 0.84, 0.28, 0.28)
	warn.material = CombatJuice.get_additive_material()
	holder.add_child(warn)
	effects.add_child(holder)

	var tw := holder.create_tween()
	tw.tween_property(warn, "color:a", 0.65, 0.72)
	tw.tween_callback(func():
		if not is_instance_valid(holder) or not holder.is_inside_tree():
			return
		warn.color = Color(0.45, 0.94, 1.0, 0.95)
		if is_instance_valid(effects):
			CombatJuice.spawn_ground_pillar(Vector2(x_pos, 326.0), 260.0, 46.0, Color(0.48, 0.92, 1.0, 0.92), 0.32, effects)
		CombatJuice.shake(5.5, Vector2.DOWN)
		CombatJuice.play_sfx("skill_wave", 0.12, -3.0)
		var p := holder.get_tree().get_first_node_in_group("player") as CharacterBody2D
		if is_instance_valid(p) and absf(p.global_position.x - x_pos) <= 30.0:
			p.take_damage(20, Vector2(0.0, -150.0))
	)
	tw.tween_property(warn, "modulate:a", 0.0, 0.26)
	tw.tween_callback(holder.queue_free)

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
		velocity = Vector2.ZERO
		_clear_warn()
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = true
		if is_instance_valid(_flash_mat):
			_set_shader_cached("outline_width", 2.0)
			_set_shader_cached("outline_color", Color(1.0, 0.86, 0.24, 1.0))
		var effects := get_tree().get_first_node_in_group("effects_layer")
		if not is_instance_valid(effects):
			effects = get_parent()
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
	return (not _is_dead) and (_state == State.SHATTER_WINDUP or _state == State.SHATTER_SLAM or _state == State.BLINK_WINDUP or _state == State.BLINK_STRIKE)

func break_guard_on_clash() -> void:
	if _is_dead or not is_melee_clashable():
		return
	_clear_warn()
	_state = State.IDLE
	_state_timer = 0.65
	if phase2:
		CombatJuice.unlock_achievement("phase2_breaker")
		take_posture_damage(18.0)
		var p2_ef := get_tree().get_first_node_in_group("effects_layer")
		if is_instance_valid(p2_ef):
			CombatJuice.spawn_ring_wave(global_position, 10.0, 96.0, Color(1.0, 0.84, 0.30, 0.96), 0.28, p2_ef, 4.4, 1.0)
			CombatJuice.spawn_callout(global_position + Vector2(-42.0, -44.0), "★ 二阶破招 · 魂韧溃散!", Color(1.0, 0.90, 0.36), p2_ef)
	_flash(Color(1.0, 0.92, 0.36))
	take_posture_damage(30.0)
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_callout(global_position + Vector2(0, -34), "拼刀破招!", Color(1.0, 0.92, 0.36), effects)
