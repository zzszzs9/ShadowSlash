class_name Player
extends CharacterBody2D

signal stats_updated(hp: int, rally_hp: int, max_hp: int, soul_flame: float, dash_cd: float, s1_cd: float, s2_cd: float, can_exec: bool, pact_cd: float, pact_active: float)
signal player_died
signal weapon_changed(w_name: String, w_color: Color)

enum ActionState { FREE, ATTACK, DASH, AIR_SLAM, SKILL2 }

@export var move_speed: float = 198.0
@export var ground_accel: float = 1850.0
@export var ground_friction: float = 1600.0
@export var attack_friction: float = 520.0
@export var air_accel: float = 1580.0
@export var air_friction: float = 980.0
@export var jump_velocity: float = -408.0
@export var double_jump_velocity: float = -368.0
@export var gravity_up: float = 880.0
@export var gravity_apex: float = 480.0
@export var gravity_down: float = 1520.0
@export var fast_fall_speed: float = 480.0

@export var coyote_time: float = 0.13
@export var jump_buffer_time: float = 0.14
@export var attack_buffer_time: float = 0.18
@export var dash_buffer_time: float = 0.12

@export var max_hp: int = 100
var hp: int = 100
var rally_hp: float = 0.0        # 暗红虚血上限 (hp + rally_hp <= max_hp)
var _rally_hold_timer: float = 0.0
var soul_flame: float = 0.0      # 0..100 魂焰连势
var _flame_decay_delay: float = 0.0
var facing: int = 1

# Mechanism-mutating Boons & stackable fallback upgrades
var boons: Dictionary = {}
var relics: Dictionary = {}
var _watch_crit_timer: float = 0.0
var _bell_shard_cd: float = 0.0
var fallback_stacks: Dictionary = {"vitality": 0, "haste": 0, "crit": 0}
var _undying_used: bool = false

# Explicit FSM state
var _state: ActionState = ActionState.FREE

# Timers & states
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _attack_buffer_timer: float = 0.0
var _dash_buffer_timer: float = 0.0
var _skill1_buffer_timer: float = 0.0
var _switch_buffer_timer: float = 0.0
var _lunge_hold_timer: float = 0.0
var _jumps_left: int = 2
var _air_hang_left: int = 2
var _swing_air_hang: bool = false
var _run_anim_timer: float = 0.0
var _invuln_timer: float = 0.0
var _dash_invuln_active: bool = false
var _poise_timer: float = 0.0
var _was_on_floor: bool = true
var _clash_chain_count: int = 0
var _clash_chain_timer: float = 0.0
var _mirror_instant_crit: bool = false
var _switch_chain_count: int = 0
var _switch_chain_timer: float = 0.0
var _dual_harmony_timer: float = 0.0
var forge_serrated_stacks: int = 0
var forge_prism_stacks: int = 0
var chalice_frenzy_timer: float = 0.0
var _chalice_cd: float = 0.0
var _aegis_forge_cd: float = 0.0
var _aegis_forged_this_room: int = 0
var _harmony_echo_cd: float = 0.0
var soul_aegis_charges: int = 0
var _last_fall_speed: float = 0.0
var _dust_timer: float = 0.0
var _windup_vis_timer: float = 0.0
var _skill2_vortex: Node2D = null
var _slam_lance: Polygon2D = null

# Dash (L / Shift)
var _dash_timer: float = 0.0
var _dash_cd: float = 0.0
var _dash_hit_ids: Dictionary = {}
const DASH_DURATION := 0.18
const DASH_SPEED := 395.0
const DASH_COOLDOWN := 0.45
var _afterimage_timer: float = 0.0

# Air Slam (S+J)
var _air_slam_cd: float = 0.0
const AIR_SLAM_COOLDOWN := 1.6

# Melee Combo (J)
var _attack_timer: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0

# Skills: U = 斩魂处决 / 裂空剑气, I = 暗影乱舞
var _skill1_cd: float = 0.0
var _skill2_cd: float = 0.0
const SKILL1_COOLDOWN := 1.2
const SKILL2_COOLDOWN := 4.2
var _skill2_active_timer: float = 0.0
var _skill2_tick_timer: float = 0.0

# Shadow Echo (幽影回响) & Blood Pact (血契抵押)
var _echo_cd: float = 0.0
var _switch_cd: float = 0.0
var _switch_strike_cd: float = 0.0
var _clash_lock_timers: Dictionary = {}
var pawn_dmg_bonus: float = 0.0
var pawn_indep_mult: float = 1.0
var pawn_crit_chance_bonus: float = 0.0
var pawn_crit_mult_bonus: float = 0.0
var _hit_cancel_window: float = 0.0
var _debt_blade_cd: float = 0.0
var _sky_refresh_cd: float = 0.0
var _portable_jar_cd: float = 0.0
var _inferno_zone_timer: float = 0.0
var _inferno_zone_pos: Vector2 = Vector2.ZERO
var _inferno_tick_timer: float = 0.0
var _pact_swap_extends: int = 0
var _debt_bonus_amount: float = 0.20
var _cached_exec_target: Node = null
var _blood_ribbon_pts: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _is_upward_slash: bool = false
var _stats_emit_timer: float = 0.0
var _last_emitted_hp: int = -1
var _last_emitted_rally: int = -1
var _last_emitted_exec: bool = false
var _pact_cd: float = 0.0
var _pact_active_timer: float = 0.0
var _pact_leverage: int = 0
var _pact_had_rally: bool = false
var _blood_debt: int = 0
var _debt_backfire_timer: float = 0.0
var _debt_bonus_timer: float = 0.0
var _devour_fury_timer: float = 0.0
var _obsidian_fang_timer: float = 0.0
var _duo_immortal_cd: float = 0.0
var _duo_immortal_buff_timer: float = 0.0
var _duo_overflow_cd: float = 0.0
var _metronome_cd: float = 0.0
var _metronome_timer: float = 0.0
var _metronome_charged: bool = false
var _kusari_lv4_timer: float = 0.0
var _taunt_clash_buff: bool = false
var _taunt_ticket_cd: float = 0.0
var _belfry_timer: float = 4.0
var _exec_domino_timer: float = 0.0
var _rally_recovered_cycle: float = 0.0
var _last_debt_nova_frame: int = -1
const PACT_COOLDOWN := 9.0
const PACT_DURATION := 5.5

var _tex: Dictionary = {}
var _anim_frames: Dictionary = {}
var _idle_anim_timer: float = 0.0
var _hurt_vis_timer: float = 0.0
var _death_anim_timer: float = 0.0
var _attack_dur: float = 0.22
var _slash_tex: Array[Texture2D] = []
var _flash_mat: ShaderMaterial
var _flash_tween: Tween = null
var _blood_ribbon: Line2D = null
var _shadow_node: Polygon2D = null

@onready var sprite: Sprite2D = $Sprite2D

const SWORD_WAVE_SCRIPT := preload("res://scripts/sword_wave.gd")
const SHADOW_ECHO_SCRIPT := preload("res://scripts/shadow_echo.gd")
const SKIN_DATA := preload("res://scripts/data/skin_data.gd")
var _skin_trail_color: Color = Color(0.45, 0.88, 1.0, 0.80)
const HIT_FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const PROP_KRAMPUS_HAT := preload("res://assets/sprites/xmas/prop_krampus_hat.png")
var _krampus_hat: Sprite2D = null
var _weapon_idx: int = 0
var current_weapon: Dictionary = WeaponData.get_weapon("greatsword")
var weapon_id: String:
	get:
		return String(current_weapon.get("id", "greatsword"))
var _lance_crit_timer: float = 0.0
var _resonance_timer: float = 0.0
var _resonance_cd: float = 0.0
var _xmas_frost_echo_cd: float = 0.0
var _xmas_krampus_lash_cd: float = 0.0
var _xmas_midnight_gift_cd: float = 0.0
var _xmas_sleigh_bell_cd: float = 0.0
var _xmas_sleigh_bell_timer: float = 0.0
var _xmas_sleigh_bell_charged: bool = false
var _xmas_gingerbread_execs: int = 0
var _xmas_gingerbread_poise: float = 0.0
var _xmas_gingerbread_crit_timer: float = 0.0
var _xmas_nutcracker_cd: float = 0.0
var _xmas_mistletoe_extends: int = 0
var _xmas_gift_crit_timer: float = 0.0
var _xmas_parry_clash_count: int = 0
var _xmas_switch_window: float = 0.0
var _xmas_sleigh_bonus_mult: float = 1.0
var _tex_slash_dual: Texture2D
var _tex_slash_scythe: Texture2D
var _tex_slash_axe: Texture2D
var _tex_slash_hook: Texture2D
var _weapon_spirit: Sprite2D = null
var _weapon_spirit_tex: Dictionary = {}

func _ready() -> void:
	add_to_group("player")
	max_hp = 100 + CombatJuice.altar_hp_lvl * 20
	hp = max_hp
	soul_flame = min(100.0, CombatJuice.altar_flame_lvl * 15.0)
	sprite.offset = Vector2(0, -22)
	sprite.position = Vector2(0, 16)
	for key in ["idle", "run1", "run2", "run3", "run4", "jump", "fall", "dash", "windup", "atk1", "atk2", "atk3"]:
		_tex[key] = load("res://assets/sprites/player_%s.png" % key)
	for i in [1, 2, 3]:
		_slash_tex.append(load("res://assets/sprites/slash_%d.png" % i))
	_tex_slash_dual = load("res://assets/sprites/slash_dual.png")
	_tex_slash_scythe = load("res://assets/sprites/slash_scythe.png")
	_tex_slash_axe = load("res://assets/sprites/slash_axe.png")
	_tex_slash_hook = load("res://assets/sprites/slash_hook.png")
	for wid_sp in WeaponData.WEAPON_ORDER:
		var sp_path := "res://assets/sprites/weapon_spirit_%s.png" % wid_sp
		if ResourceLoader.exists(sp_path):
			_weapon_spirit_tex[wid_sp] = load(sp_path)
	_anim_frames = {
		"idle": [load("res://assets/sprites/player_idle_0.png"), load("res://assets/sprites/player_idle_1.png"), load("res://assets/sprites/player_idle_2.png"), load("res://assets/sprites/player_idle_3.png"), load("res://assets/sprites/player_idle_4.png"), load("res://assets/sprites/player_idle_5.png")],
		"run": [load("res://assets/sprites/player_run_0.png"), load("res://assets/sprites/player_run_1.png"), load("res://assets/sprites/player_run_2.png"), load("res://assets/sprites/player_run_3.png"), load("res://assets/sprites/player_run_4.png"), load("res://assets/sprites/player_run_5.png"), load("res://assets/sprites/player_run_6.png"), load("res://assets/sprites/player_run_7.png")],
		"dash": [load("res://assets/sprites/player_dash_0.png"), load("res://assets/sprites/player_dash_1.png")],
		"jump": [load("res://assets/sprites/player_jump_0.png"), load("res://assets/sprites/player_jump_1.png")],
		"fall": [load("res://assets/sprites/player_fall_0.png"), load("res://assets/sprites/player_fall_1.png")],
		"atk1": [load("res://assets/sprites/player_atk1_0.png"), load("res://assets/sprites/player_atk1_1.png"), load("res://assets/sprites/player_atk1_2.png"), load("res://assets/sprites/player_atk1_3.png")],
		"atk2": [load("res://assets/sprites/player_atk2_0.png"), load("res://assets/sprites/player_atk2_1.png"), load("res://assets/sprites/player_atk2_2.png"), load("res://assets/sprites/player_atk2_3.png")],
		"atk3": [load("res://assets/sprites/player_atk3_0.png"), load("res://assets/sprites/player_atk3_1.png"), load("res://assets/sprites/player_atk3_2.png"), load("res://assets/sprites/player_atk3_3.png")],
		"hurt": [load("res://assets/sprites/player_hurt_0.png")],
		"death": [load("res://assets/sprites/player_death_0.png"), load("res://assets/sprites/player_death_1.png"), load("res://assets/sprites/player_death_2.png"), load("res://assets/sprites/player_death_3.png")],
	}

	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = HIT_FLASH_SHADER
	_apply_skin(SettingsManager.selected_skin)
	SettingsManager.skin_changed.connect(_apply_skin)
	if not CombatEventBus.boss_posture_broken.is_connected(_on_xmas_boss_broken):
		CombatEventBus.boss_posture_broken.connect(_on_xmas_boss_broken)
	# Crisp 1px cool-cyan rim outline so dark knight pops clearly against gothic background
	_flash_mat.set_shader_parameter("outline_width", 1.0)
	_flash_mat.set_shader_parameter("outline_color", Color(0.58, 0.90, 1.0, 0.55))
	sprite.material = _flash_mat
	_sync_mastery_sheen()
	_krampus_hat = Sprite2D.new()
	_krampus_hat.texture = PROP_KRAMPUS_HAT
	_krampus_hat.position = Vector2(1.0, -35.0)
	_krampus_hat.z_index = 2
	sprite.add_child(_krampus_hat)

	# Subtle grounded contact shadow beneath feet
	_shadow_node = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(12):
		var a := float(i) / 12.0 * TAU
		pts.append(Vector2(cos(a) * 10.0, sin(a) * 3.0))
	_shadow_node.polygon = pts
	_shadow_node.position = Vector2(0, 15)
	_shadow_node.color = Color(0.02, 0.01, 0.05, 0.55)
	_shadow_node.z_index = 8
	add_child(_shadow_node)

	# Personal rim light so the knight is always clearly illuminated in dark corridors
	var p_light := PointLight2D.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 0.0)
	gtex.width = 128
	gtex.height = 128
	p_light.texture = gtex
	p_light.texture_scale = 1.45
	p_light.color = Color(0.72, 0.88, 1.0)
	p_light.energy = 0.62
	p_light.position = Vector2(0, -4)
	add_child(p_light)

	_blood_ribbon = Line2D.new()
	_blood_ribbon.top_level = true
	_blood_ribbon.width = 2.4
	_blood_ribbon.default_color = Color(1.0, 0.22, 0.36, 0.85)
	_blood_ribbon.material = CombatJuice.get_additive_material()
	_blood_ribbon.z_index = 18
	_blood_ribbon.visible = false
	add_child(_blood_ribbon)

	_weapon_spirit = Sprite2D.new()
	_weapon_spirit.z_index = -1
	_weapon_spirit.scale = Vector2(0.88, 0.88)
	_weapon_spirit.position = Vector2(-15.0, -24.0)
	add_child(_weapon_spirit)
	_sync_mastery_sheen()
	_emit_stats()

func grant_boon(boon_id: String) -> void:
	match boon_id:
		"fallback_vitality":
			fallback_stacks["vitality"] = int(fallback_stacks["vitality"]) + 1
			if SettingsManager.challenge_trial == "one_hp_asura" and not CombatJuice.in_dojo_mode:
				soul_aegis_charges = mini(soul_aegis_charges + 1, 2)
				fallback_stacks["crit"] = int(fallback_stacks["crit"]) + 1
			else:
				max_hp += 25
				heal(35)
		"fallback_haste":
			fallback_stacks["haste"] = int(fallback_stacks["haste"]) + 1
		"fallback_crit":
			fallback_stacks["crit"] = int(fallback_stacks["crit"]) + 1
		_:
			boons[boon_id] = true
			if boon_id.begins_with("duo_"):
				var duo_count := 0
				for bk in boons.keys():
					if String(bk).begins_with("duo_"):
						duo_count += 1
				if duo_count >= 2:
					CombatJuice.unlock_achievement("twin_harmony")

func _get_cd_mult() -> float:
	var base := maxf(0.55, 1.0 - int(fallback_stacks["haste"]) * 0.15)
	if CombatJuice.has_endless_affix("temporal_rift"):
		base *= 0.80
	if _is_iron_discipline_active():
		base *= 0.85
	if CombatJuice.pawn_time_active:
		base *= 0.72
	return base * 0.50 if _pact_active_timer > 0.0 else base

func _is_asura_trial_active() -> bool:
	return SettingsManager.challenge_trial == "one_hp_asura" and not CombatJuice.in_dojo_mode

func _is_blade_tempest_active() -> bool:
	return SettingsManager.challenge_trial == "blade_tempest" and not CombatJuice.in_dojo_mode

func _is_iron_discipline_active() -> bool:
	return SettingsManager.challenge_trial == "iron_discipline" and not CombatJuice.in_dojo_mode

func _get_crit_mult() -> float:
	var raw := 1.4 + int(fallback_stacks["crit"]) * 0.20 + pawn_crit_mult_bonus + (0.25 if _xmas_gingerbread_crit_timer > 0.0 else 0.0) + (0.35 if CombatJuice.has_endless_affix("glass_covenant") else 0.0)
	return raw if raw <= 2.6 else minf(3.2, 2.6 + (raw - 2.6) * 0.35)

func is_blood_overdrive() -> bool:
	if _devour_fury_timer > 0.0 and CombatEventBus.can_trigger("duo_crimson_sovereign", self):
		return true
	if _inferno_zone_timer > 0.0 and global_position.distance_to(_inferno_zone_pos) <= 120.0:
		return true
	return _blood_debt > 0 or rally_hp >= maxf(25.0, float(max_hp) * 0.25)

func get_devour_fury_remaining() -> float:
	return _devour_fury_timer

func get_obsidian_fang_remaining() -> float:
	return maxf(0.0, _obsidian_fang_timer)

func _get_damage_mult() -> float:
	var harvest_bonus := CombatEventBus.get_harvest_crit_bonus(CombatJuice.execute_count, self)
	var flame_bonus := 0.20 if soul_flame >= 80.0 else 0.0
	var lv2_bonus := 0.75 if CombatJuice.has_endless_affix("compound_greed") else 0.50
	var pact_bonus := (lv2_bonus if _pact_leverage >= 2 else 0.25) if _pact_active_timer > 0.0 else 0.0
	var debt_bonus := _debt_bonus_amount if _debt_bonus_timer > 0.0 else 0.0
	var overdrive_bonus := 0.22 if is_blood_overdrive() else 0.0
	var devour_bonus := 0.30 if _devour_fury_timer > 0.0 else 0.0
	var endless_bonus := 0.25 if CombatJuice.endless_loop >= 4 else 0.0
	var relic_guilt_bonus := 0.22 if (has_relic("scales_of_guilt") and (hp <= 1 or float(hp) < float(max_hp) * 0.55)) else 0.0
	var relic_fang_bonus := 0.22 if _obsidian_fang_timer > 0.0 else 0.0
	var relic_cov_bonus := float(mini(3, CombatEventBus.count_duo_boons(self))) * 0.08 if has_relic("covenant_seal") else 0.0
	var raw_mult := 1.0 + harvest_bonus + flame_bonus + pact_bonus + debt_bonus + overdrive_bonus + devour_bonus + endless_bonus + pawn_dmg_bonus + relic_guilt_bonus + relic_fang_bonus + relic_cov_bonus
	var capped := minf(raw_mult, 2.50) + maxf(0.0, raw_mult - 2.50) * 0.45
	var forge_mult := 1.0 + float(mini(forge_serrated_stacks, 3)) * 0.18
	var harmony_mult := 1.22 if _dual_harmony_timer > 0.0 else 1.0
	var active_trial := "" if CombatJuice.in_dojo_mode else SettingsManager.challenge_trial
	var trial_mult := 0.45 if active_trial == "parry_master" else (0.55 if active_trial == "echo_puppeteer" else (0.70 if active_trial == "blade_tempest" else 1.0))
	var chalice_mult := 1.38 if chalice_frenzy_timer > 0.0 else 1.0
	var moon_mult := (1.35 if CombatJuice.blood_moon_frenzy_active else 1.0) * _xmas_sleigh_bonus_mult
	var mastery_mult := WeaponMasteryData.get_damage_mult(CombatJuice.get_weapon_mastery_level(weapon_id))
	if _debt_backfire_timer > 0.0:
		mastery_mult *= 0.85
	if CombatJuice.has_endless_affix("crimson_echo"):
		mastery_mult *= 1.18
	var total := capped * pawn_indep_mult * forge_mult * harmony_mult * trial_mult * chalice_mult * moon_mult * mastery_mult
	if total > 4.5:
		total = minf(6.5, 4.5 + (total - 4.5) * 0.35)
	return total

func _is_target_alive(node: Node) -> bool:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return false
	if "_is_dead" in node and bool(node.get("_is_dead")):
		return false
	if "is_dead" in node and bool(node.get("is_dead")):
		return false
	return true

func _extend_rally_hold(base_dur: float) -> void:
	_rally_hold_timer = maxf(_rally_hold_timer, base_dur + (2.5 if has_relic("blood_hourglass") else 0.0))

func _enter_state(new_state: ActionState) -> void:
	if _state == ActionState.DASH and new_state != ActionState.DASH:
		if _dash_invuln_active and _dash_timer > 0.0:
			_invuln_timer = maxf(0.0, _invuln_timer - _dash_timer)
		_dash_invuln_active = false
	if _state == ActionState.SKILL2 and new_state != ActionState.SKILL2:
		_clear_skill2_vortex()
	if _state == ActionState.AIR_SLAM and new_state != ActionState.AIR_SLAM:
		_clear_slam_lance()
	if new_state != ActionState.ATTACK:
		_swing_air_hang = false
		_attack_timer = 0.0
		_windup_vis_timer = 0.0
		if new_state != ActionState.FREE:
			_attack_buffer_timer = 0.0
	_state = new_state

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_handle_inputs()

	match _state:
		ActionState.SKILL2:
			_process_skill2(delta)
		ActionState.AIR_SLAM:
			_process_air_slam(delta)
		ActionState.DASH:
			_process_dash(delta)
		ActionState.FREE, ActionState.ATTACK:
			_process_movement(delta)

	var pre_fall_y := velocity.y
	move_and_slide()
	var now_on_floor := is_on_floor()
	if is_instance_valid(_shadow_node):
		_shadow_node.visible = now_on_floor
	if now_on_floor and not _was_on_floor and _state != ActionState.AIR_SLAM:
		CombatJuice.play_sfx("land_thud", 0.08, -11.0)
		var impact_ratio := clampf(pre_fall_y / 460.0, 0.25, 1.0)
		sprite.scale = Vector2(1.0 + 0.34 * impact_ratio, 1.0 - 0.30 * impact_ratio)
		var effects := _get_effects_layer()
		CombatJuice.spawn_hit_sparks(global_position + Vector2(0, 14), Vector2.UP, Color(0.68, 0.64, 0.78, 0.85), int(4 + impact_ratio * 5), effects)
		if impact_ratio >= 0.55:
			CombatJuice.spawn_ring_wave(global_position + Vector2(0, 14), 5.0, 22.0, Color(0.70, 0.68, 0.82, 0.55), 0.16, effects, 2.0, 0.32)
	_last_fall_speed = pre_fall_y
	_was_on_floor = now_on_floor
	if _clash_chain_timer > 0.0:
		_clash_chain_timer -= delta
		if _clash_chain_timer <= 0.0:
			_clash_chain_count = 0
	if _switch_chain_timer > 0.0:
		_switch_chain_timer -= delta
		if _switch_chain_timer <= 0.0:
			_switch_chain_count = 0
	if _dual_harmony_timer > 0.0:
		_dual_harmony_timer = maxf(0.0, _dual_harmony_timer - delta)
	if chalice_frenzy_timer > 0.0:
		chalice_frenzy_timer = maxf(0.0, chalice_frenzy_timer - delta)
	if _chalice_cd > 0.0:
		_chalice_cd = maxf(0.0, _chalice_cd - delta)
	if _aegis_forge_cd > 0.0:
		_aegis_forge_cd = maxf(0.0, _aegis_forge_cd - delta)
	if _harmony_echo_cd > 0.0:
		_harmony_echo_cd = maxf(0.0, _harmony_echo_cd - delta)
	if _watch_crit_timer > 0.0:
		_watch_crit_timer = maxf(0.0, _watch_crit_timer - delta)
	if _lance_crit_timer > 0.0:
		_lance_crit_timer = maxf(0.0, _lance_crit_timer - delta)
	if _bell_shard_cd > 0.0:
		_bell_shard_cd = maxf(0.0, _bell_shard_cd - delta)
	if _xmas_frost_echo_cd > 0.0:
		_xmas_frost_echo_cd = maxf(0.0, _xmas_frost_echo_cd - delta)
	if _xmas_krampus_lash_cd > 0.0:
		_xmas_krampus_lash_cd = maxf(0.0, _xmas_krampus_lash_cd - delta)
	if _xmas_midnight_gift_cd > 0.0:
		_xmas_midnight_gift_cd = maxf(0.0, _xmas_midnight_gift_cd - delta)
	if _xmas_sleigh_bell_cd > 0.0:
		_xmas_sleigh_bell_cd = maxf(0.0, _xmas_sleigh_bell_cd - delta)
	if _xmas_sleigh_bell_timer > 0.0:
		_xmas_sleigh_bell_timer = maxf(0.0, _xmas_sleigh_bell_timer - delta)
		if _xmas_sleigh_bell_timer <= 0.0:
			_xmas_sleigh_bell_charged = false
	if _xmas_gingerbread_poise > 0.0:
		_xmas_gingerbread_poise = maxf(0.0, _xmas_gingerbread_poise - delta)
	if _xmas_gingerbread_crit_timer > 0.0:
		_xmas_gingerbread_crit_timer = maxf(0.0, _xmas_gingerbread_crit_timer - delta)
	if _xmas_nutcracker_cd > 0.0:
		_xmas_nutcracker_cd = maxf(0.0, _xmas_nutcracker_cd - delta)
	if _xmas_gift_crit_timer > 0.0:
		_xmas_gift_crit_timer = maxf(0.0, _xmas_gift_crit_timer - delta)
	if _xmas_switch_window > 0.0:
		_xmas_switch_window = maxf(0.0, _xmas_switch_window - delta)
	if hp > 0 and _state in [ActionState.FREE, ActionState.ATTACK] and Input.is_action_just_pressed("chalice") and _chalice_cd <= 0.0:
		_activate_blood_chalice()
	_cached_exec_target = _find_execute_target()
	_update_visuals(delta)
	_stats_emit_timer -= delta
	var cur_exec_flag := is_instance_valid(_cached_exec_target)
	if _stats_emit_timer <= 0.0 or hp != _last_emitted_hp or int(rally_hp) != _last_emitted_rally or cur_exec_flag != _last_emitted_exec:
		_stats_emit_timer = 0.065
		_emit_stats()

