extends CharacterBody2D

# Secret Act 4 True-Ending Boss: 镜渊双生 · 暗影自我 (Mirror Self)
signal boss_hp_changed(hp: int, max_hp: int, phase2: bool, boss_title: String)
signal boss_defeated

var max_hp: int = 4200
var hp: int = 4200
var phase2: bool = false
var _phase3_triggered: bool = false
var facing: int = -1
var soul_marked: bool = false
var _is_dead: bool = false
var max_posture: float = 280.0
var posture: float = 280.0
var _stagger_timer: float = 0.0
var _mark_timer: float = 0.0

enum State { IDLE, DASH_WINDUP, DASH_STRIKE, WAVE_WINDUP, WAVE_CAST, SWITCH_BLITZ_WINDUP, SWITCH_BLITZ, SWITCH_BLITZ_GAP, SHADOW_SLAM_JUMP, SHADOW_SLAM_FALL, PACT_WINDUP, PACT_SURGE }
var _state: State = State.IDLE
var _state_timer: float = 0.9
var _hit_done: bool = false
var _slam_target_x: float = 320.0
var _blitz_hits_left: int = 0
var _pact_cd: float = 5.5
var _last_attack: String = ""
var _anim_clock: float = 0.0
const FRAMES_RUN := [preload("res://assets/sprites/player_run_0.png"), preload("res://assets/sprites/player_run_1.png"), preload("res://assets/sprites/player_run_2.png"), preload("res://assets/sprites/player_run_3.png"), preload("res://assets/sprites/player_run_4.png"), preload("res://assets/sprites/player_run_5.png"), preload("res://assets/sprites/player_run_6.png"), preload("res://assets/sprites/player_run_7.png")]
const FRAMES_ATK := [preload("res://assets/sprites/player_atk2_0.png"), preload("res://assets/sprites/player_atk2_1.png"), preload("res://assets/sprites/player_atk2_2.png"), preload("res://assets/sprites/player_atk2_3.png")]
const FRAMES_DASH := [preload("res://assets/sprites/player_dash_0.png"), preload("res://assets/sprites/player_dash_1.png")]

const TEX_IDLE := preload("res://assets/sprites/player_idle.png")
const TEX_ATK := preload("res://assets/sprites/player_atk3.png")
const TEX_DASH := preload("res://assets/sprites/player_dash.png")
const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const SOUL_MARK_TEX := preload("res://assets/sprites/soul_mark.png")
const BLOOD_ORB_SCRIPT := preload("res://scripts/blood_orb.gd")
const SOUL_ORB_SCRIPT := preload("res://scripts/soul_orb.gd")
const GROUND_WAVE_SCRIPT := preload("res://scripts/ground_wave.gd")

var _sprite: Sprite2D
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
var _mark_sprite: Sprite2D
var _mirror_weapon_spirit: Sprite2D = null
var _reflected_weapon_id: String = "greatsword"
var _mirror_archetype: String = "heavy"

