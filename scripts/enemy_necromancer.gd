extends CharacterBody2D

signal boss_hp_changed(hp: int, max_hp: int, phase2: bool, boss_title: String)
signal boss_defeated

@export var max_hp: int = 2100
var hp: int = 2100
var facing: int = -1
var phase2: bool = false
var soul_marked: bool = false
var _is_dead: bool = false
var max_posture: float = 190.0
var posture: float = 190.0
var _stagger_timer: float = 0.0
var _mark_timer: float = 0.0

enum State { HOVER, TELEPORT, CAST_WINDUP, CAST_RECOVER }
var _state: State = State.HOVER
var _state_timer: float = 0.85
var _pending_spell: String = ""
var _last_action: String = ""
var _anchor_idx: int = 1

const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const SOUL_MARK_TEX := preload("res://assets/sprites/soul_mark.png")
const BLOOD_ORB_SCRIPT := preload("res://scripts/blood_orb.gd")
const SKY_SWORD_SCRIPT := preload("res://scripts/sky_sword.gd")
const WRAITH_SCRIPT := preload("res://scripts/enemy_wraith.gd")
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
var _base_scale: Vector2 = Vector2(1.18, 1.18)
var _anim_clock: float = 0.0
const FRAMES_IDLE := [preload("res://assets/sprites/boss_necro_idle_0.png"), preload("res://assets/sprites/boss_necro_idle_1.png"), preload("res://assets/sprites/boss_necro_idle_2.png"), preload("res://assets/sprites/boss_necro_idle_3.png"), preload("res://assets/sprites/boss_necro_idle_4.png"), preload("res://assets/sprites/boss_necro_idle_5.png")]
const FRAMES_CAST := [preload("res://assets/sprites/boss_necro_cast_0.png"), preload("res://assets/sprites/boss_necro_cast_1.png"), preload("res://assets/sprites/boss_necro_cast_2.png")]
var _mark_sprite: Sprite2D

# Indices 3, 4 are low melee-reachable anchors; 0, 1, 2 are elevated anchors
const ANCHORS := [
	Vector2(140, 180),
	Vector2(500, 180),
	Vector2(320, 138),
	Vector2(470, 268),
	Vector2(170, 268)
]

func _get_narrative() -> Dictionary:
	return ChapterData.BOSS_NARRATIVE["necromancer"]

var _player_ref: Node2D = null

func _ready() -> void:
	add_to_group("damageable")
	add_to_group("enemies")
	add_to_group("bosses")
	hp = max_hp

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(26, 42)
	col.shape = shape
	add_child(col)
	collision_layer = 4
	collision_mask = 0 # Floating Necromancer!

	_sprite = Sprite2D.new()
	_sprite.texture = FRAMES_IDLE[0]
	_sprite.scale = _base_scale
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH_SHADER
	_sprite.material = _flash_mat
	add_child(_sprite)

	_mark_sprite = Sprite2D.new()
	_mark_sprite.texture = SOUL_MARK_TEX
	_mark_sprite.position = Vector2(0, -42)
	_mark_sprite.scale = Vector2(1.6, 1.6)
	_mark_sprite.visible = false
	_mark_sprite.z_index = 35
	add_child(_mark_sprite)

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
		velocity = Vector2.ZERO
		global_position.y = move_toward(global_position.y, 286.0, 260.0 * delta)
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = true
		if _stagger_timer <= 0.0:
			posture = max_posture
			_state = State.HOVER
			_state_timer = 0.45
			_pending_spell = ""
			if is_instance_valid(_flash_mat):
				_set_shader_cached("telegraph_amount", 0.0)
				_set_shader_cached("outline_width", 1.2 if phase2 else 0.0)
				_set_shader_cached("outline_color", Color(1.0, 0.28, 0.36, 0.9))
			if is_instance_valid(_mark_sprite):
				_mark_sprite.visible = can_execute()
		return
	_anim_clock += delta
	if is_instance_valid(_sprite):
		_sprite.scale = _sprite.scale.lerp(_base_scale, min(1.0, delta * 16.0))
		if _state == State.CAST_WINDUP:
			_sprite.texture = FRAMES_CAST[int(_anim_clock * 9.0) % FRAMES_CAST.size()]
		else:
			_sprite.texture = FRAMES_IDLE[int(_anim_clock * 8.0) % FRAMES_IDLE.size()]
	if is_instance_valid(_mark_sprite):
		_mark_sprite.visible = can_execute()
		if _mark_sprite.visible:
			_mark_sprite.position.y = -42.0 + sin(Time.get_ticks_msec() * 0.012) * 3.0

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if not is_instance_valid(player):
		return

	facing = 1 if player.global_position.x >= global_position.x else -1
	_sprite.flip_h = facing > 0
	_state_timer -= delta

	match _state:
		State.HOVER:
			velocity = Vector2(0, sin(Time.get_ticks_msec() * 0.005) * 22.0)
			if _state_timer <= 0.0:
				_choose_next_action(player)

		State.CAST_WINDUP:
			velocity = velocity.lerp(Vector2.ZERO, 10.0 * delta)
			var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.04) * 0.10
			_sprite.scale = _base_scale * pulse
			if _state_timer <= 0.0:
				if is_instance_valid(_flash_mat):
					_set_shader_cached("telegraph_amount", 0.0)
				_execute_pending_spell(player)
				_state = State.CAST_RECOVER
				_state_timer = 0.42 if phase2 else 0.56

		State.CAST_RECOVER, State.TELEPORT:
			velocity = velocity.lerp(Vector2.ZERO, 8.0 * delta)
			if _state_timer <= 0.0:
				_state = State.HOVER
				_state_timer = 0.35 if phase2 else 0.55

	move_and_slide()
	global_position.x = clampf(global_position.x, 40.0, CombatJuice.arena_right_x - 40.0)
	global_position.y = clampf(global_position.y, 70.0, 300.0)