func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
		_jumps_left = 2
		_air_hang_left = 2
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		if _coyote_timer <= 0.0 and _jumps_left > 1:
			_jumps_left = 1

	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_attack_buffer_timer = maxf(0.0, _attack_buffer_timer - delta)
	_dash_buffer_timer = maxf(0.0, _dash_buffer_timer - delta)
	_skill1_buffer_timer = maxf(0.0, _skill1_buffer_timer - delta)
	_switch_buffer_timer = maxf(0.0, _switch_buffer_timer - delta)
	_lunge_hold_timer = maxf(0.0, _lunge_hold_timer - delta)
	_hit_cancel_window = maxf(0.0, _hit_cancel_window - delta)
	_debt_blade_cd = maxf(0.0, _debt_blade_cd - delta)
	_sky_refresh_cd = maxf(0.0, _sky_refresh_cd - delta)
	_portable_jar_cd = maxf(0.0, _portable_jar_cd - delta)
	_obsidian_fang_timer = maxf(0.0, _obsidian_fang_timer - delta)
	if _inferno_zone_timer > 0.0:
		_inferno_zone_timer = maxf(0.0, _inferno_zone_timer - delta)
		_inferno_tick_timer -= delta
		if _inferno_tick_timer <= 0.0:
			_inferno_tick_timer = 0.45
			var z_dmg := int(round(16.0 * _get_damage_mult()))
			var p_mult := CombatEventBus.get_posture_mult(self)
			var eff := _get_effects_layer()
			if is_instance_valid(eff):
				CombatJuice.spawn_ring_wave(_inferno_zone_pos, 18.0, 118.0, Color(1.0, 0.34, 0.16, 0.55), 0.35, eff, 2.2, 0.32)
			for node in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(node) and (node as Node2D).global_position.distance_to(_inferno_zone_pos) <= 120.0:
					if node.has_method("take_damage"):
						node.take_damage(z_dmg, Vector2(0.0, -25.0), false)
					if is_instance_valid(node) and node.has_method("take_posture_damage"):
						node.take_posture_damage(6.0 * p_mult)
	_dash_cd = max(0.0, _dash_cd - delta)
	_air_slam_cd = max(0.0, _air_slam_cd - delta)
	_skill1_cd = max(0.0, _skill1_cd - delta)
	_skill2_cd = max(0.0, _skill2_cd - delta)
	_echo_cd = max(0.0, _echo_cd - delta)
	_switch_cd = maxf(0.0, _switch_cd - delta)
	_pact_cd = max(0.0, _pact_cd - delta)
	_debt_bonus_timer = maxf(0.0, _debt_bonus_timer - delta)
	_debt_backfire_timer = maxf(0.0, _debt_backfire_timer - delta)
	_devour_fury_timer = maxf(0.0, _devour_fury_timer - delta)
	_duo_immortal_cd = maxf(0.0, _duo_immortal_cd - delta)
	_duo_immortal_buff_timer = maxf(0.0, _duo_immortal_buff_timer - delta)
	_duo_overflow_cd = maxf(0.0, _duo_overflow_cd - delta)
	_metronome_cd = maxf(0.0, _metronome_cd - delta)
	_metronome_timer = maxf(0.0, _metronome_timer - delta)
	_kusari_lv4_timer = maxf(0.0, _kusari_lv4_timer - delta)
	_exec_domino_timer = maxf(0.0, _exec_domino_timer - delta)
	_taunt_ticket_cd = maxf(0.0, _taunt_ticket_cd - delta)
	if has_relic("pocket_belfry") and hp > 0 and not CombatJuice.in_safe_room and not get_tree().get_nodes_in_group("enemies").is_empty():
		_belfry_timer -= delta
		if _belfry_timer <= 0.0:
			_belfry_timer = 8.0
			_trigger_pocket_belfry()
	if _blood_debt > 0 and _pact_active_timer <= 0.0:
		_pact_active_timer = 10.0
	if not _clash_lock_timers.is_empty():
		var expired_clash_ids: Array = []
		for ck in _clash_lock_timers.keys():
			var rem := float(_clash_lock_timers[ck]) - delta
			if rem <= 0.0:
				expired_clash_ids.append(ck)
			else:
				_clash_lock_timers[ck] = rem
		for ek in expired_clash_ids:
			_clash_lock_timers.erase(ek)
	if _pact_active_timer > 0.0 and not CombatJuice.in_safe_room:
		_pact_active_timer = max(0.0, _pact_active_timer - delta)
		if _pact_active_timer <= 0.0:
			_pact_leverage = 0
			if _blood_debt > 0:
				# Unpaid Blood Debt backfires!
				_blood_debt = 0
				CombatJuice.set_blood_debt_state(false)
				var prev_hp := hp
				var remain_ratio := 0.25 if SettingsManager.has_heat_pact("blood_tax") else 0.5
				if CombatJuice.has_endless_affix("compound_greed"):
					remain_ratio *= 0.5
				hp = maxi(1, int(round(float(hp) * remain_ratio)))
				rally_hp = 0.0
				soul_flame = 0.0
				soul_aegis_charges = 0
				_pact_cd = maxf(_pact_cd, 10.0)
				_debt_backfire_timer = 7.0
				CombatJuice.shake(6.0, Vector2.DOWN)
				var bf_txt := "血债反噬 · 魂焰溃散(7s易伤)!" if prev_hp <= 1 else "血债反噬 · 魂盾崩解(7s易伤)!"
				CombatJuice.spawn_callout(global_position + Vector2(-40, -28), bf_txt, Color(1.0, 0.20, 0.30), _get_effects_layer())
				_flash_white(Color(1.0, 0.15, 0.25))
				_emit_stats()
			_pact_had_rally = false
			if is_instance_valid(_flash_mat):
				_flash_mat.set_shader_parameter("outline_color", Color(0.58, 0.90, 1.0, 0.55))
	_invuln_timer = max(0.0, _invuln_timer - delta)
	if _invuln_timer <= 0.0:
		_dash_invuln_active = false
	_poise_timer = max(0.0, _poise_timer - delta)
	_resonance_timer = max(0.0, _resonance_timer - delta)
	_resonance_cd = max(0.0, _resonance_cd - delta)
	_switch_strike_cd = max(0.0, _switch_strike_cd - delta)

	# Rally (虚血) decay after 2.6s hold (paused in safe rooms)
	if rally_hp > 0.0 and not CombatJuice.in_safe_room:
		if _rally_hold_timer > 0.0:
			_rally_hold_timer -= delta
		else:
			var decay_rate := 22.5 if SettingsManager.heat_level >= 5 else 18.0
			rally_hp = max(0.0, rally_hp - decay_rate * delta)
			if rally_hp <= 0.01:
				_rally_recovered_cycle = 0.0

	# Soul Flame (魂焰) slow decay when out of combat (paused in safe rooms)
	if soul_flame > 0.0 and not CombatJuice.in_safe_room:
		if _flame_decay_delay > 0.0:
			_flame_decay_delay -= delta
		else:
			var decay_spd := 18.0 if CombatJuice.has_endless_affix("soul_overcharge") else 12.0
			soul_flame = max(0.0, soul_flame - decay_spd * delta)

	if _state == ActionState.ATTACK:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_enter_state(ActionState.FREE)
	else:
		if _combo_reset_timer > 0.0:
			_combo_reset_timer -= delta
			if _combo_reset_timer <= 0.0:
				_combo_step = 0

func _handle_inputs() -> void:
	var can_act := (_state == ActionState.FREE or _state == ActionState.ATTACK)

	# Record input buffers regardless of current action state (zero dropped inputs)
	if Input.is_action_just_pressed("jump"):
		if can_act and Input.is_action_pressed("move_down") and (is_on_floor() or _coyote_timer > 0.0) and global_position.y < 305.0:
			position.y += 6.0
			velocity.y = maxf(velocity.y, 75.0)
			_coyote_timer = 0.0
			_jumps_left = mini(_jumps_left, 1)
			_jump_buffer_timer = 0.0
		else:
			_jump_buffer_timer = jump_buffer_time

	if Input.is_action_just_pressed("dash"):
		_dash_buffer_timer = dash_buffer_time

	if Input.is_action_just_pressed("attack"):
		if not is_on_floor() and Input.is_action_pressed("move_down") and can_act and _air_slam_cd <= 0.0:
			_start_air_slam()
			return
		_attack_buffer_timer = attack_buffer_time

	if Input.is_action_just_pressed("switch_weapon"):
		_switch_buffer_timer = 0.12
	if Input.is_action_just_pressed("skill_1"):
		if _exec_domino_timer > 0.0 and hp > 0 and can_act:
			var domino_t := _find_execute_target()
			if is_instance_valid(domino_t):
				_exec_domino_timer = 0.0
				_perform_soul_execute(domino_t)
				return
		_skill1_buffer_timer = 0.13

	if _switch_buffer_timer > 0.0 and can_act and (_switch_cd <= 0.0 or (_hit_cancel_window > 0.0 and _switch_strike_cd <= 0.0)):
		_switch_buffer_timer = 0.0
		_switch_weapon()

	if _dash_buffer_timer > 0.0 and _dash_cd <= 0.0 and can_act:
		_dash_buffer_timer = 0.0
		if Input.is_action_pressed("move_down") and _try_shadow_swap():
			return
		_start_dash()
		return

	if _skill1_buffer_timer > 0.0 and can_act:
		if _exec_domino_timer > 0.0 and hp > 0:
			var domino_buf_t := _find_execute_target()
			if is_instance_valid(domino_buf_t):
				_skill1_buffer_timer = 0.0
				_exec_domino_timer = 0.0
				_perform_soul_execute(domino_buf_t)
				return
		if _skill1_cd <= 0.0:
			_skill1_buffer_timer = 0.0
			_cast_execute_or_lunge()
			return

	if Input.is_action_just_pressed("blood_pact") and can_act:
		if _pact_active_timer > 0.0 and _pact_leverage == 1:
			_cast_compound_blood_pact()
		elif _pact_cd <= 0.0:
			_cast_blood_pact()
		return

	if Input.is_action_just_pressed("skill_2") and _skill2_cd <= 0.0 and can_act:
		_cast_skill2_tempest()
		return

	if _attack_buffer_timer > 0.0 and _state == ActionState.FREE:
		_attack_buffer_timer = 0.0
		if not is_on_floor() and Input.is_action_pressed("move_down") and _air_slam_cd <= 0.0:
			_start_air_slam()
		else:
			_start_melee_attack()

func _get_flame_speed_mult() -> float:
	var pact_spd := 0.20 if _pact_active_timer > 0.0 else 0.0
	var devour_spd := 0.18 if _devour_fury_timer > 0.0 else 0.0
	var immortal_spd := 0.20 if _duo_immortal_buff_timer > 0.0 else 0.0
	var metro_spd := 0.12 if _metronome_timer > 0.0 else 0.0
	var kusari_spd := 0.15 if _kusari_lv4_timer > 0.0 else 0.0
	return 1.0 + (soul_flame / 100.0) * 0.28 + pact_spd + devour_spd + immortal_spd + metro_spd + kusari_spd