func _sync_player_mirror_build(is_initial: bool = true) -> void:
	var p := get_tree().get_first_node_in_group("player")
	if not is_instance_valid(p):
		return
	var w_name := "暗影之刃"
	var cw = p.get("current_weapon")
	if cw is Dictionary:
		w_name = String(cw.get("name", "暗影之刃"))
		_reflected_weapon_id = String(cw.get("id", "greatsword"))
	if _reflected_weapon_id in ["dual_blades", "kusarigama", "shadow_lance"]:
		_mirror_archetype = "swift"
	elif _reflected_weapon_id in ["reaper_scythe", "gunblade"]:
		_mirror_archetype = "reaper"
	else:
		_mirror_archetype = "heavy"
	var sp_path := "res://assets/sprites/weapon_spirit_%s.png" % _reflected_weapon_id
	if ResourceLoader.exists(sp_path):
		if not is_instance_valid(_mirror_weapon_spirit):
			_mirror_weapon_spirit = Sprite2D.new()
			_mirror_weapon_spirit.z_index = -1
			_mirror_weapon_spirit.scale = Vector2(0.95, 0.95)
			add_child(_mirror_weapon_spirit)
		_mirror_weapon_spirit.texture = load(sp_path)
		_mirror_weapon_spirit.modulate = Color(1.0, 0.28, 0.56, 0.88)
	var arch_label := "重刃震波" if _mirror_archetype == "heavy" else ("迅影残像" if _mirror_archetype == "swift" else "镰枪双弹")
	var ef := get_tree().get_first_node_in_group("effects_layer")
	if is_initial:
		var boon_cnt := 0
		var b_arr = p.get("boons")
		if b_arr is Dictionary or b_arr is Array:
			boon_cnt = b_arr.size()
		var pawn_m := float(p.get("pawn_indep_mult")) if p.get("pawn_indep_mult") != null else 1.0
		if pawn_m > 1.05:
			max_posture = max_posture * minf(1.25, pawn_m)
			posture = max_posture
		if is_instance_valid(ef):
			CombatJuice.spawn_callout(global_position + Vector2(-84, -52), "镜渊映照：【%s · %s】与 %d 项魂印！" % [w_name, arch_label, boon_cnt], Color(0.45, 0.96, 1.0), ef)
	elif is_instance_valid(ef):
		CombatJuice.spawn_callout(global_position + Vector2(-64, -46), "镜渊变阵：【%s · %s】" % [w_name, arch_label], Color(0.45, 0.96, 1.0), ef)

func _on_weapon_switched(_p: Node, _w_id: String) -> void:
	if _is_dead:
		return
	_sync_player_mirror_build(false)

func _get_narrative() -> Dictionary:
	return ChapterData.BOSS_NARRATIVE["mirror_self"]

var _player_ref: Node2D = null

func _exit_tree() -> void:
	if CombatEventBus.weapon_switched.is_connected(_on_weapon_switched):
		CombatEventBus.weapon_switched.disconnect(_on_weapon_switched)

func _ready() -> void:
	add_to_group("damageable")
	add_to_group("enemies")
	add_to_group("bosses")
	hp = max_hp

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 34)
	col.shape = shape
	add_child(col)
	collision_layer = 4
	collision_mask = 1

	if not CombatEventBus.weapon_switched.is_connected(_on_weapon_switched):
		CombatEventBus.weapon_switched.connect(_on_weapon_switched)
	call_deferred("_sync_player_mirror_build", true)
	_sprite = Sprite2D.new()
	_sprite.texture = TEX_IDLE
	_sprite.offset = Vector2(0, -6)
	_sprite.scale = Vector2(1.15, 1.15)
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH_SHADER
	_flash_mat.set_shader_parameter("skin_enabled", 1.0)
	_flash_mat.set_shader_parameter("skin_primary", Color(0.24, 0.08, 0.28))
	_flash_mat.set_shader_parameter("skin_accent", Color(1.0, 0.20, 0.42))
	_set_shader_cached("outline_width", 1.5)
	_set_shader_cached("outline_color", Color(1.0, 0.24, 0.48, 0.95))
	_sprite.material = _flash_mat
	add_child(_sprite)

	_mark_sprite = Sprite2D.new()
	_mark_sprite.texture = SOUL_MARK_TEX
	_mark_sprite.position = Vector2(0, -34)
	_mark_sprite.scale = Vector2(1.4, 1.4)
	_mark_sprite.visible = false
	_mark_sprite.z_index = 35
	add_child(_mark_sprite)

	boss_hp_changed.emit(hp, max_hp, phase2, str(_get_narrative()["title"]))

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
	take_posture_damage(20.0)

func can_execute() -> bool:
	return (not _is_dead) and (_stagger_timer > 0.0 or float(hp) <= float(max_hp) * 0.14)

