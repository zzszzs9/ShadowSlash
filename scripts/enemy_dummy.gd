extends Node2D

const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const BONE_ARROW_SCRIPT := preload("res://scripts/bone_arrow.gd")

var _wobble_angle: float = 0.0
var _wobble_vel: float = 0.0
var _flash_mat: ShaderMaterial
var _flash_tween: Tween = null
@onready var sprite: Sprite2D = $Sprite2D

# Training Ground Live Combat Telemetry (3s rolling DPS, Peak Hit, Total, Switch & Clash counts)
var _hit_log: Array[Dictionary] = []
var _total_dmg: int = 0
var _peak_hit: int = 0
var _switch_count: int = 0
var _clash_count: int = 0
var _idle_reset_timer: float = 0.0
var _telemetry_bg: ColorRect = null
var _telemetry_lbl: Label = null

# Room 0 3-Step Live Onboarding State
var _tut_step: int = 0 # 0=3 hits, 1=parry/dodge slow-mo arrow, 2=switch/skill, 3=done
var _tut_hits: int = 0
var _tut_arrow_cd: float = 0.0
var _tut_completed: bool = false

func _ready() -> void:
	add_to_group("damageable")
	add_to_group("training_dummy")
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH_SHADER
	sprite.material = _flash_mat
	_build_telemetry_panel()
	if not CombatEventBus.weapon_switched.is_connected(_on_weapon_switched):
		CombatEventBus.weapon_switched.connect(_on_weapon_switched)
	if not CombatEventBus.melee_clashed.is_connected(_on_melee_clashed):
		CombatEventBus.melee_clashed.connect(_on_melee_clashed)
	_refresh_tutorial_text()

func _exit_tree() -> void:
	if CombatEventBus.weapon_switched.is_connected(_on_weapon_switched):
		CombatEventBus.weapon_switched.disconnect(_on_weapon_switched)
	if CombatEventBus.melee_clashed.is_connected(_on_melee_clashed):
		CombatEventBus.melee_clashed.disconnect(_on_melee_clashed)

func reset_onboarding() -> void:
	if _tut_completed:
		return
	_tut_step = 0
	_tut_hits = 0
	_tut_arrow_cd = 0.0
	_refresh_tutorial_text()

func _refresh_tutorial_text() -> void:
	if not is_instance_valid(_telemetry_lbl) or _tut_completed:
		return
	match _tut_step:
		0:
			_telemetry_lbl.text = "【试炼 1/3】斩击活木桩 (%d/3)\n感受顿帧与魂焰充能" % _tut_hits
			_telemetry_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
		1:
			_telemetry_lbl.text = "【试炼 2/3】弹反[J]或闪避[Shift]\n木桩即将射出慢动作教学光矢！"
			_telemetry_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
		2:
			_telemetry_lbl.text = "【试炼 3/3】按[Q]切刀或[L]战技\n完成引导领取 +15 灵魂！"
			_telemetry_lbl.add_theme_color_override("font_color", Color(0.95, 0.56, 1.0))

func notify_tutorial_arrow_cleared(method_name: String) -> void:
	if _tut_completed or _tut_step != 1:
		return
	_tut_step = 2
	_tut_arrow_cd = 0.0
	CombatJuice.play_sfx("boon_chime", 0.05, -4.0)
	var ef := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(ef):
		CombatJuice.spawn_callout(global_position + Vector2(-36, -34), "✦ %s成功！(2/3)" % method_name, Color(0.45, 0.98, 0.82), ef)
	_refresh_tutorial_text()

func _complete_onboarding() -> void:
	if _tut_completed:
		return
	_tut_completed = true
	_tut_step = 3
	CombatJuice.bonus_souls += 15
	CombatJuice.play_sfx("boon_chime", 0.08, -2.0)
	var ef := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(ef):
		CombatJuice.spawn_callout(global_position + Vector2(-58, -42), "✦ 活木桩试炼通关！+15 额外灵魂", Color(1.0, 0.88, 0.36), ef)
	if is_instance_valid(_telemetry_lbl):
		_telemetry_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.72))
		_telemetry_lbl.text = "木桩测试: 挥刀测DPS\n[Q]切刀变招 · [O]血契测试"

func _fire_tutorial_arrow() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not is_instance_valid(player):
		return
	var ef := get_tree().get_first_node_in_group("effects_layer")
	var host := ef if is_instance_valid(ef) else get_parent()
	if not is_instance_valid(host):
		return
	var arrow := Node2D.new()
	arrow.set_script(BONE_ARROW_SCRIPT)
	arrow.global_position = global_position + Vector2(-14 if player.global_position.x < global_position.x else 14, -10)
	var dir := (player.global_position + Vector2(0, -10) - arrow.global_position).normalized()
	if dir.length() < 0.01:
		dir = Vector2.LEFT
	arrow.set("velocity", dir * 185.0)
	arrow.set("damage", 0)
	arrow.set("is_tutorial_arrow", true)
	host.add_child(arrow)
	CombatJuice.play_sfx("bow_shoot", 0.05, -3.0)