func _process_movement(delta: float) -> void:
	var is_atk := (_state == ActionState.ATTACK)
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0 and not is_atk:
		facing = 1 if dir > 0.0 else -1

	var spd := move_speed * _get_flame_speed_mult() * CombatJuice.get_style_speed_mult() * (1.12 if _xmas_sleigh_bell_timer > 0.0 else 1.0)
	if is_atk:
		if _lunge_hold_timer <= 0.0:
			if is_on_floor():
				velocity.x = move_toward(velocity.x, dir * spd * 0.35, attack_friction * delta)
			else:
				velocity.x = move_toward(velocity.x, dir * spd * 0.78, air_friction * 0.45 * delta)
	elif is_on_floor():
		if dir != 0.0:
			velocity.x = move_toward(velocity.x, dir * spd, ground_accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
	else:
		var in_apex := absf(velocity.y) < 62.0
		var air_spd := spd * (1.08 if in_apex else 1.0)
		if dir != 0.0:
			velocity.x = move_toward(velocity.x, dir * air_spd, air_accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, air_friction * delta)

	if not is_on_floor():
		var in_apex := absf(velocity.y) < 62.0 and not Input.is_action_pressed("move_down")
		var g := gravity_apex if in_apex else (gravity_up if velocity.y < 0.0 else gravity_down)
		velocity.y += g * delta
		if is_atk and _swing_air_hang and velocity.y > 35.0:
			velocity.y = 35.0
		if Input.is_action_pressed("move_down") and velocity.y > 0.0 and not is_atk:
			velocity.y = maxf(velocity.y, fast_fall_speed)
		velocity.y = minf(velocity.y, 580.0)

	if _jump_buffer_timer > 0.0:
		var can_jump_cancel := (_state != ActionState.ATTACK) or (_hit_cancel_window > 0.0) or (_attack_timer <= _attack_dur * 0.45)
		var effects := _get_effects_layer()
		if can_jump_cancel and _coyote_timer > 0.0:
			if _state == ActionState.ATTACK:
				_enter_state(ActionState.FREE)
			velocity.y = jump_velocity
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			_jumps_left = 1
			sprite.scale = Vector2(0.76, 1.30)
			CombatJuice.play_sfx("jump", 0.06, -7.5)
			CombatJuice.spawn_ring_wave(global_position + Vector2(0, 14), 4.0, 22.0, Color(0.75, 0.78, 0.92, 0.65), 0.16, effects, 2.2, 0.34)
			CombatJuice.spawn_hit_sparks(global_position + Vector2(0, 14), Vector2.UP, Color(0.70, 0.68, 0.84, 0.85), 6, effects)
		elif can_jump_cancel and _jumps_left > 0:
			if _state == ActionState.ATTACK:
				_enter_state(ActionState.FREE)
			velocity.y = double_jump_velocity
			_jump_buffer_timer = 0.0
			_jumps_left -= 1
			sprite.scale = Vector2(0.70, 1.38)
			CombatJuice.play_sfx("jump", 0.12, -7.5)
			CombatJuice.spawn_ring_wave(global_position + Vector2(0, 12), 5.0, 32.0, Color(0.42, 0.92, 1.0, 0.90), 0.22, effects, 2.8, 0.36)
			CombatJuice.spawn_hit_sparks(global_position + Vector2(0, 12), Vector2.DOWN, Color(0.45, 0.92, 1.0), 10, effects)

	if Input.is_action_just_released("jump") and velocity.y < -120.0:
		velocity.y *= 0.50

func _start_dash() -> void:
	_on_xmas_dash_or_switch(false)
	if _echo_cd <= 0.0:
		_spawn_shadow_echo(global_position, Color(0.45, 0.88, 1.0, 0.72))
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
	_enter_state(ActionState.DASH)
	_dash_timer = DASH_DURATION
	_dash_cd = DASH_COOLDOWN * _get_cd_mult() * (0.65 if (is_blood_overdrive() and CombatEventBus.can_trigger("blood_bounty_hunter", self)) else 1.0) * (0.80 if has_relic("crimson_watch") else 1.0)
	if has_relic("crimson_watch"):
		_watch_crit_timer = maxf(_watch_crit_timer, 1.5)
	_trigger_ashen_metronome()
	if weapon_id == "shadow_lance" and CombatJuice.get_weapon_mastery_level("shadow_lance") >= 3:
		_lance_crit_timer = 1.2
	_dash_hit_ids.clear()
	if _invuln_timer < DASH_DURATION:
		_invuln_timer = DASH_DURATION
		_dash_invuln_active = true
	else:
		_dash_invuln_active = false
	velocity = Vector2(facing * DASH_SPEED, 0.0)
	_afterimage_timer = 0.0
	sprite.scale = Vector2(1.36, 0.74)
	var dm_cfg := CombatEventBus.get_dash_mark_config(self)
	var dash_col: Color = dm_cfg["dash_col"] if bool(dm_cfg["enabled"]) else _skin_trail_color
	var effects := _get_effects_layer()
	CombatJuice.spawn_ring_wave(global_position, 4.0, 26.0, dash_col, 0.16, effects, 2.5, 1.2)
	CombatJuice.spawn_hit_sparks(global_position, Vector2(-facing, -0.15), dash_col, 8, effects)
	CombatJuice.play_sfx("dash", 0.10, -7.5)
	CombatJuice.shake(2.2, Vector2(facing, 0))

func _process_dash(delta: float) -> void:
	_dash_timer -= delta
	velocity = Vector2(facing * DASH_SPEED, 0.0)
	_afterimage_timer -= delta
	if _afterimage_timer <= 0.0:
		_afterimage_timer = 0.035
		var tint: Color = CombatEventBus.get_dash_mark_config(self)["trail_col"]
		CombatJuice.spawn_afterimage(sprite, _get_effects_layer(), tint)

	if CombatEventBus.can_trigger("dash_mark", self):
		for node in get_tree().get_nodes_in_group("damageable"):
			if not is_instance_valid(node):
				continue
			var id := node.get_instance_id()
			if _dash_hit_ids.has(id):
				continue
			if (node as Node2D).global_position.distance_to(global_position) <= 28.0:
				_dash_hit_ids[id] = true
				var dash_dmg := int(round(18.0 * _get_damage_mult()))
				node.take_damage(dash_dmg, Vector2(facing * 90.0, -40.0), false)
				if node.has_method("apply_soul_mark"):
					node.apply_soul_mark()
				var is_el := bool(node.get("is_elite")) if ("is_elite" in node) else false
				var callout_txt := "破防!" if is_el else "刻痕!"
				CombatJuice.spawn_callout((node as Node2D).global_position, callout_txt, Color(0.45, 0.9, 1.0), _get_effects_layer())

	if _dash_timer <= 0.055:
		if _skill1_buffer_timer > 0.0:
			if _exec_domino_timer > 0.0 and hp > 0:
				var dash_domino_t := _find_execute_target()
				if is_instance_valid(dash_domino_t):
					_skill1_buffer_timer = 0.0
					_exec_domino_timer = 0.0
					_enter_state(ActionState.FREE)
					_perform_soul_execute(dash_domino_t)
					return
			if _skill1_cd <= 0.0:
				_skill1_buffer_timer = 0.0
				_enter_state(ActionState.FREE)
				_cast_execute_or_lunge()
				return
		if _attack_buffer_timer > 0.0:
			_attack_buffer_timer = 0.0
			_enter_state(ActionState.FREE)
			if not is_on_floor() and Input.is_action_pressed("move_down") and _air_slam_cd <= 0.0:
				_start_air_slam()
			else:
				_start_melee_attack()
			return
		if _jump_buffer_timer > 0.0 and (_coyote_timer > 0.0 or _jumps_left > 0):
			var from_ground := _coyote_timer > 0.0
			_enter_state(ActionState.FREE)
			velocity.x = facing * DASH_SPEED * 0.78
			velocity.y = jump_velocity if from_ground else double_jump_velocity
			if from_ground:
				position.y -= 1.0
				_coyote_timer = 0.0
				_jumps_left = 1
			else:
				_jumps_left -= 1
			_jump_buffer_timer = 0.0
			sprite.scale = Vector2(0.74, 1.32)
			CombatJuice.play_sfx("jump", 0.06 if from_ground else 0.12, -7.5)
			CombatJuice.spawn_ring_wave(global_position + Vector2(0, 12), 5.0, 28.0, Color(0.42, 0.92, 1.0, 0.85), 0.18, _get_effects_layer(), 2.4, 0.35)
			return
	if _dash_timer <= 0.0:
		_enter_state(ActionState.FREE)
		velocity.x *= 0.45

func _start_melee_attack() -> void:
	if _dash_invuln_active:
		_invuln_timer = maxf(0.0, _invuln_timer - maxf(0.0, _dash_timer))
		_dash_invuln_active = false

	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1

	_swing_air_hang = false
	if not is_on_floor() and _air_hang_left > 0:
		_air_hang_left -= 1
		_swing_air_hang = true
		if velocity.y > 0.0:
			velocity.y = minf(velocity.y, 20.0)

	var steps: Array = current_weapon["steps"]
	_combo_step = (_combo_step % steps.size()) + 1
	var step_cfg: Dictionary = steps[_combo_step - 1]
	var joy_up := false
	var joypads := Input.get_connected_joypads()
	if joypads.size() > 0:
		var jid := int(joypads[0])
		joy_up = Input.get_joy_axis(jid, JOY_AXIS_LEFT_Y) < -0.55 or Input.is_joy_button_pressed(jid, JOY_BUTTON_DPAD_UP)
	_is_upward_slash = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_action_pressed("ui_up") or joy_up
	_lunge_hold_timer = 0.05
	_enter_state(ActionState.ATTACK)
	_combo_reset_timer = float(current_weapon["combo_reset"])

	var atk_spd := 1.0 / (1.0 + (soul_flame / 100.0) * 0.25 + (0.30 if _pact_active_timer > 0.0 else 0.0) + (0.18 if _devour_fury_timer > 0.0 else 0.0) + (0.12 if CombatJuice.pawn_time_active else 0.0))
	_attack_dur = float(step_cfg["duration"]) * atk_spd
	_attack_timer = _attack_dur
	var dmg_mult := _get_damage_mult()
	var dmg: int = int(round(float(step_cfg["damage"]) * dmg_mult))
	var is_finisher: bool = (_combo_step == steps.size())
	var is_crit: bool = bool(step_cfg["crit"])
	var lunge: float = float(step_cfg["lunge"])
	var reach: Vector2 = step_cfg["reach"]
	var kb_force: float = float(step_cfg["kb"])
	var sfx_name := String(step_cfg["sfx"])
	var step_pitch := 0.95 if _combo_step <= 1 else (1.00 if _combo_step == 2 else 1.07)
	CombatJuice.play_sfx(sfx_name, 0.06, -4.0 if sfx_name == "slash_heavy" else -5.5, false, step_pitch)
	var w_sig_id := String(current_weapon["id"])
	if w_sig_id == "greatsword":
		CombatJuice.play_sfx("slash_frost_cleave", 0.06, -6.5, false, step_pitch)
	elif w_sig_id == "reaper_scythe":
		CombatJuice.play_sfx("slash_reaper_whoosh", 0.06, -6.0, false, step_pitch)
	elif w_sig_id == "dual_blades" or w_sig_id == "kusarigama":
		CombatJuice.play_sfx("slash_chain", 0.08, -6.5, false, step_pitch)
	elif w_sig_id == "gunblade":
		CombatJuice.play_sfx("slash_gunshot", 0.06, -6.5, false, step_pitch)
	elif w_sig_id == "shadow_lance":
		CombatJuice.play_sfx("slash_pierce", 0.07, -6.5, false, step_pitch)
	elif w_sig_id == "abyssal_axe":
		CombatJuice.play_sfx("slash_axe_cleave", 0.06, -6.5, false, step_pitch)

	if is_finisher and (bool(current_weapon.get("finisher_poise", false)) or _xmas_gingerbread_poise > 0.0):
		_poise_timer = maxf(_poise_timer, 0.25)

	var resonance_triggered := false
	if _resonance_timer > 0.0 and _resonance_cd <= 0.0:
		_resonance_timer = 0.0
		_resonance_cd = 2.0
		resonance_triggered = true
		_spawn_sword_wave(int(round(36.0 * dmg_mult)))
	if is_finisher and CombatEventBus.can_trigger("crescent_finisher", self):
		_spawn_sword_wave(int(round(34.0 * dmg_mult)))

	velocity.x = facing * lunge
	_windup_vis_timer = 0.032
	var visual_heavy := is_crit or resonance_triggered
	sprite.scale = Vector2(1.42, 0.74) if visual_heavy else Vector2(1.24, 0.86)
	var w_tint: Color = current_weapon.get("color", Color(0.65, 0.88, 1.0))
	CombatJuice.spawn_afterimage(sprite, _get_effects_layer(), Color(w_tint.r, w_tint.g, w_tint.b, 0.62 if visual_heavy else 0.36))
	_spawn_slash_arc(_combo_step)
	_deal_melee_box_damage(reach, dmg, is_crit, kb_force, is_finisher, resonance_triggered)
	_trigger_shadow_echoes("melee", dmg, reach, current_weapon.get("color", Color(0.45, 0.90, 1.0)))

func _spawn_slash_arc(step: int) -> void:
	var effects := _get_effects_layer()
	var arc := Sprite2D.new()
	var style: String = String(current_weapon.get("slash_style", "sword"))
	var max_steps: int = maxi(1, (current_weapon.get("steps", []) as Array).size())
	var is_final_step: bool = (step >= max_steps)
	var cur_wid := String(current_weapon.get("id", "greatsword"))
	if cur_wid == "abyssal_axe" and _tex_slash_axe != null:
		arc.texture = _tex_slash_axe
		arc.scale = Vector2(1.38, 1.32) if is_final_step else Vector2(1.12, 1.08)
		arc.global_position = global_position + Vector2(facing * (34.0 if is_final_step else 28.0), -4.0)
	elif cur_wid == "kusarigama" and _tex_slash_hook != null:
		arc.texture = _tex_slash_hook
		arc.scale = Vector2(1.35, 1.18) if is_final_step else Vector2(1.15, 1.05)
		arc.global_position = global_position + Vector2(facing * 34.0, -3.0)
	elif style == "dual":
		arc.texture = _tex_slash_dual
		arc.scale = Vector2(1.1, 1.1) if step < 5 else Vector2(1.45, 1.35)
		arc.global_position = global_position + Vector2(facing * 22.0, -2.0)
	elif style == "scythe":
		arc.texture = _tex_slash_scythe
		arc.scale = Vector2(1.2, 1.2) if step == 1 else Vector2(1.48, 1.38)
		arc.global_position = global_position + Vector2(facing * 36.0, -4.0)
	elif style == "lance":
		arc.texture = _slash_tex[2]
		arc.scale = Vector2(1.65, 0.52) if step < 3 else Vector2(2.05, 0.68)
		arc.global_position = global_position + Vector2(facing * (34.0 if step < 3 else 44.0), -2.0)
		if is_instance_valid(effects):
			CombatJuice.spawn_slash_beam(global_position + Vector2(facing * 42.0, -2.0), 0.0 if facing > 0 else PI, 96.0 if step < 3 else 132.0, 10.0 if step < 3 else 15.0, Color(0.66, 0.86, 1.0, 0.92), 0.14, effects)
	elif style == "gunblade":
		arc.texture = _slash_tex[clampi(step - 1, 0, 2)]
		arc.global_position = global_position + Vector2(facing * (24.0 if step < 3 else 30.0), -2.0)
		arc.scale = Vector2(1.15, 1.15) if step < 3 else Vector2(1.55, 1.20)
		if step >= 3 and is_instance_valid(effects):
			CombatJuice.spawn_flash_light(global_position + Vector2(facing * 28.0, -2.0), Color(1.0, 0.62, 0.22), 1.6, 1.35, 0.16, effects)
			CombatJuice.spawn_hit_sparks(global_position + Vector2(facing * 26.0, -2.0), Vector2(facing, -0.1), Color(1.0, 0.72, 0.28), 12, effects)
	else:
		arc.texture = _slash_tex[2 if is_final_step else clampi(step - 1, 0, 1)]
		arc.global_position = global_position + Vector2(facing * (28.0 if is_final_step else 24.0), -2.0)
		arc.scale = Vector2(1.45, 1.45) if is_final_step else Vector2(1.15, 1.15)
	arc.flip_h = facing < 0
	var w_col: Color = current_weapon.get("color", Color(0.95, 0.35, 0.42))
	arc.modulate = w_col.lerp(Color.WHITE, 0.28)
	if SettingsManager.reduced_screen_fx:
		arc.modulate.a *= 0.62
	arc.material = CombatJuice.get_additive_material()
	arc.z_index = 20
	if not is_instance_valid(effects):
		arc.queue_free()
		return
	effects.add_child(arc)
	if not SettingsManager.reduced_screen_fx:
		var wid_vfx := String(current_weapon.get("id", "greatsword"))
		if is_final_step:
			var sp_pos := arc.global_position + Vector2(facing * 10.0, 0.0)
			CombatJuice.spawn_hit_sparks(sp_pos, Vector2(facing, -0.25), w_col, 9, effects)
			if wid_vfx == "reaper_scythe":
				CombatJuice.spawn_ring_wave(sp_pos, 6.0, 34.0, Color(0.76, 0.34, 1.0, 0.72), 0.16, effects, 2.2, 0.75)
			elif wid_vfx == "greatsword" or wid_vfx == "shadow_lance" or wid_vfx == "abyssal_axe":
				CombatJuice.spawn_hit_sparks(sp_pos, Vector2(facing, -0.35), Color(1.0, 0.86, 0.56), 6, effects)
	var tw := arc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", arc.scale * 1.18, 0.12)
	tw.tween_property(arc, "modulate:a", 0.0, 0.13)
	tw.chain().tween_callback(arc.queue_free)

func _trigger_blood_debt_weapon_finisher() -> void:
	rally_hp = maxf(0.0, rally_hp - 12.0)
	if _is_asura_trial_active():
		_gain_soul_flame(12.0)
	else:
		heal(10)
	var wid := String(current_weapon.get("id", "greatsword"))
	var ef := _get_effects_layer()
	CombatJuice.play_sfx("blood_pact", 0.06, -2.0)
	match wid:
		"greatsword":
			CombatJuice.trigger_shockwave(global_position, 0.04, 0.35)
			CombatJuice.shake(5.5, Vector2(facing, 0.5))
			if is_instance_valid(ef):
				CombatJuice.spawn_callout(global_position + Vector2(-34, -36), "✦ 血债超载 · 裂地斩！", Color(1.0, 0.34, 0.42), ef)
		"dual_blades":
			_dash_cd = 0.0
			_spawn_shadow_echo(global_position, Color(1.0, 0.36, 0.52, 0.85), true)
			if is_instance_valid(ef):
				CombatJuice.spawn_callout(global_position + Vector2(-34, -36), "✦ 血债超载 · 影瞬六连！", Color(1.0, 0.42, 0.62), ef)
		"reaper_scythe":
			heal(14)
			_gain_soul_flame(18.0)
			if is_instance_valid(ef):
				CombatJuice.spawn_callout(global_position + Vector2(-34, -36), "✦ 血债超载 · 死兆收割！", Color(0.86, 0.36, 1.0), ef)
		"kusarigama":
			for en_k in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(en_k) and en_k is Node2D:
					var k2d: Node2D = en_k
					if global_position.distance_to(k2d.global_position) <= 180.0 and en_k.has_method("take_posture_damage"):
						en_k.take_posture_damage(26.0)
			if is_instance_valid(ef):
				CombatJuice.spawn_callout(global_position + Vector2(-34, -36), "✦ 血债超载 · 血链绞杀！", Color(1.0, 0.56, 0.28), ef)
		"gunblade":
			_gain_soul_flame(24.0)
			CombatJuice.trigger_impact_frame(0.05)
			if is_instance_valid(ef):
				CombatJuice.spawn_callout(global_position + Vector2(-34, -36), "✦ 血债超载 · 烬火零式！", Color(1.0, 0.78, 0.26), ef)
		"shadow_lance":
			for en_l in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(en_l) and en_l is Node2D:
					var l2d: Node2D = en_l
					if global_position.distance_to(l2d.global_position) <= 150.0 and en_l.has_method("break_guard_on_clash"):
						en_l.break_guard_on_clash()
			CombatJuice.play_sfx("shield_break", 0.05, -2.0)
			if is_instance_valid(ef):
				CombatJuice.spawn_callout(global_position + Vector2(-34, -36), "✦ 血债超载 · 贯心血矛！", Color(0.42, 0.96, 1.0), ef)
		"abyssal_axe":
			_poise_timer = maxf(_poise_timer, 1.1)
			_pact_cd = maxf(0.0, _pact_cd - 1.5)
			for en_a in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(en_a) and en_a is Node2D and not (bool(en_a.get("_is_dead")) if ("_is_dead" in en_a) else false):
					if global_position.distance_to((en_a as Node2D).global_position) <= 128.0 and en_a.has_method("take_posture_damage"):
						en_a.take_posture_damage(18.0 * CombatEventBus.get_posture_mult(self))
			CombatJuice.trigger_shockwave(global_position, 0.048, 0.38)
			CombatJuice.shake(7.0, Vector2(facing, 0.5))
			if is_instance_valid(ef):
				CombatJuice.spawn_ring_wave(global_position, 12.0, 128.0, Color(1.0, 0.34, 0.24, 0.94), 0.28, ef, 4.5, 1.0)
				CombatJuice.spawn_callout(global_position + Vector2(-34, -36), "✦ 血债超载 · 噬渊断岳！", Color(1.0, 0.36, 0.26), ef)

func _deal_melee_box_damage(size: Vector2, damage: int, is_finisher_crit: bool, kb_force: float, is_finisher: bool, resonance_triggered: bool) -> int:
	var eff_size := Vector2(maxf(size.x, 58.0), maxf(size.y, 54.0)) if _is_upward_slash else size
	var center := global_position + (Vector2(facing * 14.0, -34.0) if _is_upward_slash else Vector2(facing * (size.x * 0.46), -2.0))
	var hit_rect := Rect2(center - eff_size * 0.5, eff_size).grow(12.0)
	var effects := _get_effects_layer()
	if _is_upward_slash:
		CombatJuice.spawn_slash_beam(global_position + Vector2(facing * 12.0, -30.0), -PI * 0.5 + facing * 0.25, 76.0, 16.0, current_weapon.get("color", Color(0.45, 0.92, 1.0)), 0.16, effects)
	var dmg_mult := _get_damage_mult()
	var crit_mult := _get_crit_mult()

	# 1. Parry ONLY parryable projectiles; cap heal/wave reward to once per swing
	var parried_this_swing := 0
	var hijacked_this_swing := false
	for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(proj) and hit_rect.has_point((proj as Node2D).global_position):
			if proj.has_method("parry_destroy"):
				var is_hijack := proj.is_in_group("hijacked_echo_proj")
				proj.parry_destroy(effects)
				if is_hijack and not hijacked_this_swing:
					hijacked_this_swing = true
					for b_node in get_tree().get_nodes_in_group("enemies"):
						if is_instance_valid(b_node) and b_node.has_method("take_posture_damage") and b_node.get("max_posture") != null:
							b_node.take_posture_damage(float(b_node.get("max_posture")) * 0.42)
							CombatJuice.spawn_callout((b_node as Node2D).global_position + Vector2(0, -36), "御剑破影! 魂韧重创!", Color(1.0, 0.86, 0.24), effects)
				CombatJuice.register_parry()
				parried_this_swing += 1
				if parried_this_swing == 1:
					if has_relic("mirror_brooch"):
						_gain_soul_flame(12.0)
						if not _is_asura_trial_active():
							heal(8)
					CombatJuice.play_sfx("parry_clang", 0.05, -1.0, true, -1.0, true)
					CombatJuice.duck_bgm(0.26)
					CombatJuice.trigger_screen_impact(0.006, 0.25, 0.18)
					CombatEventBus.projectile_parried.emit(self, proj)
					_on_xmas_parry_or_clash(proj.global_position, null, effects)
					CombatJuice.add_style_points("parry", 28.0)
					_gain_soul_flame(CombatEventBus.get_parry_soul_gain(self))
					if CombatEventBus.can_trigger("blade_parry_counter", self):
						if not _is_asura_trial_active():
							heal(8)
						var parry_wave_mult := dmg_mult / 0.45 if (SettingsManager.challenge_trial == "parry_master" and not CombatJuice.in_dojo_mode) else dmg_mult
						_spawn_sword_wave(int(round(36.0 * parry_wave_mult)))
						if CombatEventBus.can_trigger("crimson_judgement", self):
							var wave2_dmg := int(round(32.0 * parry_wave_mult))
							get_tree().create_timer(0.09, false).timeout.connect(func():
								if is_instance_valid(self) and is_inside_tree() and hp > 0 and not get_tree().paused and not CombatJuice.in_safe_room:
									_spawn_sword_wave(wave2_dmg)
							)
					if CombatEventBus.can_trigger("phantom_razor", self):
						_trigger_shadow_echoes("melee", int(round(32.0 * dmg_mult)), Vector2(56, 38), Color(1.0, 0.28, 0.42))

	# 2. Damage enemies using bounding-box intersection
	var hits := 0
	var triple_clashed := false
	var main_hit_ids: Dictionary = {}
	var axe_lv3_triggered := false
	var gs_lv4_triggered := false
	var hook_zipped := false
	var frenzy_crit := CombatEventBus.can_trigger("blood_frenzy", self) and rally_hp > 0.5
	var any_crit := false
	var last_hit_pos := global_position + Vector2(facing * 42.0, 0.0)
	for gbox in get_tree().get_nodes_in_group("xmas_gift_boxes"):
		if is_instance_valid(gbox) and gbox is Node2D and (gbox as Node2D).global_position.distance_to(center) <= maxf(size.x * 0.68, 52.0):
			if gbox.has_method("trigger_by_player"):
				gbox.trigger_by_player(float(facing))
	var absolution_triggered := false
	var metronome_consumed := false
	var swing_lance_crit := (_lance_crit_timer > 0.0)
	var swing_mirror_crit := _mirror_instant_crit
	for node in get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(node):
			continue
		var n2d := node as Node2D
		var hit_center: Vector2 = node.get_hit_center() if node.has_method("get_hit_center") else n2d.global_position
		var target_box := Rect2(hit_center - Vector2(16.0, 20.0), Vector2(32.0, 40.0))
		if hit_rect.intersects(target_box):
			main_hit_ids[node.get_instance_id()] = true
			var kb := Vector2(facing * kb_force, -95.0 if is_finisher_crit else -45.0)
			var debt_tax_crit := 0.15 if (_debt_bonus_timer > 0.0 and SettingsManager.has_heat_pact("blood_tax")) else 0.0
			var devour_crit := 0.20 if (_devour_fury_timer > 0.0 and CombatEventBus.can_trigger("devour_sovereign", self)) else 0.0
			var target_marked_or_broken := (bool(node.get("soul_marked")) if node.get("soul_marked") != null else false) or (bool(node.get("_soul_marked")) if node.get("_soul_marked") != null else false) or (node.has_method("is_staggered") and bool(node.is_staggered())) or (node.has_method("can_execute") and bool(node.can_execute()))
			var polaris_crit := 0.18 if (has_relic("xmas_polaris_badge") and not is_on_floor() and target_marked_or_broken) else 0.0
			var watch_crit := (0.20 if _watch_crit_timer > 0.0 else 0.0) + (1.0 if _xmas_gift_crit_timer > 0.0 else 0.0) + polaris_crit
			var lantern_crit := 0.0
			if (_is_upward_slash or not is_on_floor()) and has_relic("eclipse_lantern"):
				var is_marked := (bool(node.get("soul_marked")) if node.get("soul_marked") != null else false) or (bool(node.get("_soul_marked")) if node.get("_soul_marked") != null else false)
				var is_stag := node.has_method("is_staggered") and bool(node.is_staggered())
				var is_exec := node.has_method("can_execute") and bool(node.can_execute())
				if is_marked or is_stag or is_exec:
					lantern_crit = 0.18
			var rolled_crit := frenzy_crit or resonance_triggered or swing_lance_crit or swing_mirror_crit or (RunRng.combat().randf() < (float(current_weapon.get("crit_chance", 0.25)) + pawn_crit_chance_bonus + debt_tax_crit + devour_crit + watch_crit + lantern_crit))
			var final_is_crit := is_finisher_crit or rolled_crit
			var final_dmg := int(round(float(damage) * crit_mult)) if (rolled_crit and not is_finisher_crit) else damage
			var glass_crit_bonus := 0.35 if CombatJuice.has_endless_affix("glass_covenant") else 0.0
			if is_finisher_crit and (int(fallback_stacks["crit"]) > 0 or pawn_crit_mult_bonus > 0.001 or glass_crit_bonus > 0.0):
				var extra_crit := int(fallback_stacks["crit"]) * 0.20 + pawn_crit_mult_bonus + glass_crit_bonus
				final_dmg = int(round(float(damage) * (1.0 + extra_crit)))
			if _xmas_sleigh_bell_charged:
				_xmas_sleigh_bell_charged = false
				final_dmg += 22
				_gain_soul_flame(6.0)
				var ef_sb := _get_effects_layer()
				if is_instance_valid(ef_sb):
					CombatJuice.spawn_hit_sparks(hit_center, Vector2(facing, -0.4), Color(1.0, 0.88, 0.42), 10, ef_sb)
					CombatJuice.spawn_callout(hit_center + Vector2(-22, -30), "❄ 霜铃 +22", Color(1.0, 0.90, 0.44), ef_sb)
			if _is_upward_slash or not is_on_floor():
				var air_bonus := CombatEventBus.get_air_damage_mult(self) * (1.20 if _kusari_lv4_timer > 0.0 else 1.0)
				final_dmg = int(round(float(final_dmg) * air_bonus))
				if CombatEventBus.can_trigger("sky_reaper", self) and _sky_refresh_cd <= 0.0:
					_sky_refresh_cd = 0.60
					_jumps_left = max(_jumps_left, 1)
					_air_hang_left = max(_air_hang_left, 2)
			var count_as_debt := (_blood_debt > 0) or (_devour_fury_timer > 0.0 and CombatEventBus.can_trigger("duo_crimson_sovereign", self))
			var debt_mult := CombatEventBus.get_debt_blades_mult(count_as_debt, self)
			if debt_mult > 1.0:
				final_dmg = int(round(float(final_dmg) * debt_mult))
			if final_is_crit:
				var shatter_bonus := CombatEventBus.get_shatter_crit_bonus(node, self)
				if shatter_bonus > 0.0:
					final_dmg = int(round(float(final_dmg) * (1.0 + shatter_bonus)))
					if not absolution_triggered and CombatEventBus.can_trigger("absolution_cleave", self):
						absolution_triggered = true
						_pact_cd = maxf(0.0, _pact_cd - 1.2)
						if rally_hp > 0.5:
							_recover_rally(8.0)
						else:
							heal(6)
			# Offensive Melee Clash Parry when striking an enemy/Boss during its attack windup/swing!
			var clashed_this_hit := false
			var cid := node.get_instance_id()
			if node.has_method("is_melee_clashable") and bool(node.is_melee_clashable()) and float(_clash_lock_timers.get(cid, 0.0)) <= 0.0:
				clashed_this_hit = true
				_clash_lock_timers[cid] = 0.45
				var c_cfg := CombatEventBus.get_clash_config(self)
				var clash_dmg_mult := dmg_mult / 0.45 if (SettingsManager.challenge_trial == "parry_master" and not CombatJuice.in_dojo_mode) else dmg_mult
				final_is_crit = true
				var taunt_mult := 1.0
				if _taunt_clash_buff:
					_taunt_clash_buff = false
					taunt_mult = 1.35
					_gain_soul_flame(12.0)
					CombatJuice.spawn_callout(n2d.global_position + Vector2(-16, -48), "挑衅当票 · 破招+35%!", Color(1.0, 0.88, 0.34), effects)
				final_dmg = int(round(float(final_dmg) * float(c_cfg["dmg_mult"]) * taunt_mult))
				_invuln_timer = maxf(_invuln_timer, 0.38)
				_poise_timer = maxf(_poise_timer, 0.45)
				_gain_soul_flame(22.0 + (12.0 if has_relic("mirror_brooch") else 0.0))
				if has_relic("mirror_brooch") and not _is_asura_trial_active():
					heal(8)
				CombatJuice.register_parry()
				CombatJuice.hitstop(0.068, 0.03)
				CombatJuice.shake(7.2, Vector2(facing, -0.3))
				CombatJuice.trigger_shockwave(n2d.global_position, 0.034, 0.30)
				CombatJuice.trigger_impact_frame(0.045)
				var next_clash := _clash_chain_count + 1
				var is_crescendo := (next_clash % 3 == 0)
				var clash_pitch := pow(2.0, float(mini((next_clash - 1) % 3, 2)) / 12.0)
				CombatJuice.zoom_punch(0.05 + float(mini((next_clash - 1) % 3, 2)) * 0.025)
				CombatJuice.play_sfx("parry_clang", 0.03, -0.5 if is_crescendo else -1.5, false, clash_pitch, true)
				CombatJuice.spawn_ring_wave(n2d.global_position, 8.0, (112.0 if is_crescendo else 64.0) + float(mini(next_clash, 4)) * 8.0, Color(1.0, 0.96, 0.48, 0.98) if is_crescendo else Color(1.0, 0.90, 0.38, 0.98), 0.28 if is_crescendo else 0.24, effects, 5.2 if is_crescendo else 4.0, 1.0)
				CombatJuice.spawn_hit_sparks(n2d.global_position, Vector2(-facing, -0.5), Color(1.0, 0.94, 0.46), 28 if is_crescendo else 20, effects)
				if not is_crescendo:
					var clash_txt := ("✦ 连环拼刀 ×%d · CLASH!" % next_clash) if next_clash >= 2 else "剑刃拼刀 · CLASH!"
					CombatJuice.spawn_callout(n2d.global_position + Vector2(0, -32), clash_txt, Color(1.0, 0.90, 0.36), effects)
				else:
					CombatJuice.shake(10.0, Vector2(facing, -0.4))
					CombatJuice.duck_bgm(0.30)
					CombatJuice.add_style_points("clash_crescendo", 35.0)
					if node.has_method("take_posture_damage"):
						node.take_posture_damage(maxf(45.0, float(c_cfg["posture_dmg"]) * 1.35))
					var cres_dmg := int(round(56.0 * clash_dmg_mult))
					for other_c in get_tree().get_nodes_in_group("damageable"):
						if other_c != node and is_instance_valid(other_c) and (other_c as Node2D).global_position.distance_to(n2d.global_position) <= 110.0:
							var push_c := 1.0 if (other_c as Node2D).global_position.x >= n2d.global_position.x else -1.0
							other_c.take_damage(cres_dmg, Vector2(push_c * 210.0, -110.0), true)
							if is_instance_valid(other_c) and other_c.has_method("take_posture_damage"):
								other_c.take_posture_damage(28.0 * CombatEventBus.get_posture_mult(self))
				if node.has_method("break_guard_on_clash"):
					node.break_guard_on_clash()
				if node.has_method("take_posture_damage"):
					node.take_posture_damage(float(c_cfg["posture_dmg"]))
				if bool(c_cfg["reset_dash"]) or CombatJuice.has_endless_affix("mirror_frenzy"):
					_dash_cd = 0.0
				if CombatJuice.has_endless_affix("mirror_frenzy"):
					_gain_soul_flame(15.0)
				if CombatJuice.mirror_gambit_active:
					CombatJuice.bonus_souls += 10
					CombatJuice.spawn_callout(global_position + Vector2(-12, -38), "+10魂", Color(0.84, 0.56, 1.0), effects)
				if bool(c_cfg["fire_wave"]):
					_spawn_sword_wave(int(round(38.0 * clash_dmg_mult)))
				if bool(c_cfg["asura_burst"]):
					if not _is_iron_discipline_active():
						_pact_active_timer = maxf(_pact_active_timer, 1.4)
					CombatJuice.spawn_ring_wave(global_position, 10.0, 96.0, Color(1.0, 0.26, 0.42, 0.95), 0.28, effects, 4.2, 1.0)
					var asura_dmg := int(round(42.0 * clash_dmg_mult))
					for other in get_tree().get_nodes_in_group("damageable"):
						if other != node and is_instance_valid(other) and (other as Node2D).global_position.distance_to(global_position) <= 96.0:
							var push_a := 1.0 if (other as Node2D).global_position.x >= global_position.x else -1.0
							other.take_damage(asura_dmg, Vector2(push_a * 165.0, -95.0), true)
							if is_instance_valid(other) and other.has_method("take_posture_damage"):
								other.take_posture_damage(24.0 * CombatEventBus.get_posture_mult(self))
				CombatEventBus.melee_clashed.emit(self, node, n2d.global_position)
				_on_xmas_parry_or_clash(n2d.global_position, node, effects)
				CombatJuice.add_style_points("clash", 32.0)
				_clash_chain_count += 1
				_clash_chain_timer = 4.5
				if _clash_chain_count >= 3:
					triple_clashed = true
					CombatJuice.unlock_achievement("triple_crescendo")
					_clash_chain_count = 0
					_clash_chain_timer = 0.0
					_mirror_instant_crit = true
					_gain_soul_flame(35.0)
					CombatJuice.play_sfx("execute_boom", 0.04, 0.0, true, -1.0, true)
					CombatJuice.trigger_shockwave(global_position, 0.045, 0.45)
					CombatJuice.cancel_hitstop()
					CombatJuice.hitstop(1.35, 0.22)
					var ef_clash := _get_effects_layer()
					if is_instance_valid(ef_clash):
						CombatJuice.spawn_callout(global_position + Vector2(-58, -42), "★ 三连斩渊 · 镜渊刹那时停！", Color(1.0, 0.94, 0.45), ef_clash)
					if CombatEventBus.can_trigger("domino_judgement", self):
						_trigger_domino_clash_execute(ef_clash)
				if CombatEventBus.can_trigger("phantom_razor", self):
					_trigger_shadow_echoes("melee", int(round(32.0 * dmg_mult)), Vector2(56, 38), Color(0.45, 0.96, 1.0))
			if not is_instance_valid(node) or (("_is_dead" in node) and bool(node.get("_is_dead"))):
				continue
			if not clashed_this_hit and ((is_finisher and bool(current_weapon.get("pierce_armor", false))) or (resonance_triggered and CombatEventBus.can_trigger("duo_lance_tempest", self))) and node.has_method("break_guard_on_clash"):
				node.break_guard_on_clash()
			if _metronome_charged and not metronome_consumed:
				metronome_consumed = true
				_metronome_charged = false
				var metro_dmg := int(round(24.0 * dmg_mult))
				final_dmg += metro_dmg
				_gain_soul_flame(6.0)
				if is_instance_valid(effects):
					CombatJuice.spawn_hit_sparks(n2d.global_position, Vector2(facing, -0.35), Color(0.92, 0.76, 0.56), 12, effects)
					CombatJuice.spawn_callout(n2d.global_position + Vector2(0.0, -24.0), "✦ 节拍 +%d" % metro_dmg, Color(0.94, 0.80, 0.58), effects)
			var was_enemy := node.is_in_group("enemies")
			var was_boss := node.is_in_group("bosses")
			var target_pos := n2d.global_position
			var was_marked_or_stag := (bool(node.get("soul_marked")) if node.get("soul_marked") != null else false) or (bool(node.get("_soul_marked")) if node.get("_soul_marked") != null else false) or (node.has_method("is_staggered") and bool(node.is_staggered()))
			node.take_damage(final_dmg, kb, final_is_crit)
			CombatEventBus.attack_landed.emit(self, node, final_dmg, final_is_crit, _is_upward_slash or not is_on_floor())
			CombatJuice.add_style_points("air" if (_is_upward_slash or not is_on_floor()) else "melee", 14.0 if final_is_crit else 9.0)
			var m_lvl := CombatJuice.get_weapon_mastery_level(weapon_id)
			var target_alive := is_instance_valid(node) and not (bool(node.get("_is_dead")) if ("_is_dead" in node) else false)
			if m_lvl >= 3 and was_enemy:
				if weapon_id == "dual_blades":
					soul_flame = minf(100.0, soul_flame + 2.0)
				elif weapon_id == "reaper_scythe" and final_is_crit:
					if _is_asura_trial_active():
						_gain_soul_flame(6.0)
					else:
						_recover_rally(4.0)
				elif weapon_id == "kusarigama" and is_finisher and target_alive and not was_boss and node.has_method("apply_soul_mark"):
					node.apply_soul_mark()
				elif weapon_id == "abyssal_axe" and not axe_lv3_triggered and (float(hp) < float(max_hp) * 0.60 or rally_hp > 0.5 or _is_asura_trial_active()):
					axe_lv3_triggered = true
					if _is_asura_trial_active() or _is_iron_discipline_active():
						_gain_soul_flame(4.0)
					elif rally_hp > 0.5:
						_recover_rally(5.0)
					else:
						rally_hp = minf(float(max_hp - hp), rally_hp + 5.0)
						_extend_rally_hold(2.6)
			if m_lvl >= 4 and was_enemy:
				if weapon_id == "greatsword" and is_finisher and final_is_crit and not gs_lv4_triggered:
					gs_lv4_triggered = true
					var gs_dmg := int(round(28.0 * dmg_mult))
					if is_instance_valid(effects):
						CombatJuice.spawn_ring_wave(target_pos, 8.0, 115.0, Color(1.0, 0.80, 0.30, 0.94), 0.24, effects, 4.0, 1.0)
					for other_g in get_tree().get_nodes_in_group("damageable"):
						if _is_target_alive(other_g) and (other_g as Node2D).global_position.distance_to(target_pos) <= 115.0:
							other_g.take_damage(gs_dmg, Vector2(facing * 120.0, -70.0), true)
							if _is_target_alive(other_g) and other_g.has_method("take_posture_damage"):
								other_g.take_posture_damage(16.0 * CombatEventBus.get_posture_mult(self))
				elif weapon_id == "dual_blades" and final_is_crit:
					_dash_cd = maxf(0.0, _dash_cd - 0.15)
					_switch_cd = maxf(0.0, _switch_cd - 0.15)
					_switch_strike_cd = maxf(0.0, _switch_strike_cd - 0.15)
				elif weapon_id == "reaper_scythe" and is_finisher:
					if was_marked_or_stag:
						if _is_asura_trial_active():
							_gain_soul_flame(12.0)
						else:
							heal(6)
				elif weapon_id == "shadow_lance" and swing_lance_crit:
					_gain_soul_flame(8.0)
					if target_alive and node.has_method("take_posture_damage"):
						node.take_posture_damage(18.0 * CombatEventBus.get_posture_mult(self))
			var hook_alive := is_instance_valid(node) and not (bool(node.get("_is_dead")) if ("_is_dead" in node) else false)
			if is_finisher and hook_alive and bool(current_weapon.get("hook_pull", false)) and node.is_in_group("enemies"):
				CombatJuice.spawn_blink_line(global_position, n2d.global_position, Color(0.32, 0.96, 0.72, 0.95), 5.0, 0.22, effects)
				if node.has_method("get_posture_ratio") or n2d.global_position.y < global_position.y - 26.0:
					if not hook_zipped:
						hook_zipped = true
						global_position = Vector2(clampf(n2d.global_position.x - facing * 24.0, 34.0, CombatJuice.arena_right_x - 34.0), clampf(n2d.global_position.y, 68.0, 302.0))
						velocity.y = -110.0
						_jumps_left = maxi(_jumps_left, 1)
						_air_hang_left = maxi(_air_hang_left, 2)
						if m_lvl >= 4:
							_kusari_lv4_timer = maxf(_kusari_lv4_timer, 1.5)
						CombatJuice.spawn_callout(global_position + Vector2(0, -24), "飞索追空!", Color(0.32, 0.96, 0.72), effects)
				else:
					var target_x := clampf(global_position.x + facing * 32.0, 36.0, CombatJuice.arena_right_x - 36.0)
					if n2d is CharacterBody2D:
						(n2d as CharacterBody2D).move_and_collide(Vector2(target_x - n2d.global_position.x, -4.0))
						(n2d as CharacterBody2D).velocity = Vector2(-facing * 90.0, -70.0)
					else:
						n2d.global_position.x = target_x
					CombatJuice.spawn_callout(n2d.global_position + Vector2(0, -22), "锁魂拖拽!", Color(0.32, 0.96, 0.72), effects)
			if is_instance_valid(node) and node.has_method("take_posture_damage"):
				var p_mult := CombatEventBus.get_posture_mult(self) * float(current_weapon.get("posture_mult", 1.0))
				if weapon_id == "greatsword" and is_finisher and m_lvl >= 3:
					p_mult *= 1.25
				if weapon_id == "abyssal_axe" and m_lvl >= 3 and (float(hp) < float(max_hp) * 0.60 or rally_hp > 0.5 or _is_asura_trial_active()):
					p_mult *= 1.12
				if resonance_triggered and CombatEventBus.can_trigger("duo_lance_tempest", self):
					p_mult *= 2.0
				node.take_posture_damage((18.0 if is_finisher_crit else 8.0) * p_mult)
			_hit_cancel_window = 0.18
			last_hit_pos = n2d.global_position
			if debt_mult > 1.0 and _debt_blade_cd <= 0.0:
				_debt_blade_cd = 0.25
				var ring_dmg := int(round(22.0 * _get_damage_mult()))
				CombatJuice.spawn_ring_wave(n2d.global_position, 6.0, 52.0, Color(1.0, 0.22, 0.38, 0.92), 0.18, effects, 3.0, 1.0)
				for other_d in get_tree().get_nodes_in_group("enemies"):
					if is_instance_valid(other_d) and other_d != node and (other_d as Node2D).global_position.distance_to(n2d.global_position) <= 52.0:
						other_d.take_damage(ring_dmg, Vector2(facing * 80.0, -35.0), false)
			if final_is_crit:
				any_crit = true
			hits += 1

	if hits > 0:
		if swing_lance_crit:
			_lance_crit_timer = 0.0
		if swing_mirror_crit and not triple_clashed:
			_mirror_instant_crit = false
		var ls_per_hit := int(current_weapon.get("lifesteal", 0))
		var ls_cap := int(current_weapon.get("lifesteal_cap", 0))
		var total_ls := 0
		if ls_per_hit > 0:
			total_ls = hits * ls_per_hit
		elif is_finisher and int(current_weapon.get("finisher_lifesteal", 0)) > 0:
			total_ls = int(current_weapon.get("finisher_lifesteal", 0))
		if ls_cap > 0:
			total_ls = mini(total_ls, ls_cap)
		if total_ls > 0:
			heal(total_ls)

		_gain_soul_flame(hits * (12.0 if is_finisher_crit else 7.0))
		if is_finisher_crit and _pact_active_timer > 0.0 and CombatEventBus.can_trigger("blood_legion", self):
			var behind_x := clampf(last_hit_pos.x + facing * 28.0, 32.0, CombatJuice.arena_right_x - 32.0)
			_spawn_shadow_echo(Vector2(behind_x, last_hit_pos.y), Color(1.0, 0.25, 0.42, 0.85), true)
		if _devour_fury_timer > 0.0 and CombatEventBus.can_trigger("devour_sovereign", self):
			if _is_asura_trial_active():
				_gain_soul_flame(6.0)
			else:
				heal(4)
		if resonance_triggered and CombatEventBus.can_trigger("duo_lance_tempest", self):
			_fire_duo_lance_tempest(effects)
		if is_finisher and rally_hp >= 16.0:
			_trigger_blood_debt_weapon_finisher()
		var rally_weapon_mult := float(current_weapon.get("rally_mult", 1.0))
		_recover_rally(hits * (10.0 if is_finisher_crit else 6.0) * rally_weapon_mult)
		if _dual_harmony_timer > 0.0 and _harmony_echo_cd <= 0.0:
			_harmony_echo_cd = 0.28
			_spawn_shadow_echo(global_position, Color(1.0, 0.82, 0.36, 0.82), true)
		if forge_prism_stacks > 0 and RunRng.combat().randf() < minf(0.70, float(forge_prism_stacks) * 0.35):
			_spawn_sword_wave(maxi(18, int(round(26.0 * _get_damage_mult()))))

		var hs_light := float(current_weapon.get("hitstop_light", 0.036))
		var hs_heavy := float(current_weapon.get("hitstop_heavy", 0.064))
		if is_finisher_crit or resonance_triggered:
			if not triple_clashed:
				CombatJuice.hitstop(hs_heavy, 0.03)
			CombatJuice.shake(6.0, Vector2(facing, 0.15))
			CombatJuice.zoom_punch(0.036)
			CombatJuice.play_sfx("crit_impact", 0.07, -3.5)
			CombatJuice.trigger_screen_impact(0.0045, 0.0, 0.14)
		elif frenzy_crit:
			if not triple_clashed:
				CombatJuice.hitstop(minf(0.040, hs_light * 1.2), 0.045)
			CombatJuice.shake(4.4, Vector2(facing, 0.05))
			CombatJuice.play_sfx("crit_impact", 0.07, -3.8)
		else:
			if not triple_clashed:
				CombatJuice.hitstop(hs_light, 0.05)
			CombatJuice.shake(3.4 if not any_crit else 4.2, Vector2(facing, 0.0))
			CombatJuice.play_sfx("crit_impact" if any_crit else "hit_impact", 0.07, -3.8 if any_crit else -5.0)
	if is_finisher and bool(current_weapon.get("cinder_cannon", false)) and soul_flame >= (25.0 if CombatJuice.get_weapon_mastery_level("gunblade") >= 3 else 35.0):
		var gb_cost := 25.0 if CombatJuice.get_weapon_mastery_level("gunblade") >= 3 else 35.0
		soul_flame = maxf(0.0, soul_flame - gb_cost)
		var rally_nuke := 0
		if hits > 0 and rally_hp > 1.0:
			rally_nuke = int(round(rally_hp * 1.6))
			rally_hp = 0.0
			_check_pact_completion(effects)
			CombatJuice.spawn_callout(global_position + Vector2(0, -30), "虚血核爆 +%d!" % rally_nuke, Color(1.0, 0.52, 0.22), effects)
		var cannon_dmg := int(round((42.0 + float(rally_nuke)) * _get_damage_mult()))
		_spawn_sword_wave(cannon_dmg)
		CombatJuice.trigger_shockwave(global_position + Vector2(facing * 24.0, 0.0), 0.032, 0.28)
		CombatJuice.shake(6.8, Vector2(-facing, 0.1))
		if CombatJuice.get_weapon_mastery_level("gunblade") >= 4:
			_skill1_cd = maxf(0.0, _skill1_cd - 0.8)
			_skill2_cd = maxf(0.0, _skill2_cd - 0.8)
		CombatJuice.play_sfx("execute_boom", 0.08, -2.0)
		_emit_stats()
	if is_finisher and bool(current_weapon.get("axe_quake", false)) and (hits > 0 or is_on_floor()):
		var axe_lv4 := CombatJuice.get_weapon_mastery_level("abyssal_axe") >= 4
		var quake_rad := 145.0 if axe_lv4 else 105.0
		var quake_pos := Vector2(clampf(global_position.x + facing * 42.0, 28.0, CombatJuice.arena_right_x - 28.0), global_position.y + 8.0)
		var quake_dmg := int(round((32.0 if axe_lv4 else 24.0) * dmg_mult))
		var quake_posture := (20.0 if axe_lv4 else 14.0) * CombatEventBus.get_posture_mult(self)
		if is_instance_valid(effects):
			if is_on_floor():
				CombatJuice.spawn_ground_pillar(quake_pos, 72.0 if axe_lv4 else 56.0, 28.0 if axe_lv4 else 22.0, Color(1.0, 0.34, 0.24, 0.92), 0.26, effects)
			CombatJuice.spawn_ring_wave(quake_pos, 10.0, quake_rad, Color(1.0, 0.36, 0.26, 0.92), 0.26, effects, 4.5, 1.0)
		CombatJuice.trigger_shockwave(quake_pos, 0.036, 0.30)
		CombatJuice.shake(7.2 if axe_lv4 else 5.8, Vector2(facing, 0.45))
		CombatJuice.play_sfx("sub_thump", 0.05, -3.5)
		var quake_hits := 0
		for q_node in get_tree().get_nodes_in_group("damageable"):
			if not is_instance_valid(q_node) or main_hit_ids.has(q_node.get_instance_id()):
				continue
			if ("_is_dead" in q_node) and bool(q_node.get("_is_dead")):
				continue
			var q2d := q_node as Node2D
			if q2d.global_position.distance_to(quake_pos) <= quake_rad:
				var q_was_enemy := q_node.is_in_group("enemies")
				var push_q := 1.0 if q2d.global_position.x >= quake_pos.x else -1.0
				q_node.take_damage(quake_dmg, Vector2(push_q * 135.0, -85.0), axe_lv4)
				if q_was_enemy:
					quake_hits += 1
					CombatEventBus.attack_landed.emit(self, q_node, quake_dmg, axe_lv4, not is_on_floor())
					CombatJuice.add_style_points("melee", 8.0)
					if is_instance_valid(effects):
						CombatJuice.spawn_hit_sparks(q2d.global_position, Vector2(push_q, -0.35), Color(1.0, 0.36, 0.26), 6, effects)
				if is_instance_valid(q_node) and q_node.has_method("take_posture_damage"):
					q_node.take_posture_damage(quake_posture)
		if quake_hits > 0 and hits == 0:
			CombatJuice.play_sfx("hit_impact", 0.07, -4.5)
		if axe_lv4 and (hits > 0 or quake_hits > 0):
			_pact_cd = maxf(0.0, _pact_cd - 1.0)
			_gain_soul_flame(10.0)
		_emit_stats()
	return hits

func _fire_duo_lance_tempest(effects: Node) -> void:
	var lance_center := global_position + Vector2(facing * 72.0, -6.0)
	if is_instance_valid(effects):
		CombatJuice.spawn_slash_beam(lance_center, 0.24 * facing, 145.0, 14.0, Color(0.66, 0.84, 1.0, 0.96), 0.22, effects)
		CombatJuice.spawn_slash_beam(lance_center, -0.24 * facing, 145.0, 14.0, Color(0.45, 0.96, 1.0, 0.96), 0.22, effects)
	var lance_rect := Rect2(lance_center - Vector2(72.5, 28.0), Vector2(145.0, 56.0))
	var lance_dmg := int(round(46.0 * _get_damage_mult()))
	var lance_posture := 56.0 * CombatEventBus.get_posture_mult(self)
	for ln in get_tree().get_nodes_in_group("damageable"):
		if _is_target_alive(ln) and lance_rect.has_point((ln as Node2D).global_position):
			if ln.has_method("break_guard_on_clash"):
				ln.break_guard_on_clash()
			ln.take_damage(lance_dmg, Vector2(facing * 160.0, -70.0), true)
			if _is_target_alive(ln) and ln.has_method("take_posture_damage"):
				ln.take_posture_damage(lance_posture)

# U Key: 斩魂处决 (Soul Execution) if a marked/low-HP enemy is nearby, else 裂空剑气!
func _find_execute_target() -> Node:
	var best: Node = null
	var best_dist := 155.0
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		if node.has_method("can_execute") and node.can_execute():
			var d: float = global_position.distance_to((node as Node2D).global_position)
			if d < best_dist:
				best_dist = d
				best = node
	return best

func _cast_execute_or_lunge() -> void:
	var target := _find_execute_target()
	if is_instance_valid(target):
		_perform_soul_execute(target)
	else:
		var s1_dir := Input.get_axis("move_left", "move_right")
		if s1_dir != 0.0:
			facing = 1 if s1_dir > 0.0 else -1
		_skill1_cd = SKILL1_COOLDOWN * _get_cd_mult()
		_enter_state(ActionState.ATTACK)
		_combo_step = (current_weapon["steps"] as Array).size()
		_attack_dur = 0.20
		_attack_timer = 0.20
		_lunge_hold_timer = 0.05
		velocity.x = -facing * 60.0
		var effects := _get_effects_layer()
		var w_col: Color = current_weapon.get("color", Color(1.0, 0.38, 0.52))
		var cast_pos := global_position + Vector2(facing * 18.0, -2.0)
		var w_dmg := int(round(40.0 * _get_damage_mult()))
		_spawn_sword_wave(w_dmg)
		_trigger_shadow_echoes("wave", w_dmg, Vector2(64, 44), w_col)
		CombatJuice.spawn_slash_beam(cast_pos, 0.0 if facing > 0 else PI, 78.0, 18.0, w_col, 0.18, effects)
		CombatJuice.spawn_ring_wave(cast_pos, 6.0, 38.0, w_col, 0.20, effects, 3.0, 1.0)
		CombatJuice.spawn_flash_light(cast_pos, w_col, 1.6, 1.4, 0.22, effects)
		CombatJuice.spawn_hit_sparks(cast_pos, Vector2(facing, -0.15), w_col, 14, effects)
		CombatJuice.play_sfx("skill_wave", 0.06, -2.0)
		CombatJuice.shake(4.5, Vector2(facing, 0))

func _perform_soul_execute(target: Node) -> void:
	_skill1_cd = 0.35 * _get_cd_mult()
	_invuln_timer = max(_invuln_timer, 0.42)
	_dash_invuln_active = false
	var effects := _get_effects_layer()
	var old_pos := global_position
	var target_pos: Vector2 = (target as Node2D).global_position

	CombatJuice.spawn_afterimage(sprite, effects, Color(1.0, 0.25, 0.38, 0.85))
	facing = 1 if target_pos.x >= old_pos.x else -1
	var dest_x := clampf(target_pos.x - facing * 18.0, 34.0, CombatJuice.arena_right_x - 34.0)
	var dest_y := clampf(target_pos.y, 70.0, 304.0)
	global_position = Vector2(dest_x, dest_y)
	velocity = Vector2(facing * 110.0, -50.0)
	if not is_on_floor():
		_jumps_left = maxi(_jumps_left, 1)
		_air_hang_left = maxi(_air_hang_left, 2)
	_enter_state(ActionState.ATTACK)
	_combo_step = (current_weapon["steps"] as Array).size()
	_attack_dur = 0.22
	_attack_timer = 0.22
	_lunge_hold_timer = 0.05

	# Katana-Zero-grade Execution audiovisual impact: BGM duck + RGB aberration + brief desat!
	CombatJuice.duck_bgm(0.40)
	CombatJuice.trigger_screen_impact(0.011, 0.65, 0.26)
	CombatJuice.trigger_shockwave(target_pos, 0.036, 0.34)
	CombatJuice.zoom_punch(0.085)
	CombatJuice.hitstop(0.11, 0.025)
	CombatJuice.shake(7.8, Vector2(facing, 0.2))
	CombatJuice.trigger_impact_frame(0.050)
	CombatJuice.play_sfx("execute_boom", 0.04, 0.0, false, -1.0, true)
	CombatJuice.spawn_callout(target_pos, "斩魂处决!", Color(1.0, 0.82, 0.22), effects)
	CombatJuice.spawn_blink_line(old_pos, target_pos, Color(1.0, 0.28, 0.42, 0.95), 9.0, 0.26, effects)
	CombatJuice.spawn_slash_beam(target_pos, 0.68, 138.0, 22.0, Color(1.0, 0.26, 0.40, 0.98), 0.24, effects)
	CombatJuice.spawn_slash_beam(target_pos, -0.68, 138.0, 22.0, Color(1.0, 0.84, 0.28, 0.98), 0.24, effects)
	CombatJuice.spawn_ring_wave(target_pos, 8.0, 88.0, Color(1.0, 0.45, 0.32, 0.95), 0.28, effects, 4.2, 1.0)
	CombatJuice.spawn_flash_light(target_pos, Color(1.0, 0.38, 0.45), 2.3, 2.0, 0.30, effects)
	CombatJuice.spawn_hit_sparks(target_pos, Vector2.UP, Color(1.0, 0.78, 0.30), 22, effects)
	_spawn_slash_arc(3)

	var is_boss_devour := target.is_in_group("bosses") and target.has_method("is_staggered") and bool(target.is_staggered())
	var is_elite_target := bool(target.get("is_elite")) if ("is_elite" in target) else false
	CombatJuice.register_execute()
	CombatJuice.add_style_points("execute", 38.0)
	_clear_blood_debt(effects)
	if target.has_method("execute_kill"):
		target.execute_kill(effects)
	var chain_kills := 1
	var prev_pos := target_pos
	var chain_limit := 6 if CombatJuice.has_endless_affix("domino_reaper") else 4
	var chain_rad := 260.0 * (1.35 if CombatJuice.has_endless_affix("volatile_souls") else 1.0)
	var executed_ids: Dictionary = {target.get_instance_id(): true}
	while chain_kills < chain_limit:
		var next_en: Node = null
		var best_cd := chain_rad
		for extra_en in get_tree().get_nodes_in_group("enemies"):
			if not _is_target_alive(extra_en) or executed_ids.has(extra_en.get_instance_id()):
				continue
			if extra_en.has_method("can_execute") and bool(extra_en.can_execute()):
				var d_en := prev_pos.distance_to((extra_en as Node2D).global_position)
				if d_en <= best_cd:
					best_cd = d_en
					next_en = extra_en
		if not is_instance_valid(next_en):
			break
		executed_ids[next_en.get_instance_id()] = true
		var ep: Vector2 = (next_en as Node2D).global_position
		chain_kills += 1
		if next_en.is_in_group("bosses") and next_en.has_method("is_staggered") and bool(next_en.is_staggered()):
			is_boss_devour = true
		if ("is_elite" in next_en) and bool(next_en.get("is_elite")):
			is_elite_target = true
		if absf(ep.x - prev_pos.x) > 2.0:
			facing = 1 if ep.x >= prev_pos.x else -1
		global_position = Vector2(clampf(ep.x - facing * 16.0, 34.0, CombatJuice.arena_right_x - 34.0), clampf(ep.y, 70.0, 304.0))
		CombatJuice.spawn_blink_line(prev_pos, ep, Color(1.0, 0.86, 0.32, 0.98), 8.0, 0.30, effects)
		CombatJuice.spawn_slash_beam(ep, -0.55, 132.0, 20.0, Color(1.0, 0.84, 0.28, 0.98), 0.24, effects)
		CombatJuice.register_execute()
		if next_en.has_method("execute_kill"):
			next_en.execute_kill(effects)
		CombatEventBus.enemy_executed.emit(self, next_en, ep)
		prev_pos = ep
	if chain_kills >= 2:
		CombatJuice.run_exec_chain_count += 1
		CombatJuice.add_style_points("execute", 18.0 * float(chain_kills - 1))
		_gain_soul_flame(40.0)
		CombatJuice.play_sfx("debt_clear", 0.04, -1.0)
		CombatJuice.spawn_callout(prev_pos + Vector2(-42, -32), "✦ 黑闪处决链 ×%d！+40 魂焰" % chain_kills, Color(1.0, 0.90, 0.36), effects)
		if CombatEventBus.can_trigger("domino_judgement", self):
			var cd_cut := float(chain_kills - 1) * 1.0
			_skill1_cd = maxf(0.0, _skill1_cd - cd_cut)
			_skill2_cd = maxf(0.0, _skill2_cd - cd_cut)
			_pact_cd = maxf(0.0, _pact_cd - cd_cut)
			_air_slam_cd = maxf(0.0, _air_slam_cd - cd_cut)
			_mirror_instant_crit = true
		if chain_kills >= 3 and not is_boss_devour:
			var hud_n := get_tree().get_first_node_in_group("hud_layer")
			if not is_instance_valid(hud_n):
				hud_n = get_tree().root.get_node_or_null("Main/HUD")
			CombatJuice.trigger_finisher_cutin(hud_n, Color(1.0, 0.84, 0.30))

	_dash_cd = 0.0
	if not is_boss_devour:
		_exec_domino_timer = 0.70 if CombatJuice.has_endless_affix("domino_reaper") else 0.45
	if has_relic("bone_rosary"):
		_gain_soul_flame(14.0)
		_skill1_cd *= 0.75
		_skill2_cd *= 0.75
		_pact_cd *= 0.75
		_air_slam_cd *= 0.75
	if is_boss_devour:
		_devour_fury_timer = 13.0 if CombatEventBus.can_trigger("devour_sovereign", self) else 8.0
		if SettingsManager.has_heat_pact("boss_enrage"):
			CombatJuice.bonus_souls += 15
		_recover_rally(rally_hp + 24.0 + CombatJuice.altar_exec_lvl * 6.0)
		heal(18 + CombatJuice.altar_exec_lvl * 4)
		_gain_soul_flame(45.0)
		var hud_b := get_tree().get_first_node_in_group("hud_layer")
		if not is_instance_valid(hud_b):
			hud_b = get_tree().root.get_node_or_null("Main/HUD")
		CombatJuice.trigger_finisher_cutin(hud_b, Color(0.38, 0.96, 1.0))
		CombatJuice.trigger_shockwave(target_pos, 0.048, 0.42)
		if is_instance_valid(effects):
			CombatJuice.spawn_ring_wave(target_pos, 10.0, 118.0, Color(0.42, 0.96, 1.0, 0.96), 0.34, effects, 5.2, 1.0)
			CombatJuice.spawn_callout(target_pos + Vector2(0.0, -22.0), "✦ 破韧吞噬 · 狂潮觉醒! +30%攻/+18%速", Color(0.45, 0.98, 1.0), effects)
	else:
		if is_elite_target and CombatEventBus.can_trigger("devour_sovereign", self):
			_devour_fury_timer = maxf(_devour_fury_timer, 6.0)
			if is_instance_valid(effects):
				CombatJuice.spawn_callout(target_pos + Vector2(0.0, -22.0), "✦ 吞噬精英 · 小狂潮!", Color(0.45, 0.98, 1.0), effects)
		_recover_rally(24.0 + CombatJuice.altar_exec_lvl * 6.0)
		heal(8 + CombatJuice.altar_exec_lvl * 4 + (6 if _is_iron_discipline_active() else 0))
		_gain_soul_flame(22.0 + (15.0 if _is_iron_discipline_active() else 0.0))

	if has_relic("obsidian_fang"):
		_obsidian_fang_timer = maxf(_obsidian_fang_timer, 5.0)
	if CombatJuice.mirror_gambit_active:
		CombatJuice.bonus_souls += 10
		if is_instance_valid(effects):
			CombatJuice.spawn_callout(target_pos + Vector2(-12, -36), "+10魂", Color(0.84, 0.56, 1.0), effects)
	CombatEventBus.enemy_executed.emit(self, target, target_pos)
	_on_xmas_execute(target_pos, effects)
	_trigger_duo_immortal_eclipse(prev_pos)
	var chain_cfg := CombatEventBus.get_chain_execute_config(self)
	if bool(chain_cfg["enabled"]):
		_skill2_cd = 0.0
		var wave_rad := float(chain_cfg["radius"])
		if bool(chain_cfg["bonus_tempest"]):
			_gain_soul_flame(35.0)
			CombatJuice.trigger_shockwave(prev_pos, 0.036, 0.34)
		var shock_dmg := int(round((72.0 if bool(chain_cfg["bonus_tempest"]) else 55.0) * _get_damage_mult()))
		CombatJuice.spawn_ring_wave(prev_pos, 14.0, wave_rad, Color(0.85, 0.35, 1.0, 0.98), 0.34, effects, 5.0, 1.0)
		CombatJuice.spawn_flash_light(prev_pos, Color(0.85, 0.35, 1.0), 2.4, 2.4, 0.34, effects)
		CombatJuice.spawn_hit_sparks(prev_pos, Vector2.UP, Color(0.85, 0.35, 1.0), 28, effects)
		for other in get_tree().get_nodes_in_group("damageable"):
			if is_instance_valid(other) and other != target:
				if (other as Node2D).global_position.distance_to(prev_pos) <= wave_rad:
					var push_dir: Vector2 = ((other as Node2D).global_position - prev_pos).normalized()
					other.take_damage(shock_dmg, Vector2(push_dir.x * 200.0, -110.0), true)
					if bool(chain_cfg["bonus_tempest"]) and other.has_method("take_posture_damage"):
						other.take_posture_damage(24.0 * CombatEventBus.get_posture_mult(self))

func _spawn_sword_wave(dmg: int, from_overflow: bool = false) -> void:
	var wave := Node2D.new()
	wave.set_script(SWORD_WAVE_SCRIPT)
	wave.global_position = global_position + Vector2(facing * 22.0, -2.0)
	wave.set("direction", facing)
	wave.set("damage", dmg)
	wave.set("wave_color", current_weapon.get("color", Color(1.0, 0.34, 0.48, 0.95)))
	var w_eff := _get_effects_layer()
	if is_instance_valid(w_eff):
		w_eff.add_child(wave)
	else:
		wave.queue_free()
	if not from_overflow:
		_try_duo_abyss_overflow()

func _trigger_domino_clash_execute(ef_layer: Node) -> void:
	var best_mob: Node = null
	var best_d := 220.0
	for mob in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(mob) or not (mob is Node2D) or mob.is_in_group("bosses"):
			continue
		if mob.is_queued_for_deletion() or (("_is_dead" in mob) and bool(mob.get("_is_dead"))):
			continue
		var d := (mob as Node2D).global_position.distance_to(global_position)
		if d <= best_d:
			best_d = d
			best_mob = mob
	if not is_instance_valid(best_mob):
		return
	var mp := (best_mob as Node2D).global_position
	if is_instance_valid(ef_layer):
		CombatJuice.spawn_blink_line(global_position, mp, Color(1.0, 0.88, 0.34, 0.98), 8.0, 0.28, ef_layer)
		CombatJuice.spawn_callout(mp + Vector2(-24, -30), "★ 终焉多米诺 · 刹那处决!", Color(1.0, 0.88, 0.34), ef_layer)
	CombatJuice.register_execute()
	if best_mob.has_method("execute_kill"):
		best_mob.execute_kill(ef_layer)
	CombatEventBus.enemy_executed.emit(self, best_mob, mp)

func _try_duo_abyss_overflow() -> void:
	if _pact_active_timer <= 0.0 or _duo_overflow_cd > 0.0 or not CombatEventBus.can_trigger("abyss_overflow", self):
		return
	_duo_overflow_cd = 1.6
	_gain_soul_flame(10.0)
	var w_eff := _get_effects_layer()
	if not is_instance_valid(w_eff):
		return
	var b_wave := Node2D.new()
	b_wave.set_script(SWORD_WAVE_SCRIPT)
	b_wave.global_position = global_position + Vector2(facing * 24.0, -6.0)
	b_wave.set("direction", facing)
	b_wave.set("damage", int(round(38.0 * _get_damage_mult())))
	b_wave.set("wave_color", Color(1.0, 0.18, 0.34, 0.98))
	b_wave.set("homing", true)
	b_wave.set("apply_mark", true)
	w_eff.add_child(b_wave)
	CombatJuice.spawn_callout(global_position + Vector2(-28.0, -34.0), "★ 渊血溢流 +10魂焰", Color(1.0, 0.36, 0.52), w_eff)

func _trigger_duo_immortal_eclipse(origin: Vector2) -> void:
	if _duo_immortal_cd > 0.0 or not CombatEventBus.can_trigger("immortal_eclipse", self):
		return
	_duo_immortal_cd = 3.0
	_duo_immortal_buff_timer = maxf(_duo_immortal_buff_timer, 2.5)
	_poise_timer = maxf(_poise_timer, 2.5)
	var nova_dmg := int(round(52.0 * _get_damage_mult()))
	var pos_dmg := 22.0 * CombatEventBus.get_posture_mult(self)
	var ef := _get_effects_layer()
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(origin, 12.0, 135.0, Color(1.0, 0.84, 0.28, 0.96), 0.32, ef, 4.8, 1.0)
		CombatJuice.spawn_flash_light(origin, Color(1.0, 0.82, 0.30), 2.2, 2.2, 0.28, ef)
		CombatJuice.spawn_hit_sparks(origin, Vector2.UP, Color(1.0, 0.86, 0.34), 22, ef)
		CombatJuice.spawn_callout(origin + Vector2(-36.0, -34.0), "★ 永夜不灭 · 魂星爆裂!", Color(1.0, 0.88, 0.34), ef)
	CombatJuice.play_sfx("debt_clear", 0.06, -2.0)
	CombatJuice.shake(5.5, Vector2.UP)
	for node in get_tree().get_nodes_in_group("damageable"):
		if is_instance_valid(node) and (node as Node2D).global_position.distance_to(origin) <= 135.0:
			var push_x := 1.0 if (node as Node2D).global_position.x >= origin.x else -1.0
			if node.has_method("take_damage"):
				node.take_damage(nova_dmg, Vector2(push_x * 185.0, -110.0), true)
			if is_instance_valid(node) and not (bool(node.get("_is_dead")) if ("_is_dead" in node) else false) and node.has_method("take_posture_damage"):
				node.take_posture_damage(pos_dmg)

func _trigger_ashen_metronome() -> void:
	if not has_relic("ashen_metronome") or _metronome_cd > 0.0:
		return
	_metronome_cd = 2.5
	_metronome_timer = maxf(_metronome_timer, 2.0)
	_metronome_charged = true
	CombatJuice.play_sfx("ui_click", 0.04, -9.0, false, 1.35)

# I Key: 暗影乱舞 (Shadow Tempest AoE + Lifesteal + Spinning Vortex VFX)
func _spawn_skill2_vortex() -> void:
	_clear_skill2_vortex()
	var add_mat := CombatJuice.get_additive_material()
	_skill2_vortex = Node2D.new()
	_skill2_vortex.z_index = 22
	add_child(_skill2_vortex)

	# Outer crimson-violet spinning blade ring
	for ring_idx in range(2):
		var ring := Line2D.new()
		ring.width = 4.0 if ring_idx == 0 else 2.5
		ring.default_color = Color(0.98, 0.24, 0.44, 0.90) if ring_idx == 0 else Color(0.68, 0.35, 1.0, 0.85)
		ring.material = add_mat
		var r := 62.0 if ring_idx == 0 else 40.0
		var pts := PackedVector2Array()
		for i in range(16):
			var a := float(i) / 15.0 * PI * 1.45 + float(ring_idx) * PI
			pts.append(Vector2(cos(a) * r, sin(a) * r * 0.72))
		ring.points = pts
		_skill2_vortex.add_child(ring)

	# Swirling shadow-flame particles
	var p := CPUParticles2D.new()
	p.emitting = true
	p.amount = 12 if SettingsManager.reduced_screen_fx else 24
	p.lifetime = 0.26
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 48.0
	p.spread = 180.0
	p.initial_velocity_min = 45.0
	p.initial_velocity_max = 115.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.8
	p.material = add_mat
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.92, 0.78, 1.0))
	grad.add_point(0.35, Color(0.98, 0.24, 0.48, 0.95))
	grad.set_color(grad.get_point_count() - 1, Color(0.55, 0.18, 0.95, 0.0))
	p.color_ramp = grad
	_skill2_vortex.add_child(p)

	var ltex := CombatJuice.get_radial_light_texture()
	if is_instance_valid(ltex):
		var l := PointLight2D.new()
		l.texture = ltex
		l.texture_scale = 1.45 if SettingsManager.reduced_screen_fx else 2.1
		l.color = Color(1.0, 0.28, 0.48)
		l.energy = 0.85 if SettingsManager.reduced_screen_fx else 1.65
		_skill2_vortex.add_child(l)