func take_posture_damage(amount: float) -> void:
	if _is_dead or hp <= 0 or _stagger_timer > 0.0:
		return
	posture = maxf(0.0, posture - amount)
	if posture <= 0.0:
		_stagger_timer = 3.2
		_state = State.IDLE
		_state_timer = 0.45
		velocity.x = 0.0
		if not is_on_floor():
			velocity.y = maxf(velocity.y, 0.0)
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = true
		if is_instance_valid(_flash_mat):
			_set_shader_cached("outline_width", 2.0)
			_set_shader_cached("outline_color", Color(1.0, 0.88, 0.26, 1.0))
		var effects := get_tree().get_first_node_in_group("effects_layer")
		if is_instance_valid(effects):
			CombatJuice.spawn_callout(global_position + Vector2(0, -28), "镜像破韧! 可处决!", Color(1.0, 0.88, 0.26), effects)
			CombatJuice.spawn_ring_wave(global_position, 10.0, 96.0, Color(1.0, 0.86, 0.28, 0.95), 0.30, effects, 4.5, 1.0)
		CombatJuice.hitstop(0.085, 0.03)
		CombatJuice.shake(7.2, Vector2.UP)
		CombatJuice.zoom_punch(0.08)
		CombatJuice.trigger_shockwave(global_position, 0.036, 0.36)
		CombatJuice.trigger_impact_frame(0.060)
		CombatEventBus.boss_posture_broken.emit(self, global_position)
		CombatJuice.play_sfx("aegis_break", 0.06, -1.0)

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
	, 1.0, 0.0, 0.11)

func take_damage(amount: int, knockback: Vector2, is_crit: bool = false, bypass_phase_cap: bool = false) -> void:
	if _is_dead:
		return
	if soul_marked:
		amount = int(round(float(amount) * 1.20))
	if not bypass_phase_cap:
		amount = mini(amount, maxi(1, int(round(float(max_hp) * 0.22))))
	var was_phase2 := phase2
	hp = maxi(0, hp - amount)
	var p2_floor := maxi(1, int(float(max_hp) * 0.55))
	var p3_floor := maxi(1, int(float(max_hp) * 0.25))
	if not was_phase2:
		if not bypass_phase_cap and hp <= p2_floor:
			hp = p2_floor
		elif bypass_phase_cap:
			hp = maxi(p3_floor + 1, hp)
	elif not _phase3_triggered:
		if not bypass_phase_cap and hp <= p3_floor:
			hp = p3_floor
		elif bypass_phase_cap:
			hp = maxi(1, hp)
	var entering_phase2 := (not was_phase2 and hp > 0 and float(hp) <= float(max_hp) * 0.55)
	var entering_phase3 := (was_phase2 and not _phase3_triggered and hp > 0 and float(hp) / float(max_hp) <= 0.25)
	if not bypass_phase_cap and hp > 0 and not entering_phase2 and not entering_phase3:
		take_posture_damage(float(amount) * 0.26)
	CombatJuice.register_hit()
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_damage_number(global_position, amount, is_crit, effects)
		CombatJuice.spawn_hit_sparks(global_position, knockback.normalized(), Color(1.0, 0.32, 0.56), 10, effects)
	_flash(Color.WHITE)

	var narr := _get_narrative()
	if entering_phase2:
		phase2 = true
		_pact_cd = 8.5
		if _stagger_timer <= 0.0:
			_state = State.PACT_WINDUP
			_state_timer = 0.42
			velocity = Vector2.ZERO
		if is_instance_valid(_flash_mat):
			_flash_mat.set_shader_parameter("skin_primary", Color(0.36, 0.04, 0.14))
			_flash_mat.set_shader_parameter("skin_accent", Color(1.0, 0.35, 0.22))
			if _stagger_timer <= 0.0:
				_set_shader_cached("outline_color", Color(1.0, 0.26, 0.32, 0.98))
		CombatJuice.play_sfx("boss_roar", 0.04, 0.0, true, -1.0, true)
		CombatJuice.shake(8.0, Vector2.UP)
		CombatJuice.trigger_shockwave(global_position, 0.04, 0.40)
		CombatEventBus.boss_phase2_entered.emit(str(narr["title"]), str(narr["phase2"]), Color(1.0, 0.28, 0.56))
	elif entering_phase3:
		_phase3_triggered = true
		_pact_cd = 0.0
		CombatJuice.trigger_shockwave(global_position, 0.055, 0.48)
		CombatJuice.shake(8.5, Vector2.UP)
		CombatJuice.play_sfx("boss_roar", 0.04, -0.5)
		var p3_ef := get_tree().get_first_node_in_group("effects_layer")
		if is_instance_valid(p3_ef):
			CombatJuice.spawn_ring_wave(global_position, 14.0, 160.0, Color(0.45, 0.98, 1.0, 0.98), 0.38, p3_ef, 5.2, 1.0)
			CombatJuice.spawn_ring_wave(global_position, 10.0, 128.0, Color(1.0, 0.84, 0.30, 0.96), 0.32, p3_ef, 4.0, 1.0)
			CombatJuice.spawn_callout(global_position + Vector2(-48.0, -48.0), "★ 终焉镜界 · 万刃共鸣！", Color(0.48, 0.98, 1.0), p3_ef)
	boss_hp_changed.emit(hp, max_hp, phase2, str(narr["title_p2"] if phase2 else narr["title"]))
	if is_instance_valid(_mark_sprite):
		_mark_sprite.visible = can_execute()
	if hp <= 0:
		_die()