func _build_telemetry_panel() -> void:
	_telemetry_bg = ColorRect.new()
	_telemetry_bg.position = Vector2(-94, -70)
	_telemetry_bg.size = Vector2(188, 42)
	_telemetry_bg.color = Color(0.05, 0.04, 0.09, 0.86)
	_telemetry_bg.z_index = 28
	add_child(_telemetry_bg)

	_telemetry_lbl = Label.new()
	_telemetry_lbl.position = Vector2(-90, -67)
	_telemetry_lbl.size = Vector2(180, 38)
	_telemetry_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_telemetry_lbl.add_theme_font_size_override("font_size", 10)
	_telemetry_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.72))
	_telemetry_lbl.text = "木桩测试: 挥刀测DPS\n[Q]切刀变招 · [O]血契测试"
	_telemetry_lbl.z_index = 29
	add_child(_telemetry_lbl)

func _on_weapon_switched(_p: Node, _w_id: String) -> void:
	if not visible:
		return
	if not _tut_completed and _tut_step == 2:
		_complete_onboarding()
		return
	if _total_dmg > 0:
		_switch_count += 1
		_idle_reset_timer = 4.5

func _on_melee_clashed(_p: Node, _target: Node, _pos: Vector2) -> void:
	if visible:
		_clash_count += 1
		_idle_reset_timer = 4.5

func _process(delta: float) -> void:
	# Spring wobble physics when slashed
	var spring := -_wobble_angle * 180.0
	_wobble_vel += spring * delta
	_wobble_vel *= pow(0.06, delta)
	_wobble_angle += _wobble_vel * delta
	sprite.rotation = _wobble_angle

	if not visible:
		return

	if not _tut_completed and _tut_step == 1:
		_tut_arrow_cd -= delta
		if _tut_arrow_cd <= 0.0:
			_tut_arrow_cd = 2.8
			_fire_tutorial_arrow()
		return

	if not _tut_completed:
		if _tut_step == 2 and (Input.is_action_just_pressed("skill_1") or Input.is_action_just_pressed("skill_2")):
			_complete_onboarding()
		return

	var now := Time.get_ticks_msec() * 0.001
	while _hit_log.size() > 0 and now - float(_hit_log[0]["t"]) > 3.0:
		_hit_log.pop_front()

	if _idle_reset_timer > 0.0:
		_idle_reset_timer -= delta
		var window_dmg := 0
		for entry in _hit_log:
			window_dmg += int(entry["d"])
		var dps := int(round(float(window_dmg) / 3.0))
		if is_instance_valid(_telemetry_lbl):
			_telemetry_lbl.text = "DPS:%d | 最高:%d | 累计:%d\n切刀:%d | 拼刀:%d" % [dps, _peak_hit, _total_dmg, _switch_count, _clash_count]
		if _idle_reset_timer <= 0.0:
			_hit_log.clear()
			_total_dmg = 0
			_peak_hit = 0
			_switch_count = 0
			_clash_count = 0
			if is_instance_valid(_telemetry_lbl):
				_telemetry_lbl.text = "木桩测试: 挥刀测DPS\n[Q]切刀变招 · [O]血契测试"

func take_damage(amount: int, knockback: Vector2, is_crit: bool = false) -> void:
	CombatJuice.register_hit()
	_hit_log.append({"t": Time.get_ticks_msec() * 0.001, "d": amount})
	_total_dmg += amount
	_peak_hit = maxi(_peak_hit, amount)
	_idle_reset_timer = 4.5
	_wobble_vel += signf(knockback.x) * (14.0 if is_crit else 8.5)
	_flash_mat.set_shader_parameter("flash_amount", 1.0)
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	_flash_tween = create_tween()
	var tw := _flash_tween
	tw.tween_method(func(v: float): _flash_mat.set_shader_parameter("flash_amount", v), 1.0, 0.0, 0.11)

	var effects := get_tree().get_first_node_in_group("effects_layer")
	var target_parent := effects if is_instance_valid(effects) else get_parent()
	CombatJuice.spawn_damage_number(global_position, amount, is_crit, target_parent)
	CombatJuice.spawn_hit_sparks(
		global_position + Vector2(0, -4),
		knockback,
		Color(1.0, 0.85, 0.35) if is_crit else Color(0.95, 0.92, 0.8),
		12 if is_crit else 7,
		target_parent
	)

	if not _tut_completed and _tut_step == 0:
		_tut_hits += 1
		if _tut_hits >= 3:
			_tut_step = 1
			_tut_arrow_cd = 0.65
			CombatJuice.play_sfx("boon_chime", 0.04, -5.0)
			if is_instance_valid(target_parent):
				CombatJuice.spawn_callout(global_position + Vector2(-46, -34), "✦ 连击完成！准备迎接慢动作光矢！", Color(0.45, 0.96, 1.0), target_parent)
		_refresh_tutorial_text()