func _clear_skill2_vortex() -> void:
	if is_instance_valid(_skill2_vortex):
		_skill2_vortex.queue_free()
		_skill2_vortex = null

func _cast_skill2_tempest() -> void:
	_enter_state(ActionState.SKILL2)
	_skill2_cd = SKILL2_COOLDOWN * _get_cd_mult()
	_skill2_active_timer = 0.48
	_skill2_tick_timer = 0.0
	_invuln_timer = max(_invuln_timer, 0.48)
	_dash_invuln_active = false
	velocity = Vector2(facing * 60.0, -80.0)
	_spawn_skill2_vortex()
	var effects := _get_effects_layer()
	CombatJuice.spawn_ring_wave(global_position, 10.0, 84.0, Color(0.95, 0.25, 0.50, 0.92), 0.22, effects, 3.8, 1.0)
	CombatJuice.play_sfx("skill_wave", 0.15, -2.0)
	_try_duo_abyss_overflow()

func _process_skill2(delta: float) -> void:
	_skill2_active_timer -= delta
	_skill2_tick_timer -= delta
	velocity.x = move_toward(velocity.x, Input.get_axis("move_left", "move_right") * 130.0, 600.0 * delta)
	velocity.y = move_toward(velocity.y, 0.0, 600.0 * delta)
	if is_instance_valid(_skill2_vortex):
		_skill2_vortex.rotation += delta * 24.0

	if _skill2_active_timer <= 0.0:
		var exit_dir := Input.get_axis("move_left", "move_right")
		if exit_dir != 0.0:
			facing = 1 if exit_dir > 0.0 else -1
		_enter_state(ActionState.FREE)
		return

	if _skill2_tick_timer <= 0.0:
		_skill2_tick_timer = 0.11
		facing = -facing
		var effects := _get_effects_layer()
		var is_final_tick := _skill2_active_timer <= 0.13
		_spawn_slash_arc(3)
		var beam_angle := RunRng.fx().randf_range(-0.9, 0.9) + (0.0 if facing > 0 else PI)
		var beam_col := Color(1.0, 0.80, 0.30, 0.98) if is_final_tick else Color(0.98, 0.26, 0.52, 0.95)
		CombatJuice.spawn_slash_beam(global_position + Vector2(RunRng.fx().randf_range(-12, 12), RunRng.fx().randf_range(-10, 8)), beam_angle, 148.0 if is_final_tick else 118.0, 18.0 if is_final_tick else 13.0, beam_col, 0.17, effects)
		CombatJuice.spawn_ring_wave(global_position, 14.0, 108.0 if is_final_tick else 82.0, beam_col, 0.22, effects, 4.0 if is_final_tick else 2.6, 0.78)
		CombatJuice.spawn_hit_sparks(global_position, Vector2(facing, -0.2), beam_col, 18 if is_final_tick else 9, effects)
		if is_final_tick:
			CombatJuice.spawn_slash_beam(global_position, beam_angle + PI * 0.5, 142.0, 18.0, Color(0.75, 0.38, 1.0, 0.95), 0.20, effects)
			CombatJuice.spawn_flash_light(global_position, Color(1.0, 0.65, 0.35), 2.1, 2.2, 0.24, effects)
			CombatJuice.trigger_screen_impact(0.005, 0.0, 0.15)
		CombatJuice.play_sfx("slash_heavy" if is_final_tick else "slash_light", 0.20, -3.5)
		CombatJuice.spawn_afterimage(sprite, effects, Color(0.95, 0.22, 0.38, 0.72))

		var tick_dmg := int(round(24.0 * _get_damage_mult()))
		var aoe_hits := 0
		for node in get_tree().get_nodes_in_group("damageable"):
			if is_instance_valid(node) and (node as Node2D).global_position.distance_to(global_position) <= 84.0:
				var push_dir: Vector2 = ((node as Node2D).global_position - global_position).normalized()
				node.take_damage(tick_dmg, Vector2(push_dir.x * 135.0, -70.0), is_final_tick)
				aoe_hits += 1
		if aoe_hits > 0:
			CombatJuice.add_style_points("skill", 14.0 if is_final_tick else 9.0)
			_recover_rally(aoe_hits * 5.0)
			heal(mini(aoe_hits * 2, 6))
			_gain_soul_flame(aoe_hits * 6.0)
			CombatJuice.shake(5.2 if is_final_tick else 4.2, Vector2(facing, 0))
			CombatJuice.play_sfx("crit_impact" if is_final_tick else "hit_impact", 0.16, -3.0)
			if is_final_tick:
				CombatJuice.hitstop(0.065, 0.04)