func execute_kill(effects: Node) -> void:
	if _is_dead:
		return
	if _stagger_timer > 0.0 and float(hp) > float(max_hp) * 0.14:
		_stagger_timer = 0.0
		max_posture = minf(max_posture * 1.15, max_posture + 45.0)
		posture = max_posture
		_state = State.IDLE
		_state_timer = 0.45
		if is_instance_valid(_flash_mat):
			_set_shader_cached("outline_width", 1.5)
			_set_shader_cached("outline_color", Color(1.0, 0.26, 0.32, 0.98) if phase2 else Color(1.0, 0.24, 0.48, 0.95))
		CombatJuice.unlock_achievement("posture_king")
		var p_node := get_tree().get_first_node_in_group("player")
		var pct := CombatEventBus.get_boss_phase_execute_pct(0.16, p_node)
		var phase_dmg := int(round(float(max_hp) * pct))
		CombatJuice.spawn_callout(global_position + Vector2(0, -34), "镜渊破韧吞噬 -%d!" % phase_dmg, Color(1.0, 0.84, 0.24), effects)
		CombatJuice.spawn_callout(global_position + Vector2(0, -52), str(_get_narrative()["devour"]), Color(1.0, 0.52, 0.68), effects)
		take_damage(phase_dmg, Vector2.ZERO, true, true)
		return
	hp = 0
	var narr_exec := _get_narrative()
	boss_hp_changed.emit(0, max_hp, phase2, str(narr_exec["title_p2"] if phase2 else narr_exec["title"]))
	if is_instance_valid(effects):
		CombatJuice.spawn_damage_number(global_position, 9999, true, effects)
	_die()