func _choose_next_action(player: Node2D) -> void:
	var dist := global_position.distance_to(player.global_position)
	# Close-range disengage: if player hugs Boss on low anchor, strongly favor teleporting away
	if dist < 85.0 and _last_action != "teleport" and randf() < 0.72:
		_do_teleport()
		return

	var options: Array[String] = ["teleport", "fan", "pillars"]
	if get_tree().get_nodes_in_group("enemies").size() < 3:
		options.append("summon")
	if phase2:
		options.append("combo_fan_pillars")
	if options.size() > 1 and options.has(_last_action):
		options.erase(_last_action)

	var picked: String = options[randi() % options.size()]
	_last_action = picked

	if picked == "teleport":
		_do_teleport()
	else:
		_pending_spell = picked
		_state = State.CAST_WINDUP
		_state_timer = 0.32 if phase2 else 0.42
		var tele_col := Color(1.0, 0.22, 0.42)
		if picked == "pillars":
			tele_col = Color(1.0, 0.90, 0.38)
		elif picked == "summon":
			tele_col = Color(0.72, 0.28, 1.0)
		if is_instance_valid(_flash_mat):
			_set_shader_cached("telegraph_color", tele_col)
			_set_shader_cached("telegraph_amount", 0.52)
		_flash_boss(tele_col, 0.85, _state_timer)
		CombatJuice.play_sfx("bow_shoot", 0.15, -6.0)

func _do_teleport() -> void:
	_last_action = "teleport"
	_state = State.TELEPORT
	_state_timer = 0.32
	CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, Color(0.85, 0.2, 0.5), 16, _get_effects_layer())
	# Exclude current anchor; bias >= 50% toward low melee-reachable anchors (indices 3 & 4)
	var candidates: Array[int] = []
	if randf() < 0.55:
		for idx in [3, 4]:
			if idx != _anchor_idx:
				candidates.append(idx)
	if candidates.is_empty():
		for idx in range(ANCHORS.size()):
			if idx != _anchor_idx:
				candidates.append(idx)
	_anchor_idx = candidates[randi() % candidates.size()]
	global_position = ANCHORS[_anchor_idx]
	CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, Color(1.0, 0.35, 0.55), 16, _get_effects_layer())
	CombatJuice.play_sfx("dash", 0.12, -3.0)