func _gain_soul_flame(amount: float) -> void:
	if _is_asura_trial_active():
		amount *= 3.0
	if CombatJuice.has_endless_affix("soul_overcharge"):
		amount *= 1.40
	soul_flame = min(100.0, soul_flame + amount)
	_flame_decay_delay = 3.5

func _recover_rally(amount: float) -> void:
	if rally_hp <= 0.0:
		return
	var mult := CombatEventBus.get_rally_heal_mult(_pact_active_timer > 0.0, self) * (1.25 if has_relic("blood_hourglass") else 1.0)
	var rec := ceili(minf(rally_hp, amount * mult))
	if rec > 0:
		rally_hp = max(0.0, rally_hp - rec)
		hp = min(max_hp, hp + rec)
		_rally_recovered_cycle += float(rec)
		var effects := _get_effects_layer()
		CombatJuice.spawn_callout(global_position + Vector2(0, -10), "虚血 +%d" % rec, Color(1.0, 0.42, 0.5), effects)
		if is_instance_valid(effects):
			var siphon_cnt := 2 if SettingsManager.reduced_screen_fx else clampi(3 + int(rec / 8), 4, 7)
			CombatJuice.spawn_hit_sparks(global_position + Vector2(facing * 14.0, -8.0), Vector2(-facing, -0.35), Color(1.0, 0.24, 0.42, 0.92), siphon_cnt, effects)
		if rally_hp <= 0.5 and _rally_recovered_cycle >= 20.0:
			_rally_recovered_cycle = 0.0
			_trigger_debt_clearance_nova(effects)
		elif rally_hp <= 0.5:
			_rally_recovered_cycle = 0.0
		_check_pact_completion(effects)

func trigger_inferno_debt_nova(origin: Vector2) -> void:
	_trigger_debt_clearance_nova(_get_effects_layer(), origin, true)

func _trigger_debt_clearance_nova(effects: Node, origin: Vector2 = Vector2(-9999.0, -9999.0), force_trigger: bool = false) -> void:
	var cur_frame := Engine.get_physics_frames()
	if not force_trigger and cur_frame == _last_debt_nova_frame:
		return
	_last_debt_nova_frame = cur_frame
	var center := global_position if origin.x < -9000.0 else origin
	var has_bounty_boon := CombatEventBus.can_trigger("blood_bounty_hunter", self)
	var nova_rad := 166.0 if has_bounty_boon else 115.0
	_gain_soul_flame(15.0)
	CombatJuice.play_sfx("debt_clear", 0.06, -2.0)
	CombatJuice.trigger_shockwave(center, 0.036, 0.32)
	CombatJuice.shake(5.5, Vector2.UP)
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(center, 10.0, nova_rad, Color(1.0, 0.34, 0.46, 0.96), 0.30, effects, 4.6, 1.0)
		CombatJuice.spawn_hit_sparks(center, Vector2.UP, Color(1.0, 0.82, 0.34), 22, effects)
		CombatJuice.spawn_callout(center + Vector2(0.0, -34.0), "✦ 血债清算爆发! +15魂焰", Color(1.0, 0.84, 0.30), effects)
	var loop_nova_mult := 2.0 if CombatJuice.endless_loop >= 2 else 1.0
	var nova_dmg := int(round((90.0 if has_bounty_boon else 45.0) * loop_nova_mult * _get_damage_mult()))
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and (node as Node2D).global_position.distance_to(center) <= nova_rad:
			var push_x := 1.0 if (node as Node2D).global_position.x >= center.x else -1.0
			if node.has_method("take_damage"):
				node.take_damage(nova_dmg, Vector2(push_x * 195.0, -135.0), true)
			if is_instance_valid(node) and node.has_method("take_posture_damage"):
				node.take_posture_damage(26.0 * CombatEventBus.get_posture_mult(self))
	if CombatEventBus.can_trigger("inferno_alchemy", self):
		_inferno_zone_pos = center
		_inferno_zone_timer = 4.5
		_inferno_tick_timer = 0.0
	_debt_backfire_timer = 0.0

func claim_blood_bounty_reward(effects: Node) -> void:
	if rally_hp > 0.5:
		_recover_rally(rally_hp)
	_clear_blood_debt(effects)
	heal(18)
	_gain_soul_flame(24.0)