func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()
	remove_from_group("damageable")
	remove_from_group("enemies")
	CombatJuice.register_kill()
	var sc := get_tree().current_scene
	if not (is_instance_valid(sc) and bool(sc.get("_in_boss_rush"))):
		CombatJuice.unlock_achievement("mirror_slayer")
		if SettingsManager.heat_level > 0 or SettingsManager.challenge_trial != "standard":
			CombatJuice.unlock_achievement("shadow_finale")
	CombatJuice.hitstop(0.24, 0.02)
	CombatJuice.shake(9.5, Vector2.UP)
	CombatJuice.play_sfx("victory_fanfare", 0.0, -1.0)
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_dissolve_corpse(_sprite, effects, Color(1.0, 0.28, 0.56, 1.0), 0.55)
		CombatJuice.spawn_ring_wave(global_position, 14.0, 150.0, Color(1.0, 0.36, 0.58, 0.98), 0.42, effects, 5.5, 1.0)
		CombatJuice.spawn_callout(global_position + Vector2(0, -32), str(_get_narrative()["death"]), Color(1.0, 0.82, 0.90), effects)
	var orb_host: Node = effects if is_instance_valid(effects) else get_tree().current_scene
	for i in range(6):
		var orb := Node2D.new()
		orb.set_script(SOUL_ORB_SCRIPT)
		orb.global_position = global_position + Vector2(randf_range(-28, 28), randf_range(-20, 10))
		if is_instance_valid(orb_host):
			orb_host.add_child(orb)
	boss_defeated.emit()
	queue_free()

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	if not is_on_floor() and (_stagger_timer > 0.0 or (_state != State.SWITCH_BLITZ_WINDUP and _state != State.SWITCH_BLITZ and _state != State.SWITCH_BLITZ_GAP and _state != State.PACT_WINDUP)):
		velocity.y += 1050.0 * delta
	if _mark_timer > 0.0:
		_mark_timer -= delta
		if _mark_timer <= 0.0:
			soul_marked = false
	if _stagger_timer > 0.0:
		_stagger_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = true
		if _stagger_timer <= 0.0:
			posture = max_posture
			_state = State.IDLE
			_state_timer = 0.45
			if is_instance_valid(_flash_mat):
				_set_shader_cached("outline_width", 1.5)
				_set_shader_cached("outline_color", Color(1.0, 0.26, 0.32, 0.98) if phase2 else Color(1.0, 0.24, 0.48, 0.95))
			if is_instance_valid(_mark_sprite):
				_mark_sprite.visible = can_execute()
		move_and_slide()
		global_position.x = clampf(global_position.x, 34.0, CombatJuice.arena_right_x - 34.0)
		return

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if not is_instance_valid(player):
		move_and_slide()
		return

	_state_timer -= delta
	var dx := player.global_position.x - global_position.x
	facing = 1 if dx >= 0.0 else -1
	_sprite.flip_h = facing < 0

	if phase2:
		_pact_cd = maxf(0.0, _pact_cd - delta)
	var eff := get_tree().get_first_node_in_group("effects_layer")

	_anim_clock += delta
	if is_instance_valid(_mirror_weapon_spirit):
		_mirror_weapon_spirit.position = Vector2(-facing * 17.0, -24.0 + sin(_anim_clock * 4.5) * 2.8)
		_mirror_weapon_spirit.flip_h = (facing < 0)
	match _state:
		State.IDLE:
			_sprite.texture = FRAMES_RUN[int(_anim_clock * 12.0) % FRAMES_RUN.size()]
			var idle_spd := (140.0 if phase2 else 110.0) * (1.16 if _mirror_archetype == "swift" else 1.0)
			velocity.x = facing * idle_spd
			if _state_timer <= 0.0:
				_choose_next_attack(player, eff)
		State.DASH_WINDUP:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_state = State.DASH_STRIKE
				_state_timer = 0.42 if phase2 else 0.50
				_hit_done = false
				var dash_spd := (360.0 if phase2 else 300.0) * (1.18 if _mirror_archetype == "swift" else 1.0)
				velocity.x = facing * dash_spd
				_sprite.texture = TEX_DASH
				if is_instance_valid(eff):
					CombatJuice.spawn_afterimage(_sprite, eff, Color(1.0, 0.22, 0.46, 0.78))
		State.DASH_STRIKE:
			if _mirror_archetype == "swift" and int(_anim_clock * 20.0) % 3 == 0 and is_instance_valid(eff) and not SettingsManager.reduced_screen_fx:
				CombatJuice.spawn_afterimage(_sprite, eff, Color(0.45, 0.96, 1.0, 0.55))
			if not _hit_done and global_position.distance_to(player.global_position) <= 38.0:
				_hit_done = true
				_sprite.texture = TEX_ATK
				if player.has_method("take_damage"):
					player.take_damage(24 if phase2 else 18, Vector2(facing * 180.0, -90.0))
			if _state_timer <= 0.0:
				_state = State.IDLE
				_state_timer = 0.38 if _phase3_triggered else (0.50 if phase2 else 0.74)
		State.SWITCH_BLITZ_WINDUP:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_state = State.SWITCH_BLITZ
				_blitz_hits_left = (3 if _mirror_archetype == "swift" else 2) if phase2 else (2 if _mirror_archetype == "swift" else 1)
				_state_timer = 0.16
				_hit_done = false
		State.SWITCH_BLITZ:
			velocity.x = facing * 190.0
			_sprite.texture = FRAMES_ATK[int(_anim_clock * 18.0) % FRAMES_ATK.size()]
			if not _hit_done and global_position.distance_to(player.global_position) <= 52.0:
				_hit_done = true
				CombatJuice.play_sfx("slash_heavy", 0.10, -2.0)
				if is_instance_valid(eff):
					CombatJuice.spawn_slash_beam(global_position + Vector2(facing * 24.0, 0.0), randf_range(-0.5, 0.5), 76.0, 14.0, Color(0.45, 0.96, 1.0, 0.95), 0.16, eff)
				if player.has_method("take_damage"):
					player.take_damage(20 if phase2 else 16, Vector2(facing * 150.0, -75.0))
			if _state_timer <= 0.0:
				_blitz_hits_left -= 1
				if _blitz_hits_left > 0:
					_state = State.SWITCH_BLITZ_GAP
					_state_timer = 0.50
					velocity.x = 0.0
					_flash(Color(0.45, 0.96, 1.0))
				else:
					_state = State.IDLE
					_state_timer = 0.40 if _phase3_triggered else (0.52 if phase2 else 0.76)
		State.SWITCH_BLITZ_GAP:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_state = State.SWITCH_BLITZ
				_state_timer = 0.16
				_hit_done = false
				facing = 1 if player.global_position.x >= global_position.x else -1
				_sprite.flip_h = facing < 0
		State.SHADOW_SLAM_JUMP:
			if _state_timer <= 0.0 or velocity.y >= 0.0:
				_state = State.SHADOW_SLAM_FALL
				_state_timer = 1.1
				velocity = Vector2(0.0, 680.0)
				_sprite.texture = TEX_ATK
		State.SHADOW_SLAM_FALL:
			velocity.x = 0.0
			velocity.y = maxf(velocity.y, 680.0)
			if is_on_floor() and global_position.y < 296.0:
				global_position.y += 8.0
				velocity.y = 680.0
			elif (is_on_floor() and global_position.y >= 296.0) or global_position.y >= 304.0 or _state_timer <= 0.0:
				var floor_pos := Vector2(global_position.x, global_position.y + 18.0)
				CombatJuice.shake(6.8, Vector2.DOWN)
				CombatJuice.play_sfx("execute_boom", 0.10, -3.0)
				if is_instance_valid(eff):
					CombatJuice.spawn_ring_wave(floor_pos, 10.0, 96.0, Color(1.0, 0.42, 0.28, 0.95), 0.28, eff, 4.5, 0.30)
					CombatJuice.spawn_ground_pillar(floor_pos, 64.0, 24.0, Color(1.0, 0.36, 0.28, 0.92), 0.26, eff)
				var gw_parent: Node = eff if is_instance_valid(eff) else get_parent()
				if _mirror_archetype == "heavy" and is_instance_valid(gw_parent):
					for gw_dir in [-1, 1]:
						var gw := Node2D.new()
						gw.set_script(GROUND_WAVE_SCRIPT)
						gw.global_position = floor_pos + Vector2(float(gw_dir) * 18.0, 0.0)
						gw.set("direction", gw_dir)
						gw.set("speed", 210.0 if phase2 else 175.0)
						gw.set("damage", 16 if phase2 else 12)
						gw_parent.add_child(gw)
				if global_position.distance_to(player.global_position) <= 84.0 and player.has_method("take_damage"):
					var p_dir := 1.0 if player.global_position.x >= global_position.x else -1.0
					player.take_damage(26 if phase2 else 20, Vector2(p_dir * 200.0, -135.0))
				_state = State.IDLE
				_state_timer = 0.44 if _phase3_triggered else (0.56 if phase2 else 0.80)
		State.PACT_WINDUP:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_state = State.PACT_SURGE
				_state_timer = 0.42
				CombatJuice.play_sfx("blood_pact", 0.06, -1.5)
				if is_instance_valid(eff):
					CombatJuice.spawn_callout(global_position + Vector2(0, -30), "镜像血契 · 猩红爆发!", Color(1.0, 0.28, 0.52), eff)
					CombatJuice.spawn_ring_wave(global_position, 10.0, 110.0, Color(1.0, 0.24, 0.46, 0.95), 0.32, eff, 4.0, 1.0)
				_fire_pact_ring()
		State.PACT_SURGE:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_state = State.IDLE
				_state_timer = 0.42
		State.WAVE_WINDUP:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_state = State.WAVE_CAST
				_state_timer = 0.34
				_sprite.texture = TEX_ATK
				_fire_mirror_waves(player)
				var orb_parent: Node = eff if is_instance_valid(eff) else get_parent()
				if _mirror_archetype == "reaper" and is_instance_valid(orb_parent):
					var reaper_angles := [-0.22, 0.22] if phase2 else [0.18 * float(facing)]
					for r_ang in reaper_angles:
						var orb := Node2D.new()
						orb.set_script(BLOOD_ORB_SCRIPT)
						orb.global_position = global_position + Vector2(facing * 16.0, -14.0)
						var raw_d := player.global_position - orb.global_position
						var base_dir := raw_d.normalized() if raw_d.length_squared() >= 1.0 else Vector2(float(facing), 0.0)
						var dir_v := base_dir.rotated(r_ang)
						orb.set("velocity", dir_v * (215.0 if phase2 else 190.0))
						orb.set("damage", 14 if phase2 else 12)
						orb_parent.add_child(orb)
		State.WAVE_CAST:
			if _state_timer <= 0.0:
				_state = State.IDLE
				_state_timer = 0.42 if _phase3_triggered else (0.55 if phase2 else 0.80)

	move_and_slide()
	global_position.x = clampf(global_position.x, 34.0, CombatJuice.arena_right_x - 34.0)