func _execute_pending_spell(player: Node2D) -> void:
	match _pending_spell:
		"fan":
			_fire_orb_fan(player)
		"pillars":
			_cast_sky_pillars(player)
		"combo_fan_pillars":
			_fire_orb_fan(player)
			_cast_sky_pillars(player)
		"summon":
			if get_tree().get_nodes_in_group("enemies").size() < 3:
				var w := CharacterBody2D.new()
				w.set_script(WRAITH_SCRIPT)
				var max_x := CombatJuice.arena_right_x - 48.0
				w.position = Vector2(clampf(global_position.x + facing * 36.0, 48.0, max_x), clampf(global_position.y + 12.0, 100.0, 290.0))
				get_parent().add_child(w)
				var scale_hp := SettingsManager.get_heat_hp_mult() * (1.0 + float(maxi(0, CombatJuice.endless_loop - 1)) * 0.35)
				if scale_hp > 6.0:
					scale_hp = minf(9.5, 6.0 + (scale_hp - 6.0) * 0.40)
				if scale_hp > 1.001 and w.get("max_hp") != null:
					var nm := int(round(float(w.get("max_hp")) * scale_hp))
					w.set("max_hp", nm)
					w.set("hp", nm)
				if CombatJuice.has_endless_affix("affix_blood_frenzy") and w.get("speed_mult") != null:
					w.set("speed_mult", float(w.get("speed_mult")) * 1.12)
				if CombatJuice.pawn_time_active and w.get("speed_mult") != null:
					w.set("speed_mult", float(w.get("speed_mult")) * 1.18)
				CombatJuice.play_sfx("boss_roar", 0.14, -4.0)

func _fire_orb_fan(player: Node2D) -> void:
	var ef_n := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(ef_n):
		CombatJuice.spawn_hit_sparks(global_position + Vector2(0, -14), Vector2(0, -1), Color(0.76, 0.94, 1.0), 8, ef_n)
	var effects := _get_effects_layer()
	var base_dir := (player.global_position - global_position).normalized()
	var angles := [-0.36, -0.18, 0.0, 0.18, 0.36] if phase2 else [-0.25, 0.0, 0.25]
	CombatJuice.play_sfx("skill_wave", 0.15, -4.0)
	for a in angles:
		var orb := Node2D.new()
		orb.set_script(BLOOD_ORB_SCRIPT)
		orb.global_position = global_position
		orb.set("velocity", base_dir.rotated(a) * (205.0 if phase2 else 175.0))
		effects.add_child(orb)

func _cast_sky_pillars(player: Node2D) -> void:
	var effects := _get_effects_layer()
	CombatJuice.play_sfx("boss_roar", 0.08, -4.0)
	var px: float = player.global_position.x
	var offsets := [-110.0, -55.0, 0.0, 55.0, 110.0] if phase2 else [-75.0, 0.0, 75.0]
	var max_x := CombatJuice.arena_right_x - 36.0
	for off in offsets:
		var sw := Node2D.new()
		sw.set_script(SKY_SWORD_SCRIPT)
		sw.set("target_x", clampf(px + off, 36.0, max_x))
		sw.set("floor_y", 312.0)
		effects.add_child(sw)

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
	if entering_phase2:
		phase2 = true
		_pending_spell = ""
		if is_instance_valid(_flash_mat):
			_set_shader_cached("telegraph_amount", 0.0)
			if _stagger_timer <= 0.0:
				_set_shader_cached("outline_width", 1.2)
				_set_shader_cached("outline_color", Color(1.0, 0.28, 0.36, 0.9))
		CombatJuice.play_sfx("boss_roar", 0.03, -1.0, true, -1.0, true)
		CombatJuice.shake(7.5, Vector2.UP)
		CombatJuice.trigger_shockwave(global_position, 0.038, 0.36)
		CombatEventBus.boss_phase2_entered.emit(str(narr["title"]), str(narr["phase2"]), Color(1.0, 0.32, 0.42))
		var ef_n2 := get_tree().get_first_node_in_group("effects_layer")
		if is_instance_valid(ef_n2):
			CombatJuice.spawn_ring_wave(global_position, 12.0, 138.0, Color(0.62, 0.94, 1.0, 0.90), 0.32, ef_n2, 4.0, 1.0)
		if _stagger_timer <= 0.0:
			_state = State.HOVER
			_state_timer = 0.95
			velocity.x = 0.0
			var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
			if is_instance_valid(player) and global_position.distance_to(player.global_position) <= 130.0:
				var push_dir := 1.0 if player.global_position.x >= global_position.x else -1.0
				player.velocity = Vector2(push_dir * 260.0, -140.0)

	var title := str(narr["title_p2"] if phase2 else narr["title"])
	boss_hp_changed.emit(maxi(0, hp), max_hp, phase2, title)

	_sprite.scale = Vector2(_base_scale.x * 0.74, _base_scale.y * 1.26)
	_flash_boss(Color.WHITE, 1.0, 0.11)

	var effects := _get_effects_layer()
	CombatJuice.spawn_damage_number(global_position, amount, is_crit, effects)
	CombatJuice.spawn_hit_sparks(global_position, knockback, Color(1.0, 0.25, 0.48), 12, effects)

	if hp <= 0:
		_die(effects, false)