func _activate_blood_chalice() -> void:
	var ef := _get_effects_layer()
	var is_asura := _is_asura_trial_active()
	var max_aegis := 1 if is_asura else 2
	var max_room_forges := 1 if is_asura else 2
	if soul_flame >= 99.0 and soul_aegis_charges < max_aegis and _aegis_forge_cd <= 0.0 and _aegis_forged_this_room < max_room_forges:
		soul_flame = 0.0
		soul_aegis_charges += 1
		_aegis_forged_this_room += 1
		_aegis_forge_cd = 18.0 if is_asura else 12.0
		_chalice_cd = 1.2
		CombatJuice.run_chalice_uses += 1
		CombatJuice.play_sfx("chalice_drink", 0.04, -2.0, false, 1.18)
		if is_instance_valid(ef):
			CombatJuice.spawn_ring_wave(global_position, 8.0, 74.0, Color(0.45, 0.96, 1.0, 0.95), 0.28, ef, 3.6, 1.0)
			CombatJuice.spawn_callout(global_position + Vector2(-46, -38), "✦ 魂焰凝珠 · 护命魂珠 +1 (当前 %d)" % soul_aegis_charges, Color(0.45, 0.98, 1.0), ef)
		_emit_stats()
		return
	var min_hp := maxi(2, int(round(float(max_hp) * 0.22)))
	if hp <= min_hp:
		if is_instance_valid(ef):
			CombatJuice.spawn_callout(global_position + Vector2(-34, -30), "实血不足，无法饮用血契圣杯！", Color(1.0, 0.40, 0.44), ef)
		return
	var sacrifice := maxi(1, int(round(float(max_hp) * 0.20)))
	hp = maxi(1, hp - sacrifice)
	if not _is_iron_discipline_active():
		rally_hp = minf(float(max_hp - hp), rally_hp + float(sacrifice) * 1.25)
		_extend_rally_hold(5.0)
	chalice_frenzy_timer = 8.0
	_chalice_cd = 10.5
	CombatJuice.run_chalice_uses += 1
	CombatJuice.play_sfx("chalice_drink", 0.05, -2.0, false, 0.95)
	CombatJuice.trigger_shockwave(global_position, 0.04, 0.35)
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(global_position, 8.0, 82.0, Color(1.0, 0.24, 0.36, 0.95), 0.28, ef, 3.8, 1.0)
		var chalice_msg := "✦ 血契圣杯 · 净血献祭 (8s 全伤×1.38)!" if _is_iron_discipline_active() else "✦ 血契圣杯 · 献祭换狂潮 (8s 全伤×1.38)!"
		CombatJuice.spawn_callout(global_position + Vector2(-50, -38), chalice_msg, Color(1.0, 0.32, 0.44), ef)
	_emit_stats()

func take_damage(amount: int, knockback: Vector2) -> void:
	if _invuln_timer > 0.0 or hp <= 0:
		return
	var dmg_scale := SettingsManager.get_heat_dmg_mult() * (1.0 + float(mini(6, maxi(0, CombatJuice.endless_loop - 1))) * 0.10)
	if CombatJuice.blood_moon_frenzy_active:
		dmg_scale *= 1.40
	if CombatJuice.has_endless_affix("crimson_echo"):
		dmg_scale *= 1.15
	if CombatJuice.has_endless_affix("abyssal_gravity"):
		dmg_scale *= 1.10
	if CombatJuice.has_endless_affix("glass_covenant"):
		dmg_scale *= 1.18
	if CombatJuice.mirror_gambit_active:
		dmg_scale *= 1.15
	if has_relic("covenant_seal"):
		var cov_stacks := mini(3, CombatEventBus.count_duo_boons(self))
		dmg_scale *= (1.0 - float(cov_stacks) * 0.05)
	if _debt_backfire_timer > 0.0:
		dmg_scale *= 1.35
	amount = maxi(1, int(round(float(amount) * minf(dmg_scale, 3.5))))
	var has_poise := _poise_timer > 0.0 or _duo_immortal_buff_timer > 0.0 or _xmas_gingerbread_poise > 0.0
	var incoming := int(round(float(amount) * 0.70)) if has_poise else amount
	if not _is_asura_trial_active() and hp >= int(round(float(max_hp) * 0.50)):
		incoming = mini(incoming, maxi(1, int(round(float(max_hp) * 0.65))))
	if soul_aegis_charges > 0 and hp - incoming <= 0:
		soul_aegis_charges -= 1
		_invuln_timer = 1.25
		_dash_invuln_active = false
		CombatJuice.play_sfx("aegis_break", 0.04, -2.0)
		CombatJuice.duck_bgm(0.32)
		CombatJuice.hitstop(0.075, 0.03)
		CombatJuice.trigger_shockwave(global_position, 0.05, 0.42)
		CombatJuice.shake(6.0, Vector2.UP)
		var aegis_rad_vis := 210.0 if has_relic("night_signet") else 150.0
		var aef := _get_effects_layer()
		if is_instance_valid(aef):
			CombatJuice.spawn_ring_wave(global_position, 10.0, aegis_rad_vis, Color(0.45, 0.96, 1.0, 0.98), 0.34, aef, 4.5, 1.0)
			CombatJuice.spawn_callout(global_position + Vector2(-46, -38), "✦ 护命魂珠碎裂 · 抵挡致命伤！", Color(0.45, 0.98, 1.0), aef)
		for a_en in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(a_en) and a_en is Node2D:
				var a2d: Node2D = a_en
				var aegis_rad := 210.0 if has_relic("night_signet") else 150.0
				if global_position.distance_to(a2d.global_position) <= aegis_rad and a_en.has_method("take_posture_damage"):
					a_en.take_posture_damage(40.0 * CombatEventBus.get_posture_mult(self))
		_trigger_duo_immortal_eclipse(global_position)
		CombatJuice.on_style_hurt()
		_emit_stats()
		return

	var prev_hp := hp
	hp -= incoming
	CombatJuice.on_style_hurt()
	_hurt_vis_timer = 0.18

	if hp <= 0 and CombatEventBus.can_trigger("undying_soul", self) and not _undying_used:
		_undying_used = true
		if _is_asura_trial_active():
			hp = 1
			_gain_soul_flame(50.0)
			soul_aegis_charges = mini(soul_aegis_charges + 1, 2)
		elif _is_iron_discipline_active():
			hp = mini(max_hp, 20)
		else:
			hp = 1
			rally_hp = minf(float(max_hp - hp), 45.0)
			_extend_rally_hold(3.5)
		_invuln_timer = 2.0
		_dash_invuln_active = false
		CombatJuice.duck_bgm(0.35)
		CombatJuice.trigger_screen_impact(0.010, 0.5, 0.28)
		CombatJuice.hitstop(0.09, 0.03)
		CombatJuice.shake(7.0, Vector2.UP)
		CombatJuice.play_sfx("debt_clear", 0.08, -1.5)
		CombatJuice.spawn_callout(global_position, "不屈之魂!", Color(0.82, 0.55, 1.0), _get_effects_layer())
		_trigger_duo_immortal_eclipse(global_position)
		_flash_white(Color(0.82, 0.55, 1.0))
		_emit_stats()
		return

	if hp <= 0:
		hp = 0
		rally_hp = 0.0
		_blood_debt = 0
		_pact_active_timer = 0.0
		_pact_had_rally = false
		_clear_skill2_vortex()
		_clear_slam_lance()
		clear_transient_combat_states()
		if is_instance_valid(_flash_mat):
			_flash_mat.set_shader_parameter("outline_color", Color(0.58, 0.90, 1.0, 0.55))
		CombatJuice.set_blood_debt_state(false)
		_emit_stats()
		player_died.emit()
		return

	var lost := prev_hp - hp
	if not _is_iron_discipline_active():
		rally_hp = minf(float(max_hp - hp), rally_hp + float(lost))
		_rally_hold_timer = maxf(_rally_hold_timer, 5.1 if has_relic("blood_hourglass") else 2.6)

	_invuln_timer = 0.75
	_dash_invuln_active = false
	if not has_poise:
		if _state == ActionState.ATTACK or _state == ActionState.AIR_SLAM:
			_enter_state(ActionState.FREE)
			_lunge_hold_timer = 0.0
			_attack_buffer_timer = 0.0
		velocity = knockback
	CombatJuice.trigger_screen_impact(0.006, 0.0, 0.16)
	CombatJuice.hitstop(0.055, 0.05)
	CombatJuice.shake(6.0, knockback)
	CombatJuice.play_sfx("crit_impact", 0.05, -3.0, false, 0.80)
	_flash_white(Color(1.0, 0.25, 0.3))
	_emit_stats()

func heal(amount: int) -> void:
	if amount > 0 and SettingsManager.has_heat_pact("bitter_winter") and not CombatJuice.in_dojo_mode:
		amount = maxi(1, int(floor(float(amount) * 0.5)))
	hp = min(max_hp, hp + amount)
	rally_hp = min(rally_hp, float(max_hp - hp))
	_check_pact_completion(_get_effects_layer())
	_emit_stats()

func _flash_white(col: Color = Color.WHITE) -> void:
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	_flash_mat.set_shader_parameter("flash_color", col)
	_flash_mat.set_shader_parameter("flash_amount", 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float):
		if is_instance_valid(_flash_mat):
			_flash_mat.set_shader_parameter("flash_amount", v)
	, 1.0, 0.0, 0.14)

func _update_blood_ribbon() -> void:
	if not is_instance_valid(_blood_ribbon):
		return
	if _blood_debt <= 0 and _pact_active_timer <= 0.0:
		_blood_ribbon.visible = false
		return
	var target: Node2D = _cached_exec_target as Node2D
	if not is_instance_valid(target):
		var best_d := 420.0
		for node in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(node) and node is Node2D:
				var d := global_position.distance_to((node as Node2D).global_position)
				if d < best_d:
					best_d = d
					target = node as Node2D
	if not is_instance_valid(target):
		_blood_ribbon.visible = false
		return
	_blood_ribbon.visible = true
	var t := Time.get_ticks_msec() * 0.015
	var p0 := global_position + Vector2(0.0, -4.0)
	var p3 := target.global_position + Vector2(0.0, -4.0)
	for i in range(7):
		var f := float(i) / 6.0
		var pos := p0.lerp(p3, f)
		var wave := sin(t + f * 5.0) * sin(f * PI) * (7.0 if _blood_debt > 0 else 4.0)
		_blood_ribbon_pts[i] = pos + Vector2(0.0, wave)
	_blood_ribbon.points = _blood_ribbon_pts
	var exec_ready := target.has_method("can_execute") and bool(target.can_execute())
	_blood_ribbon.width = 3.2 if _blood_debt > 0 else 2.0
	_blood_ribbon.default_color = Color(1.0, 0.86, 0.28, 0.92) if exec_ready else (Color(1.0, 0.16, 0.30, 0.92) if _blood_debt > 0 else Color(1.0, 0.34, 0.48, 0.62))

func _update_visuals(delta: float) -> void:
	_update_blood_ribbon()
	_update_weapon_spirit()
	sprite.flip_h = facing < 0
	if is_instance_valid(_krampus_hat):
		_krampus_hat.flip_h = sprite.flip_h
		var hat_tx := (-1.0 if facing < 0 else 1.0) - clampf(velocity.x * 0.008, -2.0, 2.0)
		var hat_ty := -35.0 + clampf(velocity.y * 0.006, -2.5, 2.5) + (1.5 if _state == ActionState.DASH else 0.0)
		_krampus_hat.position = _krampus_hat.position.lerp(Vector2(hat_tx, hat_ty), minf(1.0, delta * 18.0))
		_krampus_hat.rotation = lerpf(_krampus_hat.rotation, clampf(-velocity.x * 0.00055, -0.14, 0.14), minf(1.0, delta * 14.0))
	if _pact_active_timer > 0.0 and is_instance_valid(_flash_mat):
		var p_pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.020)
		_flash_mat.set_shader_parameter("outline_color", Color(1.0, 0.28 + 0.48 * p_pulse, 0.32, 0.92))
	sprite.scale = sprite.scale.lerp(Vector2.ONE, min(1.0, delta * 18.0))
	_windup_vis_timer = max(0.0, _windup_vis_timer - delta)

	if _invuln_timer > 0.0 and _state != ActionState.DASH and _state != ActionState.SKILL2:
		sprite.modulate.a = 0.45 if int(Time.get_ticks_msec() / 60) % 2 == 0 else 1.0
	else:
		sprite.modulate.a = 1.0

	_idle_anim_timer += delta
	_hurt_vis_timer = maxf(0.0, _hurt_vis_timer - delta)
	if hp <= 0:
		_death_anim_timer += delta * 8.0
		var dtf: Array = _anim_frames["death"]
		sprite.texture = dtf[mini(dtf.size() - 1, int(_death_anim_timer))]
		return
	if _hurt_vis_timer > 0.0 and _state != ActionState.DASH:
		sprite.texture = _anim_frames["hurt"][0]
	elif _state == ActionState.DASH:
		var df: Array = _anim_frames["dash"]
		sprite.texture = df[int(_idle_anim_timer * 14.0) % df.size()]
	elif _windup_vis_timer > 0.0:
		sprite.texture = _tex["windup"]
	elif _state == ActionState.ATTACK or _state == ActionState.SKILL2 or _state == ActionState.AIR_SLAM:
		var ak := "atk%d" % clampi(_combo_step, 1, 3)
		var af: Array = _anim_frames[ak]
		if _state == ActionState.ATTACK:
			var prog := clampf(1.0 - (_attack_timer / maxf(0.08, _attack_dur)), 0.0, 0.99)
			sprite.texture = af[mini(af.size() - 1, int(prog * float(af.size())))]
		else:
			sprite.texture = af[int(_idle_anim_timer * 16.0) % af.size()]
	elif not is_on_floor():
		var jf: Array = _anim_frames["jump"] if velocity.y < 20.0 else _anim_frames["fall"]
		sprite.texture = jf[int(_idle_anim_timer * 10.0) % jf.size()]
	elif absf(velocity.x) > 15.0:
		_run_anim_timer += delta * 14.5 * _get_flame_speed_mult()
		var rf: Array = _anim_frames["run"]
		sprite.texture = rf[int(_run_anim_timer) % rf.size()]
		_dust_timer -= delta
		if _dust_timer <= 0.0:
			_dust_timer = 0.16
			CombatJuice.spawn_hit_sparks(global_position + Vector2(-facing * 6, 14), Vector2(-facing, -0.4), Color(0.55, 0.52, 0.68, 0.65), 2, _get_effects_layer())
	else:
		var idf: Array = _anim_frames["idle"]
		sprite.texture = idf[int(_idle_anim_timer * 7.0) % idf.size()]

func _get_effects_layer() -> Node:
	var layer := get_tree().get_first_node_in_group("effects_layer")
	return layer if is_instance_valid(layer) else get_parent()

func _emit_stats() -> void:
	var can_exec := is_instance_valid(_cached_exec_target)
	_last_emitted_hp = hp
	_last_emitted_rally = int(rally_hp)
	_last_emitted_exec = can_exec
	CombatJuice.set_low_hp_state(hp > 0 and float(hp) / float(max_hp) <= 0.30)
	CombatJuice.set_blood_debt_state(_blood_debt > 0)
	stats_updated.emit(hp, int(rally_hp), max_hp, soul_flame, _dash_cd, _skill1_cd, _skill2_cd, can_exec, _pact_cd, _pact_active_timer)

func _clear_slam_lance() -> void:
	if is_instance_valid(_slam_lance):
		_slam_lance.queue_free()
		_slam_lance = null

func _start_air_slam() -> void:
	_enter_state(ActionState.AIR_SLAM)
	_air_slam_cd = AIR_SLAM_COOLDOWN * _get_cd_mult()
	_afterimage_timer = 0.0
	velocity = Vector2(0.0, 580.0)
	_clear_slam_lance()
	_slam_lance = Polygon2D.new()
	_slam_lance.polygon = PackedVector2Array([
		Vector2(-10.0, -28.0),
		Vector2(10.0, -28.0),
		Vector2(4.0, 10.0),
		Vector2(0.0, 24.0),
		Vector2(-4.0, 10.0),
	])
	_slam_lance.color = Color(1.0, 0.38, 0.28, 0.82)
	_slam_lance.material = CombatJuice.get_additive_material()
	_slam_lance.z_index = 22
	add_child(_slam_lance)
	CombatJuice.spawn_ring_wave(global_position, 6.0, 34.0, Color(1.0, 0.55, 0.28, 0.90), 0.16, _get_effects_layer(), 2.8, 0.45)
	CombatJuice.play_sfx("slash_heavy", 0.1, -3.0)

func _process_air_slam(delta: float) -> void:
	velocity = Vector2(0.0, 600.0)
	_afterimage_timer -= delta
	if _afterimage_timer <= 0.0:
		_afterimage_timer = 0.04
		CombatJuice.spawn_afterimage(sprite, _get_effects_layer(), Color(1.0, 0.35, 0.45, 0.65))
	if is_on_floor():
		_enter_state(ActionState.FREE)
		_poise_timer = maxf(_poise_timer, 0.12)
		sprite.scale = Vector2(1.52, 0.60)
		var effects := _get_effects_layer()
		var slam_dmg := int(round(34.0 * _get_damage_mult()))
		var floor_pos := global_position + Vector2(0, 14)
		CombatJuice.hitstop(0.065, 0.04)
		CombatJuice.shake(6.8, Vector2.DOWN)
		CombatJuice.trigger_screen_impact(0.0055, 0.0, 0.16)
		CombatJuice.trigger_shockwave(floor_pos, 0.026, 0.28)
		CombatJuice.play_sfx("execute_boom", 0.15, -3.0)
		CombatJuice.spawn_ring_wave(floor_pos, 10.0, 96.0, Color(1.0, 0.52, 0.26, 0.95), 0.28, effects, 4.5, 0.30)
		CombatJuice.spawn_ground_pillar(floor_pos, 64.0, 26.0, Color(1.0, 0.42, 0.24, 0.92), 0.26, effects)
		CombatJuice.spawn_ground_pillar(floor_pos + Vector2(-40.0, 0.0), 42.0, 16.0, Color(1.0, 0.62, 0.30, 0.85), 0.24, effects)
		CombatJuice.spawn_ground_pillar(floor_pos + Vector2(40.0, 0.0), 42.0, 16.0, Color(1.0, 0.62, 0.30, 0.85), 0.24, effects)
		CombatJuice.spawn_flash_light(floor_pos + Vector2(0, -10), Color(1.0, 0.52, 0.28), 2.2, 2.2, 0.28, effects)
		CombatJuice.spawn_hit_sparks(floor_pos, Vector2.UP, Color(1.0, 0.55, 0.28), 24, effects)
		CombatJuice.spawn_callout(global_position, "暗影下砸!", Color(1.0, 0.72, 0.3), effects)
		for node in get_tree().get_nodes_in_group("damageable"):
			if _is_target_alive(node) and (node as Node2D).global_position.distance_to(global_position) <= 88.0:
				var push_x: float = 1.0 if (node as Node2D).global_position.x >= global_position.x else -1.0
				node.take_damage(slam_dmg, Vector2(push_x * 185.0, -135.0), true)
				if _is_target_alive(node) and node.has_method("take_posture_damage"):
					node.take_posture_damage(32.0 * CombatEventBus.get_posture_mult(self))
				_recover_rally(8.0)
				_gain_soul_flame(10.0)
		if CombatEventBus.can_trigger("hazard_alchemist", self) and _portable_jar_cd <= 0.0:
			var has_nearby_hazard := false
			for dn in get_tree().get_nodes_in_group("damageable"):
				if is_instance_valid(dn) and not dn.is_in_group("enemies") and (dn as Node2D).global_position.distance_to(global_position) <= 180.0:
					has_nearby_hazard = true
					break
			if not has_nearby_hazard and is_instance_valid(effects):
				_portable_jar_cd = 7.0
				var jar := Node2D.new()
				jar.set_script(preload("res://scripts/hazard_blood_brazier.gd"))
				jar.global_position = Vector2(clampf(global_position.x + facing * 34.0, 40.0, CombatJuice.arena_right_x - 40.0), global_position.y + 14.0)
				effects.add_child(jar)
				CombatJuice.spawn_callout(jar.global_position + Vector2(0, -24), "便携血油火罐!", Color(1.0, 0.56, 0.24), effects)

func set_weapon_by_index(idx: int, silent: bool = false) -> void:
	var target := clampi(idx, 0, WeaponData.WEAPON_ORDER.size() - 1)
	if target == _weapon_idx:
		return
	_weapon_idx = target
	current_weapon = WeaponData.get_weapon(WeaponData.WEAPON_ORDER[_weapon_idx])
	_sync_mastery_sheen()
	_combo_step = 0
	if _state == ActionState.ATTACK:
		_enter_state(ActionState.FREE)
	var w_col: Color = current_weapon.get("color", Color(0.45, 0.92, 1.0))
	if not silent:
		var effects := _get_effects_layer()
		if is_instance_valid(effects):
			CombatJuice.spawn_ring_wave(global_position, 6.0, 38.0, w_col, 0.20, effects, 2.8, 1.0)
			CombatJuice.spawn_callout(global_position + Vector2(-28.0, -34.0), "切换神兵 · %s" % String(current_weapon.get("name", "")), w_col, effects)
	CombatEventBus.weapon_switched.emit(self, String(current_weapon.get("id", "")))
	weapon_changed.emit(String(current_weapon.get("name", "")), w_col)
	_emit_stats()

func _switch_weapon() -> void:
	var was_hit_cancel := _hit_cancel_window > 0.0 and _switch_strike_cd <= 0.0
	if _switch_cd > 0.0 and not was_hit_cancel:
		return
	_switch_cd = 0.35
	_trigger_ashen_metronome()
	if was_hit_cancel:
		_switch_strike_cd = 0.25 if _is_blade_tempest_active() else (0.32 if CombatJuice.endless_loop >= 3 else 0.65)
	_hit_cancel_window = 0.0
	_weapon_idx = (_weapon_idx + 1) % WeaponData.WEAPON_ORDER.size()
	_xmas_switch_window = 3.0
	_on_xmas_dash_or_switch(true)
	current_weapon = WeaponData.get_weapon(WeaponData.WEAPON_ORDER[_weapon_idx])
	_sync_mastery_sheen()
	_combo_step = 0
	if _state == ActionState.ATTACK:
		_enter_state(ActionState.FREE)
	if CombatEventBus.can_trigger("weapon_resonance", self) and _resonance_cd <= 0.0:
		_resonance_timer = 3.0
	var w_id := String(current_weapon["id"])
	var w_col: Color = current_weapon["color"]
	var effects := _get_effects_layer()
	CombatJuice.spawn_ring_wave(global_position, 6.0, 42.0, w_col, 0.22, effects, 3.0, 1.0)
	CombatJuice.spawn_flash_light(global_position, w_col, 1.3, 1.3, 0.20, effects)
	CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, w_col, 10, effects)
	CombatJuice.play_sfx("anvil_clang", 0.10, -7.5)
	if was_hit_cancel:
		var sw_dir := Input.get_axis("move_left", "move_right")
		if sw_dir != 0.0:
			facing = 1 if sw_dir > 0.0 else -1
		CombatJuice.add_style_points("switch", 16.0)
		_perform_switch_strike(w_id, w_col, effects)
	else:
		CombatJuice.spawn_callout(global_position, "切换【%s】" % String(current_weapon["name"]), w_col, effects)
		if _echo_cd <= 0.0:
			_spawn_shadow_echo(global_position, Color(w_col.r, w_col.g, w_col.b, 0.72))
	if was_hit_cancel and _dual_harmony_timer <= 0.0:
		_switch_chain_count += 1
		_switch_chain_timer = 4.5
		if _switch_chain_count >= 3:
			_switch_chain_count = 0
			_switch_chain_timer = 0.0
			_dual_harmony_timer = 9.0 if _is_blade_tempest_active() else 6.5
			CombatJuice.run_dual_harmony_count += 1
			CombatJuice.play_sfx("debt_clear", 0.04, -1.0)
			CombatJuice.trigger_shockwave(global_position, 0.045, 0.42)
			CombatJuice.spawn_ring_wave(global_position, 8.0, 96.0, Color(1.0, 0.84, 0.34, 0.96), 0.32, effects, 4.0, 1.0)
			CombatJuice.spawn_callout(global_position + Vector2(-56, -40), "✦ 双刃同调 · 血月乱舞！(%.1fs)" % _dual_harmony_timer, Color(1.0, 0.86, 0.36), effects)
	if was_hit_cancel and has_relic("shifting_mask"):
		if _is_iron_discipline_active() or _is_asura_trial_active():
			_gain_soul_flame(8.0)
		else:
			rally_hp = minf(float(max_hp - hp), rally_hp + 8.0)
			_rally_hold_timer = maxf(_rally_hold_timer, 5.1 if has_relic("blood_hourglass") else 2.6)
		if _dual_harmony_timer > 0.0:
			_dual_harmony_timer = minf(11.0 if _is_blade_tempest_active() else 8.5, _dual_harmony_timer + 1.2)
	CombatEventBus.weapon_switched.emit(self, w_id)
	weapon_changed.emit(String(current_weapon["name"]), w_col)