func _choose_next_attack(player: Node2D, eff: Node) -> void:
	if phase2 and _pact_cd <= 0.0:
		_pact_cd = 5.5 if _phase3_triggered else 8.5
		_last_attack = "pact"
		_state = State.PACT_WINDUP
		_state_timer = 0.42
		velocity.x = 0.0
		_flash(Color(1.0, 0.25, 0.45))
		if is_instance_valid(eff):
			CombatJuice.spawn_ring_wave(global_position, 64.0, 12.0, Color(1.0, 0.26, 0.48, 0.88), 0.40, eff, 3.0, 1.0)
		return

	var options: Array[String] = ["dash", "blitz", "slam", "wave"]
	if options.size() > 1 and options.has(_last_attack):
		options.erase(_last_attack)
	var picked: String = options[randi() % options.size()]
	_last_attack = picked

	match picked:
		"dash":
			_state = State.DASH_WINDUP
			_state_timer = (0.22 if _mirror_archetype == "swift" else 0.26) if phase2 else (0.26 if _mirror_archetype == "swift" else 0.32)
			velocity.x = 0.0
			_flash(Color(1.0, 0.88, 0.28))
			if is_instance_valid(eff):
				CombatJuice.spawn_blink_line(global_position, global_position + Vector2(facing * 150.0, 0.0), Color(1.0, 0.84, 0.28, 0.72), 3.0, 0.24, eff)
		"blitz":
			_state = State.SWITCH_BLITZ_WINDUP
			_state_timer = 0.24 if phase2 else 0.30
			velocity = Vector2.ZERO
			var old_pos := global_position
			var behind_x := clampf(player.global_position.x - facing * 42.0, 38.0, CombatJuice.arena_right_x - 38.0)
			global_position = Vector2(behind_x, clampf(player.global_position.y, 120.0, 290.0))
			facing = 1 if player.global_position.x >= global_position.x else -1
			_sprite.flip_h = facing < 0
			_flash(Color(0.45, 0.96, 1.0))
			CombatJuice.play_sfx("dash", 0.08, -2.0)
			if is_instance_valid(eff):
				CombatJuice.spawn_afterimage(_sprite, eff, Color(0.45, 0.92, 1.0, 0.8))
				CombatJuice.spawn_blink_line(old_pos, global_position, Color(0.45, 0.92, 1.0, 0.9), 5.0, 0.22, eff)
				CombatJuice.spawn_callout(global_position + Vector2(0, -28), "镜像瞬步 · 切刀连斩!", Color(0.45, 0.96, 1.0), eff)
		"slam":
			_state = State.SHADOW_SLAM_JUMP
			_state_timer = 0.36
			_slam_target_x = clampf(player.global_position.x, 48.0, CombatJuice.arena_right_x - 48.0)
			velocity = Vector2((_slam_target_x - global_position.x) * 2.4, -440.0)
			CombatJuice.play_sfx("jump", 0.08, -2.0)
			if is_instance_valid(eff):
				CombatJuice.spawn_ring_wave(Vector2(_slam_target_x, 324.0), 8.0, 74.0, Color(1.0, 0.34, 0.42, 0.88), 0.40, eff, 3.0, 0.30)
				CombatJuice.spawn_callout(global_position + Vector2(0, -26), "镜像登龙下砸!", Color(1.0, 0.62, 0.26), eff)
		"wave":
			_state = State.WAVE_WINDUP
			_state_timer = 0.32
			velocity.x = 0.0
			_flash(Color(1.0, 0.34, 0.56))
			if is_instance_valid(eff):
				CombatJuice.spawn_ring_wave(global_position, 44.0, 10.0, Color(1.0, 0.32, 0.56, 0.85), 0.30, eff, 2.8, 1.0)