func execute_kill(effects_parent: Node) -> void:
	if _is_dead:
		return
	if _stagger_timer > 0.0 and float(hp) > float(max_hp) * 0.15:
		_stagger_timer = 0.0
		posture = max_posture
		_state = State.HOVER
		_state_timer = 0.45
		_pending_spell = ""
		var p_node := get_tree().get_first_node_in_group("player")
		var pct := CombatEventBus.get_boss_phase_execute_pct(0.18, p_node)
		var phase_dmg := int(round(float(max_hp) * pct))
		if is_instance_valid(_flash_mat):
			_set_shader_cached("outline_width", 1.2 if phase2 else 0.0)
		if is_instance_valid(_mark_sprite):
			_mark_sprite.visible = can_execute()
		CombatJuice.unlock_achievement("posture_king")
		CombatJuice.spawn_callout(global_position + Vector2(0, -34), "破韧吞噬 -%d!" % phase_dmg, Color(1.0, 0.84, 0.24), effects_parent)
		CombatJuice.spawn_callout(global_position + Vector2(0, -52), str(_get_narrative()["devour"]), Color(1.0, 0.62, 0.74), effects_parent)
		take_damage(phase_dmg, Vector2.ZERO, true, true)
		return
	_execute_lethal_kill(effects_parent)

func _execute_lethal_kill(effects_parent: Node) -> void:
	if _is_dead:
		return
	hp = 0
	boss_hp_changed.emit(0, max_hp, phase2, str(_get_narrative()["title_p2" if phase2 else "title"]))
	CombatJuice.spawn_damage_number(global_position, 9999, true, effects_parent)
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
	CombatJuice.hitstop(0.24 if executed else 0.15, 0.02)
	CombatJuice.shake(9.5, Vector2.UP)
	CombatJuice.play_sfx("victory_fanfare", 0.0, -1.0)
	CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, Color(1.0, 0.82, 0.25), 42, effects_parent)
	CombatJuice.spawn_callout(global_position + Vector2(0, -32), str(_get_narrative()["death"]), Color(1.0, 0.64, 0.76), effects_parent)
	for i in range(8):
		var orb := Node2D.new()
		orb.set_script(SOUL_ORB_SCRIPT)
		orb.global_position = global_position + Vector2(randf_range(-18, 18), -12)
		effects_parent.add_child(orb)
	boss_defeated.emit()
	var _eff := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(_eff) and is_instance_valid(_sprite):
		CombatJuice.spawn_dissolve_corpse(_sprite, _eff, Color(0.95, 0.22, 0.48, 1.0))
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
		_state = State.HOVER
		_state_timer = 0.45
		velocity = Vector2.ZERO
		_pending_spell = ""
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
	return (not _is_dead) and (_state == State.CAST_WINDUP)

func break_guard_on_clash() -> void:
	if _is_dead or not is_melee_clashable():
		return
	_pending_spell = ""
	_state = State.CAST_RECOVER
	_state_timer = 0.55
	if phase2:
		CombatJuice.unlock_achievement("phase2_breaker")
		take_posture_damage(18.0)
		var p2_ef := _get_effects_layer()
		if is_instance_valid(p2_ef):
			CombatJuice.spawn_ring_wave(global_position, 10.0, 96.0, Color(1.0, 0.84, 0.30, 0.96), 0.28, p2_ef, 4.4, 1.0)
			CombatJuice.spawn_callout(global_position + Vector2(-42.0, -44.0), "★ 二阶破招 · 魂韧溃散!", Color(1.0, 0.90, 0.36), p2_ef)
	if is_instance_valid(_flash_mat):
		_set_shader_cached("telegraph_amount", 0.0)
	_flash_boss(Color(1.0, 0.92, 0.36), 1.0, 0.18)
	take_posture_damage(35.0)
	CombatJuice.spawn_callout(global_position + Vector2(0, -34), "断法破招!", Color(1.0, 0.92, 0.36), _get_effects_layer())