func _perform_switch_strike(w_id: String, w_col: Color, effects: Node) -> void:
	var sw_cfg := CombatEventBus.get_switch_strike_config(self)
	var base_mult := _get_damage_mult() * float(sw_cfg["dmg_mult"]) * (1.65 if _is_blade_tempest_active() else 1.0)
	var is_crit := true if bool(sw_cfg["guaranteed_crit"]) else (RunRng.combat().randf() < 0.50)
	if bool(sw_cfg["grant_poise"]):
		_poise_timer = maxf(_poise_timer, 1.2)
	var strike_name := "切刀变招!"
	var strike_center := global_position
	var rad := 78.0
	var base_dmg := 38.0
	var posture_dmg := 18.0
	match w_id:
		"greatsword":
			strike_name = "切刀技 · 裂地重斩!"
			_poise_timer = maxf(_poise_timer, 0.55)
			rad = 88.0
			base_dmg = 48.0
			posture_dmg = 28.0
			CombatJuice.spawn_ground_pillar(global_position + Vector2(facing * 42.0, 12.0), 64.0, 22.0, w_col, 0.24, effects)
		"dual_blades":
			strike_name = "切刀技 · 影闪穿刺!"
			_invuln_timer = maxf(_invuln_timer, 0.12)
			var old_p := global_position
			move_and_collide(Vector2(facing * 64.0, 0.0))
			global_position.x = clampf(global_position.x, 32.0, CombatJuice.arena_right_x - 32.0)
			CombatJuice.spawn_blink_line(old_p, global_position, w_col, 7.0, 0.22, effects)
			_gain_soul_flame(18.0)
			rad = 72.0
			base_dmg = 34.0
		"reaper_scythe":
			strike_name = "切刀技 · 勾魂回旋!"
			rad = 92.0
			base_dmg = 40.0
			heal(4)
			CombatJuice.spawn_ring_wave(global_position, 10.0, 92.0, w_col, 0.26, effects, 4.0, 1.0)
		"shadow_lance":
			strike_name = "切刀技 · 穿云破甲刺!"
			_invuln_timer = maxf(_invuln_timer, 0.12)
			var old_lp := global_position
			move_and_collide(Vector2(facing * 96.0, 0.0))
			global_position.x = clampf(global_position.x, 32.0, CombatJuice.arena_right_x - 32.0)
			CombatJuice.spawn_blink_line(old_lp, global_position, w_col, 10.0, 0.24, effects)
			CombatJuice.spawn_slash_beam(global_position + Vector2(facing * 36.0, 0.0), 0.0, 138.0, 16.0, w_col, 0.22, effects)
			rad = 112.0
			base_dmg = 46.0
			posture_dmg = 34.0
		"kusarigama":
			strike_name = "切刀技 · 锁魂飞袭!"
			_invuln_timer = maxf(_invuln_timer, 0.12)
			rad = 112.0
			base_dmg = 36.0
			CombatJuice.spawn_blink_line(global_position, global_position + Vector2(facing * 105.0, 0.0), w_col, 5.0, 0.20, effects)
		"gunblade":
			strike_name = "切刀技 · 零距轰雷!"
			velocity.x = -facing * 165.0
			base_dmg = 44.0
			_spawn_sword_wave(int(round(36.0 * base_mult)))
			CombatJuice.trigger_shockwave(global_position + Vector2(facing * 24.0, 0.0), 0.028, 0.24)
		"abyssal_axe":
			strike_name = "切刀技 · 噬渊断岳劈!"
			_poise_timer = maxf(_poise_timer, 0.65)
			rad = 94.0
			base_dmg = 54.0
			posture_dmg = 36.0
			strike_center = Vector2(clampf(global_position.x + facing * 44.0, 28.0, CombatJuice.arena_right_x - 28.0), global_position.y)
			CombatJuice.play_sfx("slash_axe_cleave", 0.06, -6.5)
			if is_instance_valid(effects):
				if is_on_floor():
					CombatJuice.spawn_ground_pillar(strike_center + Vector2(0.0, 12.0), 74.0, 26.0, w_col, 0.26, effects)
				CombatJuice.spawn_ring_wave(strike_center + Vector2(0.0, 12.0), 10.0, 94.0, w_col, 0.26, effects, 4.2, 1.0)
	var count_as_debt := (_blood_debt > 0) or (_devour_fury_timer > 0.0 and CombatEventBus.can_trigger("duo_crimson_sovereign", self))
	var debt_mult := CombatEventBus.get_debt_blades_mult(count_as_debt, self)
	var res_active := (_resonance_timer > 0.0 and _resonance_cd <= 0.0)
	if res_active:
		is_crit = true
		_resonance_timer = 0.0
		_resonance_cd = 2.0
		_spawn_sword_wave(int(round(36.0 * _get_damage_mult())))
		if CombatEventBus.can_trigger("duo_lance_tempest", self):
			_fire_duo_lance_tempest(effects)
	var final_dmg := int(round(base_dmg * base_mult * debt_mult * (_get_crit_mult() if is_crit else 1.0)))
	CombatJuice.hitstop(0.048, 0.05)
	CombatJuice.shake(5.8, Vector2(facing, -0.2))
	CombatJuice.play_sfx("slash_heavy", 0.08, -3.5)
	CombatJuice.spawn_callout(global_position + Vector2(0, -24), strike_name, w_col, effects)
	var pulled_once := false
	for node in get_tree().get_nodes_in_group("damageable"):
		if is_instance_valid(node) and (node as Node2D).global_position.distance_to(strike_center) <= rad:
			var n2d := node as Node2D
			var hit_pos := n2d.global_position
			var push_x := 1.0 if hit_pos.x >= global_position.x else -1.0
			if (w_id == "shadow_lance" or (res_active and CombatEventBus.can_trigger("duo_lance_tempest", self))) and node.has_method("break_guard_on_clash"):
				node.break_guard_on_clash()
			node.take_damage(final_dmg, Vector2(push_x * 160.0, -90.0), is_crit)
			CombatEventBus.attack_landed.emit(self, node, final_dmg, is_crit, not is_on_floor())
			var alive_after := is_instance_valid(node) and not (bool(node.get("_is_dead")) if ("_is_dead" in node) else false)
			if alive_after and node.has_method("take_posture_damage"):
				var sw_p_mult := 2.0 if (res_active and CombatEventBus.can_trigger("duo_lance_tempest", self)) else 1.0
				node.take_posture_damage(posture_dmg * sw_p_mult * CombatEventBus.get_posture_mult(self) * float(current_weapon.get("posture_mult", 1.0)))
			if alive_after and w_id == "kusarigama" and not pulled_once and node.is_in_group("enemies"):
				pulled_once = true
				if node.has_method("get_posture_ratio"):
					global_position.x = clampf(n2d.global_position.x - facing * 26.0, 34.0, CombatJuice.arena_right_x - 34.0)
				else:
					var pull_x := clampf(global_position.x + facing * 30.0, 34.0, CombatJuice.arena_right_x - 34.0)
					if n2d is CharacterBody2D:
						(n2d as CharacterBody2D).move_and_collide(Vector2(pull_x - n2d.global_position.x, -4.0))
					else:
						n2d.global_position.x = pull_x
			CombatJuice.spawn_hit_sparks(n2d.global_position if is_instance_valid(n2d) else hit_pos, Vector2(facing, -0.3), w_col, 10, effects)
	var echo_cnt := int(sw_cfg["spawn_echoes"])
	for i in range(echo_cnt):
		var off_x := (-28.0 if i == 0 else 28.0) * facing
		_spawn_shadow_echo(global_position + Vector2(off_x, 0.0), Color(w_col.r, w_col.g, w_col.b, 0.80), true)

func _spawn_shadow_echo(pos: Vector2, tint: Color, ignore_cd: bool = false) -> void:
	if not ignore_cd:
		var echo_cfg := CombatEventBus.get_echo_config(self)
		_echo_cd = 0.25 if (SettingsManager.challenge_trial == "echo_puppeteer" and not CombatJuice.in_dojo_mode) else float(echo_cfg["cooldown"])
	var echo_cfg_all := CombatEventBus.get_echo_config(self)
	var max_echoes := int(echo_cfg_all["max_echoes"])
	var armed_existing: Array = []
	for n in get_tree().get_nodes_in_group("shadow_echoes"):
		if is_instance_valid(n) and bool(n.get("_armed")):
			armed_existing.append(n)
	while armed_existing.size() >= max_echoes:
		var oldest: Node = armed_existing.pop_front()
		if is_instance_valid(oldest):
			oldest.remove_from_group("shadow_echoes")
			oldest.queue_free()
	var e_eff := _get_effects_layer()
	if not is_instance_valid(e_eff):
		return
	var echo := Node2D.new()
	echo.set_script(SHADOW_ECHO_SCRIPT)
	echo.global_position = Vector2(clampf(pos.x, 30.0, CombatJuice.arena_right_x - 30.0), clampf(pos.y, 60.0, 312.0))
	echo.set("owner_player", self)
	echo.set("facing", facing)
	echo.set("damage_mult", float(echo_cfg_all["damage_mult"]) * (2.2 if (SettingsManager.challenge_trial == "echo_puppeteer" and not CombatJuice.in_dojo_mode) else 1.0))
	echo.set("tint_color", tint)
	echo.set("detonate_on_finish", bool(echo_cfg_all["detonate_on_finish"]))
	if SettingsManager.challenge_trial == "echo_puppeteer" and not CombatJuice.in_dojo_mode:
		echo.set("decoy_parry_charges", 0)
	e_eff.add_child(echo)

func _trigger_shadow_echoes(action_kind: String, base_dmg: int, reach: Vector2, col: Color) -> void:
	var idx := 0
	for node in get_tree().get_nodes_in_group("shadow_echoes"):
		if is_instance_valid(node) and node.has_method("schedule_echo"):
			if node.schedule_echo(action_kind, base_dmg, reach, col, 0.34 + float(idx) * 0.12):
				idx += 1

func _cast_blood_pact() -> void:
	if _is_iron_discipline_active():
		var ef_id := _get_effects_layer()
		if is_instance_valid(ef_id):
			CombatJuice.spawn_callout(global_position + Vector2(-36.0, -30.0), "净血苦行 · 禁用血契抵押", Color(0.76, 0.84, 0.96), ef_id)
		return
	var is_asura_trial := (SettingsManager.challenge_trial == "one_hp_asura" and not CombatJuice.in_dojo_mode)
	var full_cost := 30 if is_asura_trial else int(round(float(max_hp) * 0.30))
	var payable := 0 if is_asura_trial else maxi(0, hp - 1)
	var sacrifice := mini(full_cost, payable)
	var shortfall := full_cost - sacrifice
	if sacrifice > 0:
		hp -= sacrifice
		rally_hp = minf(float(max_hp - hp), rally_hp + float(sacrifice))
	_extend_rally_hold(PACT_DURATION)
	_pact_had_rally = (rally_hp > 0.5)
	if shortfall > 0:
		_blood_debt = shortfall

	_pact_cd = CombatEventBus.get_pact_cooldown(PACT_COOLDOWN, _get_cd_mult(), self)
	CombatJuice.trigger_shockwave(global_position, 0.028, 0.30)
	_pact_active_timer = PACT_DURATION
	_pact_leverage = 1
	# Instant skill cooldown reset + Soul Flame surge!
	_dash_cd = 0.0
	_skill1_cd = 0.0
	_skill2_cd = 0.0
	_air_slam_cd = 0.0
	_echo_cd = 0.0
	_gain_soul_flame(40.0)

	var effects := _get_effects_layer()
	CombatJuice.duck_bgm(0.28)
	CombatJuice.trigger_screen_impact(0.0085, 0.25, 0.24)
	CombatJuice.shake(5.5, Vector2.UP)
	CombatJuice.play_sfx("blood_pact", 0.08, -2.5)
	_pact_swap_extends = 0
	CombatJuice.spawn_ring_wave(global_position, 8.0, 92.0, Color(1.0, 0.22, 0.38, 0.96), 0.30, effects, 4.4, 1.0)
	CombatJuice.spawn_ground_pillar(global_position + Vector2(0, 14), 78.0, 28.0, Color(1.0, 0.22, 0.38, 0.90), 0.32, effects)
	CombatJuice.spawn_flash_light(global_position, Color(1.0, 0.24, 0.42), 2.3, 2.2, 0.32, effects)
	CombatJuice.spawn_hit_sparks(global_position, Vector2.UP, Color(1.0, 0.35, 0.48), 22, effects)
	var pact_txt := "血债透支! 5.5s内处决/吸满还债" if _blood_debt > 0 else "血契抵押 · 狂暴!"
	CombatJuice.spawn_callout(global_position, pact_txt, Color(1.0, 0.32, 0.45), effects)
	_flash_white(Color(1.0, 0.25, 0.38))

	CombatEventBus.blood_pact_activated.emit(self, _blood_debt)
	_trigger_taunt_ticket()
	if CombatEventBus.can_trigger("pact_echo", self):
		var left_p := Vector2(clampf(global_position.x - 42.0, 32.0, CombatJuice.arena_right_x - 32.0), global_position.y)
		var right_p := Vector2(clampf(global_position.x + 42.0, 32.0, CombatJuice.arena_right_x - 32.0), global_position.y)
		_spawn_shadow_echo(left_p, Color(1.0, 0.35, 0.48, 0.78), true)
		_spawn_shadow_echo(right_p, Color(1.0, 0.35, 0.48, 0.78), true)
		if CombatEventBus.can_trigger("crimson_web", self):
			var web_dmg := int(round(44.0 * _get_damage_mult()))
			var web_p := 16.0 * CombatEventBus.get_posture_mult(self)
			var web_lines: Array = [
				[Vector2(clampf(left_p.x - 24.0, 24.0, CombatJuice.arena_right_x - 24.0), left_p.y - 16.0), Vector2(clampf(right_p.x + 24.0, 24.0, CombatJuice.arena_right_x - 24.0), right_p.y + 16.0)],
				[Vector2(clampf(left_p.x - 24.0, 24.0, CombatJuice.arena_right_x - 24.0), left_p.y + 16.0), Vector2(clampf(right_p.x + 24.0, 24.0, CombatJuice.arena_right_x - 24.0), right_p.y - 16.0)],
			]
			CombatJuice.spawn_callout(global_position + Vector2(0, -34), "★ 幽冥织网 · 双道魂线切割!", Color(1.0, 0.84, 0.28), effects)
			for wline in web_lines:
				var p_a: Vector2 = wline[0]
				var p_b: Vector2 = wline[1]
				CombatJuice.spawn_blink_line(p_a, p_b, Color(1.0, 0.22, 0.42, 0.98), 9.0, 0.32, effects)
				var w_vec := p_b - p_a
				var w_len_sq := maxf(1.0, w_vec.length_squared())
				for wn in get_tree().get_nodes_in_group("damageable"):
					if not _is_target_alive(wn) or not (wn is Node2D):
						continue
					var wn_pos := (wn as Node2D).global_position
					var wt := clampf((wn_pos - p_a).dot(w_vec) / w_len_sq, 0.0, 1.0)
					var w_closest := p_a + w_vec * wt
					if wn_pos.distance_to(w_closest) <= 34.0:
						wn.take_damage(web_dmg, Vector2(0.0, -75.0), true)
						if _is_target_alive(wn) and wn.has_method("take_posture_damage"):
							wn.take_posture_damage(web_p)
						if _is_target_alive(wn) and wn.has_method("apply_soul_mark"):
							wn.apply_soul_mark()
	_emit_stats()

func _cast_compound_blood_pact() -> void:
	if _is_iron_discipline_active() or _pact_leverage >= 2:
		return
	var is_asura_trial := (SettingsManager.challenge_trial == "one_hp_asura" and not CombatJuice.in_dojo_mode)
	var extra_cost := 22 if is_asura_trial else maxi(15, int(round(float(max_hp) * 0.15)))
	var payable := 0 if is_asura_trial else maxi(0, hp - 1)
	var sac := mini(extra_cost, payable)
	var shortfall := extra_cost - sac
	if sac > 0:
		hp -= sac
		rally_hp = minf(float(max_hp - hp), rally_hp + float(sac))
	_pact_had_rally = (rally_hp > 0.5)
	_blood_debt += maxi(15, shortfall)
	_pact_leverage = 2
	_pact_active_timer = maxf(_pact_active_timer, PACT_DURATION)
	_trigger_taunt_ticket()
	_extend_rally_hold(PACT_DURATION)
	_dash_cd = 0.0
	_skill1_cd = 0.0
	_gain_soul_flame(25.0)
	var effects := _get_effects_layer()
	CombatJuice.duck_bgm(0.32)
	CombatJuice.trigger_shockwave(global_position, 0.038, 0.34)
	CombatJuice.trigger_screen_impact(0.011, 0.35, 0.28)
	CombatJuice.shake(7.2, Vector2.UP)
	CombatJuice.play_sfx("blood_pact", 0.06, -1.0, false, 1.16)
	CombatJuice.spawn_ring_wave(global_position, 10.0, 118.0, Color(1.0, 0.14, 0.30, 0.98), 0.34, effects, 5.2, 1.0)
	var lv2_pct := 75 if CombatJuice.has_endless_affix("compound_greed") else 50
	CombatJuice.spawn_callout(global_position + Vector2(-24.0, -30.0), "★ 复利血契 Lv.2！+%d%%伤 · 双倍杠杆！" % lv2_pct, Color(1.0, 0.22, 0.42), effects)
	CombatJuice.add_style_points("compound_pact", 22.0)
	_flash_white(Color(1.0, 0.16, 0.32))
	_emit_stats()

func _clear_blood_debt(effects: Node) -> void:
	if _blood_debt <= 0:
		return
	_on_xmas_debt_cleared(effects)
	var was_compound := (_pact_leverage >= 2)
	_blood_debt = 0
	_pact_leverage = 0
	CombatJuice.unlock_achievement("debt_cleared")
	CombatJuice.set_blood_debt_state(false)
	var debt_cfg := CombatEventBus.get_debt_clear_config(self)
	var is_abs := CombatEventBus.can_trigger("absolution_cleave", self)
	_debt_bonus_amount = 0.40 if was_compound else (0.35 if is_abs else 0.20)
	_debt_bonus_timer = float(debt_cfg["bonus_dur"])
	if int(debt_cfg["heal_amount"]) > 0:
		heal(int(debt_cfg["heal_amount"]))
	var compound_souls := 16 if CombatJuice.has_endless_affix("compound_greed") else 8
	if was_compound:
		CombatJuice.unlock_achievement("compound_liquidator")
		_gain_soul_flame(25.0)
		CombatJuice.bonus_souls += compound_souls
		CombatJuice.add_style_points("compound_clear", 25.0)
	CombatEventBus.blood_debt_cleared.emit(self)
	if is_instance_valid(effects):
		var clr_msg := ("★ 复利清偿! +40%%伤 +%d魂" % compound_souls) if was_compound else ("★ 断罪清偿! +35%伤" if is_abs else "血债清偿! +20%伤")
		CombatJuice.spawn_callout(global_position + Vector2(0, -28), clr_msg, Color(1.0, 0.86, 0.30), effects)
	if is_abs:
		var shard_dmg := int(round(32.0 * _get_damage_mult()))
		var valid_targets: Array[Node2D] = []
		for sn in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(sn) and (sn as Node2D).global_position.distance_to(global_position) <= 160.0:
				valid_targets.append(sn as Node2D)
		if not valid_targets.is_empty():
			for si in range(4):
				var tgt: Node2D = valid_targets[si % valid_targets.size()]
				if not is_instance_valid(tgt):
					continue
				if is_instance_valid(effects):
					CombatJuice.spawn_blink_line(global_position, tgt.global_position, Color(1.0, 0.84, 0.28, 0.95), 5.0, 0.22, effects)
				tgt.take_damage(shard_dmg, Vector2(0.0, -70.0), true)
	_trigger_debt_clearance_nova(effects)

func _check_pact_completion(effects: Node) -> void:
	if _pact_active_timer <= 0.0:
		return
	if _pact_had_rally and rally_hp <= 0.5:
		_pact_had_rally = false
		if _blood_debt > 0:
			_clear_blood_debt(effects)
		if CombatEventBus.can_trigger("pact_overflow", self):
			CombatJuice.bonus_souls += 5
			if is_instance_valid(effects):
				CombatJuice.spawn_ring_wave(global_position, 10.0, 105.0, Color(1.0, 0.30, 0.46, 0.96), 0.30, effects, 4.2, 1.0)
				CombatJuice.spawn_callout(global_position + Vector2(0, -24), "血契汲满! +5魂", Color(1.0, 0.84, 0.28), effects)
			for node in get_tree().get_nodes_in_group("damageable"):
				if is_instance_valid(node) and (node as Node2D).global_position.distance_to(global_position) <= 105.0:
					var push_x := 1.0 if (node as Node2D).global_position.x >= global_position.x else -1.0
					node.take_damage(int(round(42.0 * _get_damage_mult())), Vector2(push_x * 165.0, -90.0), true)