func _fire_mirror_waves(player: Node2D) -> void:
	var count := 3 if phase2 else 2
	var base_dir := (player.global_position - global_position).normalized()
	for i in range(count):
		var angle_off := (float(i) - float(count - 1) * 0.5) * 0.22
		var orb := Node2D.new()
		orb.set_script(BLOOD_ORB_SCRIPT)
		orb.global_position = global_position + Vector2(facing * 16.0, -4.0)
		var spd := 245.0 if phase2 else 205.0
		orb.set("velocity", base_dir.rotated(angle_off) * spd)
		orb.set("damage", 22 if phase2 else 18)
		orb.add_to_group("hijacked_echo_proj")
		var w_host: Node = get_tree().get_first_node_in_group("effects_layer")
		if not is_instance_valid(w_host):
			w_host = get_tree().current_scene
		if is_instance_valid(w_host):
			w_host.add_child(orb)
	CombatJuice.play_sfx("skill_wave", 0.08, -2.0)

func _fire_pact_ring() -> void:
	var ef_m := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(ef_m):
		CombatJuice.spawn_ring_wave(global_position, 10.0, 125.0, Color(0.74, 0.94, 1.0, 0.92), 0.28, ef_m, 3.6, 1.0)
		CombatJuice.spawn_hit_sparks(global_position, Vector2(0, -1), Color(1.0, 0.86, 0.36), 12, ef_m)
	var count := 6
	for i in range(count):
		var ang := TAU * float(i) / float(count)
		var orb := Node2D.new()
		orb.set_script(BLOOD_ORB_SCRIPT)
		orb.global_position = global_position + Vector2(cos(ang), sin(ang)) * 18.0
		orb.set("velocity", Vector2(cos(ang), sin(ang)) * 185.0)
		orb.set("damage", 18)
		orb.add_to_group("hijacked_echo_proj")
		var p_host: Node = get_tree().get_first_node_in_group("effects_layer")
		if not is_instance_valid(p_host):
			p_host = get_tree().current_scene
		if is_instance_valid(p_host):
			p_host.add_child(orb)