func _try_shadow_swap() -> bool:
	var echoes := get_tree().get_nodes_in_group("shadow_echoes")
	var target_echo: Node2D = null
	for i in range(echoes.size() - 1, -1, -1):
		var e := echoes[i]
		if is_instance_valid(e) and bool(e.get("_armed")):
			target_echo = e as Node2D
			break
	if not is_instance_valid(target_echo):
		return false

	if _state == ActionState.ATTACK:
		_enter_state(ActionState.FREE)
	_trigger_ashen_metronome()
	var old_pos := global_position
	var new_pos := target_echo.global_position
	var effects := _get_effects_layer()
	target_echo.global_position = old_pos
	global_position = Vector2(clampf(new_pos.x, 30.0, CombatJuice.arena_right_x - 30.0), clampf(new_pos.y, 60.0, 312.0))
	velocity.y = minf(velocity.y, -40.0)
	_dash_cd = DASH_COOLDOWN * _get_cd_mult() * (0.65 if (is_blood_overdrive() and CombatEventBus.can_trigger("blood_bounty_hunter", self)) else 1.0) * (0.80 if has_relic("crimson_watch") else 1.0)
	if has_relic("crimson_watch"):
		_watch_crit_timer = maxf(_watch_crit_timer, 1.5)
	if weapon_id == "shadow_lance" and CombatJuice.get_weapon_mastery_level("shadow_lance") >= 3:
		_lance_crit_timer = 1.2
	_invuln_timer = maxf(_invuln_timer, 0.26)
	CombatJuice.play_sfx("dash", 0.16, -2.0)
	CombatJuice.spawn_blink_line(old_pos, global_position, Color(0.50, 0.92, 1.0, 0.95), 7.0, 0.24, effects)
	CombatJuice.spawn_ring_wave(global_position, 6.0, 38.0, Color(0.48, 0.92, 1.0, 0.92), 0.20, effects, 2.8, 1.0)

	# v39.0 Shadow Thread (残像剪影线): every swap slices enemy projectiles along the line & chips crossing enemies!
	var thread_vec := global_position - old_pos
	var thread_len_sq := maxf(1.0, thread_vec.length_squared())
	var sliced_proj := 0
	for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
		if not is_instance_valid(proj) or proj.is_queued_for_deletion() or not (proj is Node2D) or not proj.has_method("parry_destroy"):
			continue
		var p2d := proj as Node2D
		var pt := clampf((p2d.global_position - old_pos).dot(thread_vec) / thread_len_sq, 0.0, 1.0)
		var proj_pt := old_pos + thread_vec * pt
		if p2d.global_position.distance_to(proj_pt) <= 26.0:
			sliced_proj += 1
			_gain_soul_flame(6.0)
			if is_instance_valid(effects):
				CombatJuice.spawn_hit_sparks(p2d.global_position, Vector2.UP, Color(0.45, 0.96, 1.0), 8, effects)
			p2d.queue_free()
	if sliced_proj > 0:
		CombatJuice.play_sfx("parry_clang", 0.05, -4.0, false, 1.28)
		CombatJuice.add_style_points("shadow_thread_cut", 14.0 * float(sliced_proj))
		if is_instance_valid(effects):
			CombatJuice.spawn_callout(global_position + Vector2(-18, -28), "✦ 残像剪影 · 断弹 ×%d!" % sliced_proj, Color(0.48, 0.96, 1.0), effects)
		if CombatEventBus.can_trigger("phantom_razor", self) and is_instance_valid(effects):
			var razor_cnt := mini(sliced_proj, 3)
			for ri in range(razor_cnt):
				var r_wave := Node2D.new()
				r_wave.set_script(SWORD_WAVE_SCRIPT)
				r_wave.global_position = global_position + Vector2(facing * 18.0, -6.0 - float(ri) * 8.0)
				r_wave.set("direction", facing)
				r_wave.set("damage", int(round(44.0 * _get_damage_mult())))
				r_wave.set("wave_color", Color(1.0, 0.28, 0.42, 0.98))
				r_wave.set("homing", true)
				r_wave.set("apply_mark", true)
				effects.add_child(r_wave)
			CombatJuice.spawn_callout(global_position + Vector2(-24, -44), "★ 幻丝断刃 · 断弹反斩 ×%d!" % razor_cnt, Color(1.0, 0.88, 0.36), effects)

	# If Soul Flame >= 80%, unleash Crimson Soul Tether slashing every enemy between old_pos & new_pos!
	var tether_cfg := CombatEventBus.get_tether_config(self)
	var tether_req := float(tether_cfg["soul_req"])
	if soul_flame < tether_req:
		var thread_dmg := int(round(28.0 * _get_damage_mult()))
		var thread_hits := 0
		for node in get_tree().get_nodes_in_group("damageable"):
			if not _is_target_alive(node) or not (node is Node2D):
				continue
			var n2d := node as Node2D
			var nt := clampf((n2d.global_position - old_pos).dot(thread_vec) / thread_len_sq, 0.0, 1.0)
			var closest := old_pos + thread_vec * nt
			if n2d.global_position.distance_to(closest) <= 24.0:
				thread_hits += 1
				node.take_damage(thread_dmg, Vector2(0.0, -55.0), false)
				if _is_target_alive(node) and node.has_method("take_posture_damage"):
					node.take_posture_damage(12.0 * CombatEventBus.get_posture_mult(self))
		if thread_hits > 0 and is_instance_valid(effects):
			CombatJuice.spawn_callout(global_position + Vector2(-12, -20), "残像剪影线!", Color(0.50, 0.92, 1.0), effects)
		elif sliced_proj == 0 and is_instance_valid(effects):
			CombatJuice.spawn_callout(global_position, "噬影换位!", Color(0.48, 0.92, 1.0), effects)
	else:
		CombatJuice.spawn_blink_line(old_pos, global_position, Color(1.0, 0.26, 0.44, 0.98), 12.0, 0.30, effects)
		CombatJuice.spawn_callout(global_position, "噬影换位 · 猩红魂线!", Color(1.0, 0.38, 0.52), effects)
		CombatJuice.shake(5.5, (global_position - old_pos).normalized())
		CombatJuice.play_sfx("crit_impact", 0.08, -2.0)
		var seg_dmg := int(round(float(tether_cfg["base_dmg"]) * _get_damage_mult()))
		if float(tether_cfg["soul_refund"]) > 0.0:
			_gain_soul_flame(float(tether_cfg["soul_refund"]))
			_dash_cd *= 0.50
		if _pact_active_timer > 0.0 and CombatEventBus.can_trigger("crimson_web", self) and _pact_swap_extends < 2:
			_pact_swap_extends += 1
			_pact_active_timer += 1.0
			if rally_hp > 0.5:
				_recover_rally(rally_hp * 0.20)
		var seg_vec := global_position - old_pos
		var seg_len_sq := maxf(1.0, seg_vec.length_squared())
		for node in get_tree().get_nodes_in_group("damageable"):
			if not _is_target_alive(node):
				continue
			var n2d := node as Node2D
			var proj := clampf((n2d.global_position - old_pos).dot(seg_vec) / seg_len_sq, 0.0, 1.0)
			var closest := old_pos + seg_vec * proj
			if n2d.global_position.distance_to(closest) <= 34.0:
				var push_x := 1.0 if seg_vec.x >= 0.0 else -1.0
				node.take_damage(seg_dmg, Vector2(push_x * 160.0, -90.0), true)
				if _is_target_alive(node) and node.has_method("take_posture_damage"):
					node.take_posture_damage(26.0 * CombatEventBus.get_posture_mult(self))
				if _is_target_alive(node) and node.has_method("apply_soul_mark"):
					node.apply_soul_mark()
		if rally_hp > 0.5:
			_recover_rally(rally_hp * 0.50)
	_trigger_taunt_ticket()
	if bool(tether_cfg["void_blast"]):
		var blast_dmg := int(round(48.0 * _get_damage_mult()))
		CombatJuice.spawn_ring_wave(old_pos, 10.0, 78.0, Color(0.84, 0.36, 1.0, 0.96), 0.28, effects, 3.8, 1.0)
		for node in get_tree().get_nodes_in_group("damageable"):
			if _is_target_alive(node) and (node as Node2D).global_position.distance_to(old_pos) <= 78.0:
				node.take_damage(blast_dmg, Vector2(0.0, -80.0), true)
				if _is_target_alive(node) and node.has_method("apply_soul_mark"):
					node.apply_soul_mark()
	return true

func _exit_tree() -> void:
	if SettingsManager.skin_changed.is_connected(_apply_skin):
		SettingsManager.skin_changed.disconnect(_apply_skin)
	if CombatEventBus.boss_posture_broken.is_connected(_on_xmas_boss_broken):
		CombatEventBus.boss_posture_broken.disconnect(_on_xmas_boss_broken)

func _update_weapon_spirit() -> void:
	if not is_instance_valid(_weapon_spirit):
		return
	if hp <= 0 or _attack_timer > 0.0:
		_weapon_spirit.modulate.a = lerpf(_weapon_spirit.modulate.a, 0.0, 0.35)
		return
	var t_sec := float(Time.get_ticks_msec()) * 0.0042
	var target_pos := Vector2(-facing * 15.0, -23.0 + sin(t_sec) * 2.6)
	_weapon_spirit.position = _weapon_spirit.position.lerp(target_pos, 0.22)
	_weapon_spirit.flip_h = (facing < 0)
	_weapon_spirit.rotation = (-0.18 if facing > 0 else 0.18) + cos(t_sec * 0.85) * 0.07
	var target_alpha := 0.58 if SettingsManager.reduced_screen_fx else 0.86
	_weapon_spirit.modulate.a = lerpf(_weapon_spirit.modulate.a, target_alpha, 0.18)

func _sync_mastery_sheen() -> void:
	if current_weapon.is_empty():
		return
	var wid := String(current_weapon.get("id", ""))
	var ml := CombatJuice.get_weapon_mastery_level(wid)
	if is_instance_valid(_flash_mat):
		_flash_mat.set_shader_parameter("sheen_strength", 0.85 if ml >= 4 else (0.55 if ml >= 3 else 0.0))
	if is_instance_valid(_weapon_spirit):
		if _weapon_spirit_tex.has(wid):
			_weapon_spirit.texture = _weapon_spirit_tex[wid]
		var w_col: Color = current_weapon.get("color", Color(0.85, 0.88, 1.0))
		var tint := w_col.lerp(Color.WHITE, 0.38 if ml >= 3 else 0.20)
		_weapon_spirit.modulate = Color(tint.r, tint.g, tint.b, _weapon_spirit.modulate.a)

func _apply_skin(skin_id: String) -> void:
	var sk: Dictionary = SKIN_DATA.get_skin(skin_id)
	_skin_trail_color = sk["trail"]
	if is_instance_valid(_flash_mat):
		_flash_mat.set_shader_parameter("skin_enabled", 1.0 if bool(sk["enabled"]) else 0.0)
		_flash_mat.set_shader_parameter("skin_primary", sk["primary"])
		_flash_mat.set_shader_parameter("skin_accent", sk["accent"])

func has_relic(relic_id: String) -> bool:
	return relics.has(relic_id)

func grant_relic(relic_id: String) -> void:
	relics[relic_id] = true
	_emit_stats()

func on_hazard_triggered_relic() -> void:
	if hp <= 0:
		return
	if has_relic("xmas_nutcracker_key") and _xmas_nutcracker_cd <= 0.0 and not get_tree().get_nodes_in_group("enemies").is_empty():
		_xmas_nutcracker_cd = 4.0
		_skill1_cd = maxf(0.0, _skill1_cd * 0.82)
		_skill2_cd = maxf(0.0, _skill2_cd * 0.82)
		_dash_cd = maxf(0.0, _dash_cd * 0.82)
		_pact_cd = maxf(0.0, _pact_cd * 0.82)
		_air_slam_cd = maxf(0.0, _air_slam_cd * 0.82)
		_spawn_shadow_echo(global_position, Color(0.56, 0.94, 1.0, 0.78), true)
		var ef_nk := _get_effects_layer()
		if is_instance_valid(ef_nk):
			CombatJuice.spawn_callout(global_position + Vector2(-36, -42), "❄ 胡桃发条 -18%CD +残影", Color(0.96, 0.36, 0.44), ef_nk)
	if not has_relic("bell_shard") or _bell_shard_cd > 0.0:
		return
	if get_tree().get_nodes_in_group("enemies").is_empty():
		return
	_bell_shard_cd = 6.0
	if not _is_asura_trial_active():
		heal(8)
	_gain_soul_flame(15.0)
	var ef := _get_effects_layer()
	if is_instance_valid(ef):
		CombatJuice.spawn_callout(global_position + Vector2(-34, -30), "✦ 古钟碎片 +8血 +15魂焰", Color(1.0, 0.88, 0.42), ef)

func _trigger_taunt_ticket() -> void:
	if not has_relic("taunt_ticket") or hp <= 0 or _taunt_ticket_cd > 0.0:
		return
	_taunt_ticket_cd = 1.5
	_taunt_clash_buff = true
	var ef := _get_effects_layer()
	var p_dmg := 28.0 * CombatEventBus.get_posture_mult(self)
	for en in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(en) and (en is Node2D) and (en as Node2D).global_position.distance_to(global_position) <= 135.0:
			if en.has_method("take_posture_damage"):
				en.take_posture_damage(p_dmg)
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(global_position, 10.0, 128.0, Color(1.0, 0.88, 0.34, 0.90), 0.24, ef, 3.2, 1.0)
		CombatJuice.spawn_callout(global_position + Vector2(-18, -36), "挑衅当票 · 震势!", Color(1.0, 0.88, 0.34), ef)

func _trigger_pocket_belfry() -> void:
	var nearest: Node2D = null
	var best_d := 99999.0
	for en in get_tree().get_nodes_in_group("enemies"):
		if _is_target_alive(en) and (en is Node2D):
			var d := (en as Node2D).global_position.distance_to(global_position)
			if d < best_d:
				best_d = d
				nearest = en as Node2D
	if not is_instance_valid(nearest):
		return
	var strike_pos := nearest.global_position
	var ef := _get_effects_layer()
	var bell_dmg := int(round(68.0 * _get_damage_mult()))
	var bell_posture := 34.0 * CombatEventBus.get_posture_mult(self)
	CombatJuice.play_sfx("parry_clang", 0.04, -2.0, false, 0.58)
	CombatJuice.shake(5.0, Vector2.DOWN)
	if is_instance_valid(ef):
		CombatJuice.spawn_ground_pillar(strike_pos + Vector2(0, 12), 86.0, 36.0, Color(0.78, 0.62, 1.0, 0.88), 0.32, ef)
		CombatJuice.spawn_ring_wave(strike_pos, 10.0, 92.0, Color(0.82, 0.68, 1.0, 0.94), 0.28, ef, 4.0, 1.0)
		CombatJuice.spawn_callout(strike_pos + Vector2(-24, -34), "随身钟楼 · 幽魂古钟!", Color(0.84, 0.68, 1.0), ef)
	for node in get_tree().get_nodes_in_group("damageable"):
		if _is_target_alive(node) and (node is Node2D) and (node as Node2D).global_position.distance_to(strike_pos) <= 92.0:
			var dir_x := 1.0 if (node as Node2D).global_position.x >= strike_pos.x else -1.0
			node.take_damage(bell_dmg, Vector2(dir_x * 135.0, -95.0), true)
			if _is_target_alive(node) and node.has_method("take_posture_damage"):
				node.take_posture_damage(bell_posture)
	CombatEventBus.on_hazard_triggered(strike_pos, ef)

func get_dual_harmony_remaining() -> float:
	return _dual_harmony_timer

func reset_room_combat_limits() -> void:
	_aegis_forged_this_room = 0
	_portable_jar_cd = 0.0
	_taunt_clash_buff = false
	_taunt_ticket_cd = 0.0
	_belfry_timer = 4.0
	_inferno_zone_timer = 0.0
	_inferno_tick_timer = 0.0

func clear_transient_combat_states() -> void:
	_dual_harmony_timer = 0.0
	_switch_chain_count = 0
	_switch_chain_timer = 0.0
	_clash_chain_count = 0
	_clash_chain_timer = 0.0
	_mirror_instant_crit = false
	_clash_lock_timers.clear()
	chalice_frenzy_timer = 0.0
	_chalice_cd = 0.0
	_aegis_forge_cd = 0.0
	_aegis_forged_this_room = 0
	_harmony_echo_cd = 0.0
	_watch_crit_timer = 0.0
	_lance_crit_timer = 0.0
	_bell_shard_cd = 0.0
	_portable_jar_cd = 0.0
	_pact_leverage = 0
	_taunt_clash_buff = false
	_taunt_ticket_cd = 0.0
	_belfry_timer = 4.0
	_exec_domino_timer = 0.0
	_obsidian_fang_timer = 0.0
	_sky_refresh_cd = 0.0
	_debt_blade_cd = 0.0
	_resonance_timer = 0.0
	_resonance_cd = 0.0
	_xmas_frost_echo_cd = 0.0
	_xmas_krampus_lash_cd = 0.0
	_xmas_midnight_gift_cd = 0.0
	_xmas_sleigh_bell_cd = 0.0
	_xmas_sleigh_bell_timer = 0.0
	_xmas_sleigh_bell_charged = false
	_xmas_gingerbread_poise = 0.0
	_xmas_gingerbread_crit_timer = 0.0
	_xmas_nutcracker_cd = 0.0
	_xmas_gift_crit_timer = 0.0
	_xmas_switch_window = 0.0
	_switch_strike_cd = 0.0
	_echo_cd = 0.0
	_dash_cd = 0.0
	_skill1_cd = 0.0
	_skill2_cd = 0.0
	_air_slam_cd = 0.0
	_pact_cd = 0.0
	_inferno_zone_timer = 0.0
	_inferno_tick_timer = 0.0
	_debt_backfire_timer = 0.0
	_duo_immortal_cd = 0.0
	_duo_immortal_buff_timer = 0.0
	_duo_overflow_cd = 0.0
	_metronome_cd = 0.0
	_metronome_timer = 0.0
	_metronome_charged = false
	_kusari_lv4_timer = 0.0
	_jump_buffer_timer = 0.0
	_attack_buffer_timer = 0.0
	_dash_buffer_timer = 0.0
	_skill1_buffer_timer = 0.0
	_switch_buffer_timer = 0.0

func reset_for_new_loop() -> void:
	_undying_used = false
	_blood_debt = 0
	_debt_backfire_timer = 0.0
	_pact_active_timer = 0.0
	_pact_leverage = 0
	_debt_bonus_timer = 0.0
	_devour_fury_timer = 0.0
	_rally_recovered_cycle = 0.0
	_pact_had_rally = false
	rally_hp = 0.0
	soul_aegis_charges = 0
	clear_transient_combat_states()
	if is_instance_valid(_flash_mat):
		_flash_mat.set_shader_parameter("outline_color", Color(0.58, 0.90, 1.0, 0.55))
	_emit_stats()
func _on_xmas_dash_or_switch(is_switch: bool) -> void:
	if has_relic("xmas_sleigh_bell") and _xmas_sleigh_bell_cd <= 0.0:
		_xmas_sleigh_bell_cd = 2.5
		_xmas_sleigh_bell_timer = 2.0
		_xmas_sleigh_bell_charged = true
	if is_switch and CombatEventBus.can_trigger("xmas_frost_echo", self) and _xmas_frost_echo_cd <= 0.0:
		_xmas_frost_echo_cd = 4.0
		var ef := _get_effects_layer()
		if is_instance_valid(ef):
			CombatJuice.spawn_ring_wave(global_position, 10.0, 110.0, Color(0.56, 0.94, 1.0, 0.92), 0.28, ef, 3.6, 1.0)
			CombatJuice.spawn_callout(global_position + Vector2(-28, -32), "❄ 霜雪回响!", Color(0.56, 0.94, 1.0), ef)
		var f_dmg := int(round(32.0 * _get_damage_mult()))
		for node in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(node) and (node as Node2D).global_position.distance_to(global_position) <= 110.0:
				if node.has_method("take_damage"):
					node.take_damage(f_dmg, Vector2(facing * 90.0, -55.0), false)

func _on_xmas_parry_or_clash(pos: Vector2, target_node: Node, effects: Node) -> void:
	_xmas_parry_clash_count += 1
	if _xmas_parry_clash_count >= 8:
		CombatJuice.unlock_achievement("silent_bell")
	if SettingsManager.has_heat_pact("bitter_winter"):
		_gain_soul_flame(8.0)
		CombatJuice.bonus_souls += 5
	if is_instance_valid(effects):
		CombatJuice.spawn_hit_sparks(pos, Vector2(0, -1), Color(1.0, 0.90, 0.42), 10, effects)
		CombatJuice.spawn_hit_sparks(pos, Vector2(facing, -0.5), Color(0.56, 0.94, 1.0), 8, effects)
	if CombatEventBus.can_trigger("xmas_krampus_lash", self) and _xmas_krampus_lash_cd <= 0.0:
		_xmas_krampus_lash_cd = 1.8
		var lash_dmg := int(round(45.0 * _get_damage_mult()))
		if is_instance_valid(effects):
			CombatJuice.spawn_ring_wave(pos, 8.0, 74.0, Color(0.96, 0.24, 0.34, 0.92), 0.22, effects, 3.2, 1.0)
			CombatJuice.spawn_callout(pos + Vector2(-28, -32), "❄ 坎卜斯鞭挞!", Color(0.96, 0.28, 0.38), effects)
		var hit_list: Array = []
		if is_instance_valid(target_node):
			hit_list.append(target_node)
		else:
			for node in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(node) and (node as Node2D).global_position.distance_to(pos) <= 135.0:
					hit_list.append(node)
					break
		for tgt in hit_list:
			if is_instance_valid(tgt):
				if tgt.has_method("take_damage"):
					tgt.take_damage(lash_dmg, Vector2(facing * 120.0, -70.0), true)
				if is_instance_valid(tgt) and tgt.has_method("take_posture_damage"):
					tgt.take_posture_damage(18.0)
				if is_instance_valid(tgt) and tgt.has_method("apply_soul_mark"):
					tgt.apply_soul_mark()

func _on_xmas_execute(pos: Vector2, effects: Node) -> void:
	if SettingsManager.has_heat_pact("bitter_winter"):
		_gain_soul_flame(8.0)
		CombatJuice.bonus_souls += 5
	if is_instance_valid(effects):
		CombatJuice.spawn_hit_sparks(pos, Vector2(0, -1), Color(0.96, 0.22, 0.32), 12, effects)
		CombatJuice.spawn_hit_sparks(pos, Vector2(0, -0.8), Color(1.0, 0.86, 0.34), 10, effects)
	if CombatEventBus.can_trigger("xmas_mistletoe_pact", self) and (_pact_active_timer > 0.0 or _blood_debt > 0):
		if _blood_debt > 0:
			_blood_debt = maxi(0, int(round(float(_blood_debt) * 0.65)))
			if _blood_debt <= 0:
				_clear_blood_debt(effects)
		if _pact_active_timer > 0.0 and _xmas_mistletoe_extends < 2:
			_pact_active_timer += 2.0
			_xmas_mistletoe_extends += 1
			if is_instance_valid(effects):
				CombatJuice.spawn_callout(pos + Vector2(-32, -38), "❄ 槲寄生血契 +2s", Color(0.32, 0.90, 0.58), effects)
	if CombatEventBus.can_trigger("xmas_midnight_gift", self):
		trigger_xmas_midnight_gift(pos)
	if has_relic("xmas_frost_gingerbread"):
		_xmas_gingerbread_execs += 1
		if _xmas_gingerbread_execs >= 4:
			_xmas_gingerbread_execs = 0
			if _is_asura_trial_active():
				soul_aegis_charges = mini(2, soul_aegis_charges + 1)
				_xmas_gingerbread_crit_timer = 4.0
				if is_instance_valid(effects):
					CombatJuice.spawn_callout(global_position + Vector2(-34, -34), "❄ 冰霜姜饼 +1魂珠 +25%暴伤", Color(0.92, 0.68, 0.38), effects)
				_emit_stats()
			else:
				heal(12)
				rally_hp = minf(float(max_hp - hp), rally_hp + 12.0)
				_xmas_gingerbread_poise = 4.0
				if is_instance_valid(effects):
					CombatJuice.spawn_callout(global_position + Vector2(-32, -34), "❄ 冰霜姜饼 +12血 4s霸体", Color(0.92, 0.68, 0.38), effects)

func _on_xmas_boss_broken(_boss: Node, pos: Vector2) -> void:
	if not has_relic("xmas_frost_gingerbread") or hp <= 0:
		return
	var ef := _get_effects_layer()
	if _is_asura_trial_active():
		soul_aegis_charges = mini(2, soul_aegis_charges + 1)
		_xmas_gingerbread_crit_timer = 4.0
		if is_instance_valid(ef):
			CombatJuice.spawn_callout(pos + Vector2(-36, -38), "❄ 冰霜姜饼 +1魂珠 +25%暴伤", Color(0.92, 0.68, 0.38), ef)
	else:
		heal(12)
		rally_hp = minf(float(max_hp - hp), rally_hp + 12.0)
		_xmas_gingerbread_poise = 4.0
		if is_instance_valid(ef):
			CombatJuice.spawn_callout(pos + Vector2(-36, -38), "❄ 冰霜姜饼 +12血 4s霸体", Color(0.92, 0.68, 0.38), ef)
	_emit_stats()

func _on_xmas_debt_cleared(effects: Node) -> void:
	_xmas_mistletoe_extends = 0
	if not CombatEventBus.can_trigger("xmas_mistletoe_pact", self):
		return
	var nova_dmg := int(round(42.0 * _get_damage_mult()))
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(global_position, 10.0, 130.0, Color(0.30, 0.90, 0.56, 0.92), 0.30, effects, 4.0, 1.0)
		CombatJuice.spawn_callout(global_position + Vector2(-34, -36), "❄ 槲寄生霜血爆裂!", Color(0.32, 0.92, 0.58), effects)
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and (node as Node2D).global_position.distance_to(global_position) <= 130.0:
			if node.has_method("take_damage"):
				node.take_damage(nova_dmg, Vector2(facing * 120.0, -80.0), true)

func trigger_xmas_midnight_gift(pos: Vector2) -> void:
	if _xmas_midnight_gift_cd > 0.0:
		return
	_xmas_midnight_gift_cd = 3.5
	var ef := _get_effects_layer()
	CombatJuice.play_sfx("gift_burst", 0.06, -1.5)
	var g_dmg := int(round(65.0 * _get_damage_mult()))
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(pos, 10.0, 118.0, Color(1.0, 0.84, 0.32, 0.95), 0.30, ef, 4.4, 1.0)
		CombatJuice.spawn_hit_sparks(pos, Vector2(0, -1), Color(0.96, 0.24, 0.34), 16, ef)
		CombatJuice.spawn_hit_sparks(pos, Vector2(0, -1), Color(1.0, 0.88, 0.38), 12, ef)
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and (node as Node2D).global_position.distance_to(pos) <= 118.0:
			var px := 1.0 if (node as Node2D).global_position.x >= pos.x else -1.0
			if node.has_method("take_damage"):
				node.take_damage(g_dmg, Vector2(px * 150.0, -110.0), true)
			if is_instance_valid(node) and node.has_method("take_posture_damage"):
				node.take_posture_damage(24.0 * CombatEventBus.get_posture_mult(self))
	var roll := RunRng.combat().randi() % 3
	var gift_txt := ""
	if roll == 0:
		_gain_soul_flame(20.0)
		gift_txt = "★ 午夜血礼! +20魂焰"
	elif roll == 1:
		_skill1_cd = maxf(0.0, _skill1_cd * 0.80)
		_skill2_cd = maxf(0.0, _skill2_cd * 0.80)
		_dash_cd = maxf(0.0, _dash_cd * 0.80)
		gift_txt = "★ 午夜血礼! -20%冷却"
	else:
		_xmas_gift_crit_timer = 3.0
		gift_txt = "★ 午夜血礼! 3s必暴"
	if is_instance_valid(ef):
		CombatJuice.spawn_callout(pos + Vector2(-36, -34), gift_txt, Color(1.0, 0.88, 0.36), ef)