func is_melee_clashable() -> bool:
	return (not _is_dead) and (_state == State.DASH_WINDUP or _state == State.DASH_STRIKE or _state == State.SWITCH_BLITZ_WINDUP or _state == State.SWITCH_BLITZ)

func break_guard_on_clash() -> void:
	if _is_dead or not is_melee_clashable():
		return
	_state = State.IDLE
	_state_timer = 0.58
	if phase2:
		CombatJuice.unlock_achievement("phase2_breaker")
		take_posture_damage(18.0)
		var p2_ef := get_tree().get_first_node_in_group("effects_layer")
		if is_instance_valid(p2_ef):
			CombatJuice.spawn_ring_wave(global_position, 10.0, 96.0, Color(1.0, 0.84, 0.30, 0.96), 0.28, p2_ef, 4.4, 1.0)
			CombatJuice.spawn_callout(global_position + Vector2(-42.0, -44.0), "★ 二阶破招 · 魂韧溃散!", Color(1.0, 0.90, 0.36), p2_ef)
	velocity.x = -float(facing) * 120.0
	_flash(Color(1.0, 0.92, 0.36))
	take_posture_damage(30.0)
	var eff := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(eff):
		CombatJuice.spawn_callout(global_position + Vector2(0, -34), "镜像拼刀破招!", Color(1.0, 0.92, 0.36), eff)
