extends Node2D

const SKELETON_SCRIPT := preload("res://scripts/enemy_skeleton.gd")
const ARCHER_SCRIPT := preload("res://scripts/enemy_archer.gd")
const EYEBALL_SCRIPT := preload("res://scripts/enemy_eyeball.gd")
const BOSS_SCRIPT := preload("res://scripts/enemy_boss.gd")
const WRAITH_SCRIPT := preload("res://scripts/enemy_wraith.gd")
const NECRO_SCRIPT := preload("res://scripts/enemy_necromancer.gd")
const SHIELD_KNIGHT_SCRIPT := preload("res://scripts/enemy_shield_knight.gd")
const RUNEMANCER_SCRIPT := preload("res://scripts/enemy_runemancer.gd")
const ABYSS_LORD_SCRIPT := preload("res://scripts/enemy_abyss_lord.gd")
const MIRROR_SELF_SCRIPT := preload("res://scripts/enemy_mirror_self.gd")
const SHADOW_HOUND_SCRIPT := preload("res://scripts/enemy_shadow_hound.gd")
const BLOOD_CANTOR_SCRIPT := preload("res://scripts/enemy_blood_cantor.gd")
const CODEX_DATA := preload("res://scripts/data/codex_data.gd")
const LOC := preload("res://scripts/data/loc_data.gd")
const BG_DUNGEON := preload("res://assets/sprites/xmas/bg_dungeon_xmas.png")
const BG_BLOODMOON := preload("res://assets/sprites/xmas/bg_bloodmoon_xmas.png")
const BG_ABYSS := preload("res://assets/sprites/xmas/bg_abyss_xmas.png")
const PARALLAX_DUNGEON := preload("res://assets/sprites/xmas/parallax_dungeon_mid_xmas.png")
const PARALLAX_BLOOD := preload("res://assets/sprites/xmas/parallax_blood_mid_xmas.png")
const PARALLAX_ABYSS := preload("res://assets/sprites/xmas/parallax_abyss_mid_xmas.png")
const SKIN_DATA := preload("res://scripts/data/skin_data.gd")
const BOON_MANAGER := preload("res://scripts/boon_manager.gd")
const TILE_STONE := preload("res://assets/sprites/xmas/tile_stone_xmas.png")
const TILE_PLAT := preload("res://assets/sprites/xmas/tile_platform_xmas.png")
const PORTAL_TEX := preload("res://assets/sprites/portal_gate.png")
const CRUMBLING_PLAT_SCRIPT := preload("res://scripts/crumbling_platform.gd")
const SPIKES_SCRIPT := preload("res://scripts/hazard_spikes.gd")
const CHANDELIER_SCRIPT := preload("res://scripts/hanging_chandelier.gd")
const BLOOD_BRAZIER_SCRIPT := preload("res://scripts/hazard_blood_brazier.gd")
const STONE_PILLAR_SCRIPT := preload("res://scripts/hazard_stone_pillar.gd")
const IRON_GATE_SCRIPT := preload("res://scripts/hazard_iron_gate.gd")
const BLOOD_BOUNTY_SCRIPT := preload("res://scripts/blood_bounty_mark.gd")
const SCREEN_FX_SHADER := preload("res://shaders/screen_fx.gdshader")
const MODAL_UI := preload("res://scripts/ui/modal_controller.gd")
const PROP_TORCH := preload("res://assets/sprites/xmas/prop_candycane_torch.png")
const PROP_BANNER := preload("res://assets/sprites/prop_gothic_banner.png")
const PROP_FG_PILLAR := preload("res://assets/sprites/xmas/prop_fg_pillar_xmas.png")
const PROP_RUBBLE := preload("res://assets/sprites/prop_rubble_decal.png")
const PROP_PAWN_SCALE := preload("res://assets/sprites/prop_pawn_scale.png")
const PROP_PAWN_CURTAIN := preload("res://assets/sprites/prop_pawn_curtain.png")
const PROP_FORGE_ANVIL := preload("res://assets/sprites/prop_forge_anvil.png")
const PROP_RELIC_PEDESTAL := preload("res://assets/sprites/xmas/prop_gift_chest.png")
const ANCIENT_BELL_SCRIPT := preload("res://scripts/hazard_ancient_bell.gd")
const BLOOD_CRYSTAL_SCRIPT := preload("res://scripts/hazard_blood_crystal.gd")
const VOID_RIFT_SCRIPT := preload("res://scripts/hazard_void_rift.gd")
const CURSED_SHRINE_SCRIPT := preload("res://scripts/hazard_cursed_shrine.gd")
const GIFT_BOX_SCRIPT := preload("res://scripts/hazard_gift_box.gd")
const XMAS_EVENT := preload("res://scripts/data/xmas_event_data.gd")
const MIRROR_WATER_SHADER := preload("res://shaders/mirror_water.gdshader")
const AURORA_SHADER := preload("res://shaders/aurora_curtain.gdshader")
const PROP_BONE_TREE := preload("res://assets/sprites/xmas/prop_bone_tree.png")
const PROP_GARLAND_0 := preload("res://assets/sprites/xmas/prop_blood_garland_0.png")
const PROP_GARLAND_1 := preload("res://assets/sprites/xmas/prop_blood_garland_1.png")
const PROP_SNOW_FLAKE := preload("res://assets/sprites/xmas/prop_snow_flake.png")

@onready var player: Player = $Player
@onready var enemy_container: Node2D = $EnemyContainer
@onready var effects_layer: Node2D = $EffectsLayer
@onready var hud: CanvasLayer = $HUD
@onready var training_dummy: Node2D = $TrainingDummy

var ROOMS: Array = ChapterData.CAMPAIGN_ROOMS
@onready var background: Sprite2D = $Background

var _game_started: bool = false
var _current_room: int = 0
var _room_cleared: bool = false
var _portal_choices: Array = []
var _room_geometry: Node2D = null
var _next_route_mod: String = "normal"
var _active_route_mod: String = "normal"
var _pending_boon_picks: int = 0
var _victory_delay_timer: float = -1.0
var _portal_grace_timer: float = 0.0
var _portal_intel_card: Panel = null
var _portal_intel_title: Label = null
var _portal_intel_body: Label = null
var _boon_input_guard: float = 0.0

var _title_modal: Control = null
var _altar_modal: Control = null
var _settings_modal: Control = null
var _rebind_modal: Control = null
var _boon_modal: Control = null
var _pause_modal: Control = null
var _end_modal: Control = null
var _xmas_gift_modal: Control = null
var _xmas_gift_opened_this_run: bool = false
var _xmas_krampus_curse_next: bool = false
var _xmas_naughty_bell_timer: float = -1.0
var _xmas_naughty_frenzy_timer: float = 0.0
var _xmas_naughty_warned: bool = false
var _current_choices: Array = []

# Key rebind capture state
var _listening_action: String = ""
var _listening_return_to: String = "title"
var _listening_btn: Button = null

# Atmospheric 2D Lighting & Post-FX
var _canvas_mod: CanvasModulate = null
var _torch_lights: Array[PointLight2D] = []
var _god_rays_root: Node2D = null
var _ground_fog_rect: TextureRect = null
var _current_act: int = 1
var _ember_particles: CPUParticles2D = null
var _snow_fg_particles: CPUParticles2D = null
var _aurora_rect: ColorRect = null
var _aurora_mat: ShaderMaterial = null
var _decor_garlands: Array[Sprite2D] = []
var _garland_blink_t: float = 0.0
var _garland_frame: int = 0
var _screen_fx_mat: ShaderMaterial = null
var _low_hp_flag: bool = false

# HUD Elements
var _hp_rally_fill: ColorRect
var _hp_lag_fill: ColorRect
var _hp_fill: ColorRect
var _hp_lag_tween: Tween = null
var _last_hp_ratio: float = 1.0
var _hp_label: Label
var _status_buff_label: Label
var _flame_fill: ColorRect
var _flame_label: Label
var _room_label: Label
var _room_sub_label: Label
var _combo_label: Label
var _style_rank_root: Control = null
var _style_rank_letter: Label = null
var _style_rank_title: Label = null
var _style_rank_fill: ColorRect = null
var _last_style_tier: int = -1
var _style_rank_tween: Tween = null
var _active_room_is_boss: bool = false
var _debt_collector_room_active: bool = false
var _boon_session_excluded: Array = []
var _run_history_recorded: bool = false
var _cursed_trial_active: bool = false
var _cursed_trial_timer: float = 0.0
var _dojo_all_relics: bool = false
var _exec_prompt: Label
var _cd_labels: Dictionary = {}
var _cd_overlays: Dictionary = {}
var _boon_list_label: Label
var _weapon_label: Label
var _hint_label: Label
var _current_weapon_name: String = "断魂大剑"
var _current_weapon_color: Color = Color(1.0, 0.78, 0.32)

# Boss HUD
var _boss_bar_root: Control
var _boss_hp_lag_fill: ColorRect
var _boss_posture_fill: ColorRect
var _active_boss: Node = null
var _settings_win_btn: Button = null
var _parallax_mid: Sprite2D = null
var _background_ext: Sprite2D = null
var _parallax_mid_ext: Sprite2D = null
var _ambient_particles: CPUParticles2D = null
var _pawnshop_modal: Control = null
var _endless_loop: int = 1
var _codex_modal: Control = null
var _heat_modal: Control = null
var _in_pawnshop_room: bool = false
var _room_is_soul_vault: bool = false
var _pawnshop_traded: bool = false
var _pending_wave2: Array = []
var _memory_shards: int = 0
var _shard_collected_acts: Dictionary = {}
var _active_room_act: int = 1
var _in_secret_act4: bool = false
var _rebind_cancel_guard: bool = false
var _blood_moon_deals: int = 0
var _act3_souls_paid: bool = false
var _current_layout_id: String = "flat"
var _fade_rect: ColorRect = null
var _fade_tween: Tween = null
var _env_mod_tween: Tween = null
var _reloading_scene: bool = false
var _last_ghost_split_txt: String = ""
var _last_ghost_split_col: Color = Color(-1.0, -1.0, -1.0, -1.0)
var _fg_parallax_root: Node2D = null
var _room_decor_root: Node2D = null
var _decor_banners: Array[Sprite2D] = []
var _pawnshop_debt_owed: bool = false
var _pawnshop_heist_used: bool = false
var _in_boss_rush: bool = false
var _boss_rush_idx: int = 0
var _forge_modal: Control = null
var _relic_modal: Control = null
var _relic_choices: Array = []
var _relic_input_guard: float = 0.0
var _title_guide_label: Label = null
var _mastery_modal: Control = null
var _history_modal: Control = null
var _history_body: RichTextLabel = null
var _receipt_modal: Control = null
var _receipt_body: RichTextLabel = null
var _dojo_elite_idx: int = 0
var _dojo_duo_idx: int = -1
var _in_dojo_mode: bool = false
var _dojo_inf_flame: bool = false
var _dojo_hud_label: Label = null
var _dojo_dmg_events: Array = []
var _dojo_combo_dmg: int = 0
var _dojo_best_hit: int = 0
var _dojo_combo_idle: float = 0.0
var _in_forge_room: bool = false
var _forge_used: bool = false
var _blood_rain_particles: CPUParticles2D = null
var _player_mirror_spr: Sprite2D = null
var _boss_mirror_spr: Sprite2D = null
var _mirror_water_mat: ShaderMaterial = null
var _moon_event_countdown: float = -1.0
var _moon_event_active_timer: float = 0.0
var _moon_event_warned: bool = false
var _blood_lightning_timer: float = 11.0
var _ghost_runner: GhostRunner = null
var _ghost_split_label: Label = null
var _boss_hp_fill: ColorRect
var _boss_lag_tween: Tween = null
var _last_boss_ratio: float = 1.0
var _boss_name_label: Label
var _boon_reroll_count: int = 0
var _boon_miss_streak: int = 0
var _pawn_awaken_count: int = 0
var _rebind_toast: String = ""
var _rebind_focus_action: String = ""
var _heat_focus_pid: String = ""
var _codex_body: RichTextLabel = null
var _pause_build_body: RichTextLabel = null
var _combat_hud_root: Control = null
var _next_void_altar_asura_boost: bool = false
var _void_altar_asura_hp_boost: bool = false
var _act3_ghost_result: Dictionary = {}

func _ready() -> void:
	effects_layer.add_to_group("effects_layer")
	hud.add_to_group("hud_layer")
	hud.layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_to_group("hud_layer")
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	enemy_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	effects_layer.process_mode = Node.PROCESS_MODE_PAUSABLE
	_endless_loop = 1
	CombatJuice.endless_loop = 1
	CombatJuice.reset_run_counters()

	_room_geometry = Node2D.new()
	_room_geometry.name = "RoomGeometry"
	_room_geometry.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_room_geometry)
	_build_visual_tiles()
	_build_atmosphere_and_lighting()
	_build_screen_post_fx()
	_build_hud()

	player.stats_updated.connect(_on_player_stats_updated)
	player.player_died.connect(_on_player_died)
	player.weapon_changed.connect(_on_weapon_changed)
	CombatJuice.combo_changed.connect(_on_combo_changed)
	CombatJuice.style_rank_changed.connect(_on_style_rank_changed)
	SettingsManager.bindings_changed.connect(_refresh_dynamic_key_prompts)
	SettingsManager.input_device_changed.connect(_on_input_device_changed)
	SettingsManager.settings_changed.connect(_on_settings_changed)
	CombatJuice.warmup(effects_layer)
	if not CombatEventBus.boss_phase2_entered.is_connected(_on_boss_phase2_entered):
		CombatEventBus.boss_phase2_entered.connect(_on_boss_phase2_entered)
	_background_ext = Sprite2D.new()
	_background_ext.texture = BG_DUNGEON
	_background_ext.centered = false
	_background_ext.flip_h = true
	_background_ext.position = Vector2(656, -16)
	_background_ext.z_index = -10
	_background_ext.visible = false
	add_child(_background_ext)

	_parallax_mid = Sprite2D.new()
	_parallax_mid.texture = PARALLAX_DUNGEON
	_parallax_mid.position = Vector2(320, 180)
	_parallax_mid.z_index = -5
	add_child(_parallax_mid)

	_parallax_mid_ext = Sprite2D.new()
	_parallax_mid_ext.texture = PARALLAX_DUNGEON
	_parallax_mid_ext.flip_h = true
	_parallax_mid_ext.position = Vector2(1024, 180)
	_parallax_mid_ext.z_index = -5
	_parallax_mid_ext.visible = false
	add_child(_parallax_mid_ext)
	_ambient_particles = CPUParticles2D.new()
	_ambient_particles.position = Vector2(320, 20)
	_ambient_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ambient_particles.emission_rect_extents = Vector2(330, 16)
	_ambient_particles.amount = 26
	_ambient_particles.lifetime = 4.6
	_ambient_particles.gravity = Vector2(-12, 22)
	_ambient_particles.initial_velocity_min = 4.0
	_ambient_particles.initial_velocity_max = 14.0
	_ambient_particles.scale_amount_min = 1.5
	_ambient_particles.scale_amount_max = 3.0
	_ambient_particles.color = Color(0.55, 0.78, 1.0, 0.35)
	_ambient_particles.z_index = -2
	_ambient_particles.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ambient_particles)
	_setup_foreground_and_decor()
	_ghost_runner = GhostRunner.new()
	add_child(_ghost_runner)
	CombatJuice.play_bgm_track("bgm_title", 0.5)

	_refresh_dynamic_key_prompts()
	_show_title_screen()

func _exit_tree() -> void:
	if CombatJuice.combo_changed.is_connected(_on_combo_changed):
		CombatJuice.combo_changed.disconnect(_on_combo_changed)
	if CombatJuice.style_rank_changed.is_connected(_on_style_rank_changed):
		CombatJuice.style_rank_changed.disconnect(_on_style_rank_changed)
	if CombatEventBus.boss_phase2_entered.is_connected(_on_boss_phase2_entered):
		CombatEventBus.boss_phase2_entered.disconnect(_on_boss_phase2_entered)
	if SettingsManager.bindings_changed.is_connected(_refresh_dynamic_key_prompts):
		SettingsManager.bindings_changed.disconnect(_refresh_dynamic_key_prompts)
	if SettingsManager.input_device_changed.is_connected(_on_input_device_changed):
		SettingsManager.input_device_changed.disconnect(_on_input_device_changed)
	if SettingsManager.settings_changed.is_connected(_on_settings_changed):
		SettingsManager.settings_changed.disconnect(_on_settings_changed)
	CombatJuice.reset_scene_refs()

func _on_settings_changed() -> void:
	if is_instance_valid(_settings_win_btn):
		_settings_win_btn.text = LOC.tf("disp_fmt", [SettingsManager.get_window_mode_name()])

func _on_input_device_changed(_is_pad: bool) -> void:
	_refresh_dynamic_key_prompts()

func _build_atmosphere_and_lighting() -> void:
	AtmosphereController.build_atmosphere_and_lighting(self)
	_build_xmas_atmosphere()

func _build_xmas_atmosphere() -> void:
	_aurora_rect = ColorRect.new()
	_aurora_rect.position = Vector2(0, 0)
	_aurora_rect.size = Vector2(1280, 170)
	_aurora_rect.z_index = -6
	_aurora_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aurora_mat = ShaderMaterial.new()
	_aurora_mat.shader = AURORA_SHADER
	_aurora_mat.set_shader_parameter("intensity", 0.55)
	_aurora_rect.material = _aurora_mat
	_aurora_rect.visible = false
	add_child(_aurora_rect)

	_snow_fg_particles = CPUParticles2D.new()
	_snow_fg_particles.texture = PROP_SNOW_FLAKE
	_snow_fg_particles.position = Vector2(640, -16)
	_snow_fg_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_snow_fg_particles.emission_rect_extents = Vector2(720, 10)
	_snow_fg_particles.direction = Vector2(-0.28, 1.0)
	_snow_fg_particles.spread = 18.0
	_snow_fg_particles.gravity = Vector2(-6.0, 26.0)
	_snow_fg_particles.initial_velocity_min = 24.0
	_snow_fg_particles.initial_velocity_max = 58.0
	_snow_fg_particles.lifetime = 8.5
	_snow_fg_particles.preprocess = 4.0
	_snow_fg_particles.amount = 16 if SettingsManager.reduced_screen_fx else 48
	_snow_fg_particles.scale_amount_min = 0.7
	_snow_fg_particles.scale_amount_max = 1.4
	_snow_fg_particles.color = Color(0.88, 0.95, 1.0, 0.72)
	_snow_fg_particles.z_index = 28
	_snow_fg_particles.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_snow_fg_particles)

func _apply_festive_accessibility() -> void:
	if is_instance_valid(_snow_fg_particles):
		_snow_fg_particles.amount = 16 if SettingsManager.reduced_screen_fx else 48
		_snow_fg_particles.modulate.a = 0.55 if SettingsManager.reduced_screen_fx else 0.85
	if is_instance_valid(_aurora_rect):
		_aurora_rect.visible = (_current_act >= 3) and not SettingsManager.reduced_screen_fx
	var base_frost := 0.16 if _current_act == 1 else (0.26 if _current_act == 2 else 0.38)
	CombatJuice.set_screen_frost(base_frost)

func _build_screen_post_fx() -> void:
	AtmosphereController.build_screen_post_fx(self, SCREEN_FX_SHADER)

func _safe_reload_scene() -> void:
	if _reloading_scene:
		return
	_reloading_scene = true
	CombatJuice.cancel_hitstop()
	CombatJuice.pawn_vision_active = false
	CombatJuice.pawn_time_active = false
	CombatJuice.run_pawn_contracts.clear()
	CombatJuice._last_vig_mode = -1
	SettingsManager.stop_gamepad_vibration()
	get_tree().paused = false
	get_tree().reload_current_scene()

func _apply_act_atmosphere(act_num: int) -> void:
	AtmosphereController.apply_act_atmosphere(self, act_num)
	_apply_festive_accessibility()

func _has_sub_modal() -> bool:
	return (is_instance_valid(_altar_modal) and _altar_modal.visible) \
		or (is_instance_valid(_settings_modal) and _settings_modal.visible) \
		or (is_instance_valid(_rebind_modal) and _rebind_modal.visible) \
		or (is_instance_valid(_pawnshop_modal) and _pawnshop_modal.visible) \
		or (is_instance_valid(_codex_modal) and _codex_modal.visible) \
		or (is_instance_valid(_heat_modal) and _heat_modal.visible) \
		or (is_instance_valid(_forge_modal) and _forge_modal.visible) \
		or (is_instance_valid(_mastery_modal) and _mastery_modal.visible) \
		or (is_instance_valid(_history_modal) and _history_modal.visible) \
		or (is_instance_valid(_receipt_modal) and _receipt_modal.visible)

func _process(delta: float) -> void:
	if is_instance_valid(_parallax_mid) and is_instance_valid(player):
		var target_px := 320.0 - (player.global_position.x - 320.0) * 0.08
		if CombatJuice.arena_right_x > 660.0:
			target_px = 320.0 + (player.global_position.x - 320.0) * 0.14
		_parallax_mid.position.x = lerpf(_parallax_mid.position.x, target_px, minf(1.0, delta * 5.0))
		if is_instance_valid(_parallax_mid_ext):
			_parallax_mid_ext.position.x = _parallax_mid.position.x + 704.0
	if is_instance_valid(_fg_parallax_root) and is_instance_valid(player):
		var fg_target_x := -(player.global_position.x - 320.0) * 0.22
		_fg_parallax_root.position.x = lerpf(_fg_parallax_root.position.x, fg_target_x, minf(1.0, delta * 6.0))
	if is_instance_valid(_boss_bar_root) and _boss_bar_root.visible and is_instance_valid(_active_boss) and _active_boss.has_method("get_posture_ratio") and is_instance_valid(_boss_posture_fill):
		var pr: float = _active_boss.get_posture_ratio()
		_boss_posture_fill.size.x = 316.0 * pr
		_boss_posture_fill.color = Color(1.0, 0.94, 0.38) if _active_boss.is_staggered() else Color(0.95, 0.72, 0.20)
	var t := Time.get_ticks_msec() * 0.001
	if is_instance_valid(_player_mirror_spr):
		var show_m := CombatJuice.mirror_walls_active and is_instance_valid(player) and is_instance_valid(player.sprite)
		_player_mirror_spr.visible = show_m
		if show_m:
			_player_mirror_spr.texture = player.sprite.texture
			_player_mirror_spr.flip_h = player.sprite.flip_h
			_player_mirror_spr.scale = player.sprite.scale
			_player_mirror_spr.offset = player.sprite.offset
			_player_mirror_spr.global_position = Vector2(player.global_position.x, 336.0 + maxf(0.0, 326.0 - player.global_position.y) * 0.35)
	if is_instance_valid(_boss_mirror_spr):
		var b_dead := bool(_active_boss.get("_is_dead")) if (is_instance_valid(_active_boss) and _active_boss.get("_is_dead") != null) else false
		var b_spr: Sprite2D = _active_boss.get("_sprite") if (CombatJuice.mirror_walls_active and is_instance_valid(_active_boss) and not b_dead and _active_boss.get("_sprite") is Sprite2D) else null
		_boss_mirror_spr.visible = is_instance_valid(b_spr)
		if is_instance_valid(b_spr):
			_boss_mirror_spr.texture = b_spr.texture
			_boss_mirror_spr.flip_h = b_spr.flip_h
			_boss_mirror_spr.scale = b_spr.scale
			_boss_mirror_spr.offset = b_spr.offset
			_boss_mirror_spr.global_position = Vector2((_active_boss as Node2D).global_position.x, 336.0 + maxf(0.0, 326.0 - (_active_boss as Node2D).global_position.y) * 0.35)
	for bi in range(_decor_banners.size()):
		var bspr := _decor_banners[bi]
		if is_instance_valid(bspr):
			bspr.skew = sin(t * 2.1 + float(bi) * 1.4) * 0.08
	var cam_cx := clampf(player.global_position.x, 320.0, maxf(320.0, CombatJuice.arena_right_x - 320.0)) if is_instance_valid(player) else 320.0
	for i in range(_torch_lights.size()):
		var l := _torch_lights[i]
		var in_view := l.position.x <= CombatJuice.arena_right_x + 40.0 and absf(l.position.x - cam_cx) <= 440.0
		l.visible = in_view
		if not in_view:
			continue
		var phase := float(i) * 1.37
		var flick := 0.25 if SettingsManager.reduced_screen_fx else 1.0
		l.energy = 1.02 + (sin(t * 6.5 + phase) * 0.10 + sin(t * 14.2 + phase * 2.0) * 0.05) * flick
		l.texture_scale = 1.62 + sin(t * 5.2 + phase) * 0.07 * flick
	if _game_started and not get_tree().paused and not _room_cleared and not _active_room_is_boss and not _in_forge_room and not _in_pawnshop_room:
		if _xmas_naughty_bell_timer > 0.0:
			_xmas_naughty_bell_timer -= delta
			if not _xmas_naughty_warned and _xmas_naughty_bell_timer <= 3.0 and _xmas_naughty_bell_timer > 0.0:
				_xmas_naughty_warned = true
				if is_instance_valid(player) and is_instance_valid(effects_layer):
					CombatJuice.spawn_callout(player.global_position + Vector2(-42, -44), "❄ 霜钟将鸣 (3s)...", Color(0.68, 0.92, 1.0), effects_layer)
			if _xmas_naughty_bell_timer <= 0.0:
				_xmas_naughty_frenzy_timer = 8.0
				CombatJuice.blood_moon_frenzy_active = true
				CombatJuice.play_sfx("bell_toll", 0.04, -1.0)
				CombatJuice.shake(4.0, Vector2.UP)
				if is_instance_valid(player) and is_instance_valid(effects_layer):
					CombatJuice.spawn_callout(player.global_position + Vector2(-56, -46), "❄ 坎卜斯霜钟响起！8秒高伤互博！", Color(1.0, 0.36, 0.42), effects_layer)
		if _xmas_naughty_frenzy_timer > 0.0:
			_xmas_naughty_frenzy_timer -= delta
			if _xmas_naughty_frenzy_timer <= 0.0:
				CombatJuice.blood_moon_frenzy_active = false
	if not _decor_garlands.is_empty() and not SettingsManager.reduced_screen_fx:
		_garland_blink_t += delta
		if _garland_blink_t >= 0.55:
			_garland_blink_t = 0.0
			_garland_frame = 1 - _garland_frame
			var gtex := PROP_GARLAND_1 if _garland_frame == 1 else PROP_GARLAND_0
			for gs in _decor_garlands:
				if is_instance_valid(gs):
					gs.texture = gtex

	# Vignette intensity/color is managed centrally by CombatJuice (Blood-Debt + Low-HP synesthesia)

	if _listening_action != "":
		return
	var kb_nav := Input.is_action_just_pressed("ui_up") or Input.is_action_just_pressed("ui_down") or Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_right") or Input.is_action_just_pressed("ui_accept")
	if SettingsManager.using_gamepad or kb_nav:
		for m_root in [_receipt_modal, _rebind_modal, _settings_modal, _heat_modal, _mastery_modal, _altar_modal, _pawnshop_modal, _forge_modal, _boon_modal, _relic_modal, _xmas_gift_modal, _pause_modal, _end_modal, _history_modal, _codex_modal, _title_modal]:
			if is_instance_valid(m_root) and m_root.visible:
				if (m_root == _boon_modal and _boon_input_guard > 0.0) or (m_root == _relic_modal and _relic_input_guard > 0.0):
					break
				var first_b := _find_first_focusable_button(m_root)
				if is_instance_valid(first_b):
					MODAL_UI.ensure_modal_focus(m_root, first_b)
				break

	if is_instance_valid(_receipt_modal) and _receipt_modal.visible and is_instance_valid(_receipt_body):
		var r_scroll := Input.get_axis("ui_up", "ui_down")
		if absf(r_scroll) > 0.1:
			var r_sb := _receipt_body.get_v_scroll_bar()
			if is_instance_valid(r_sb):
				r_sb.value = clampf(r_sb.value + r_scroll * 220.0 * delta, 0.0, maxf(0.0, r_sb.max_value - r_sb.page))
	if is_instance_valid(_codex_modal) and _codex_modal.visible and is_instance_valid(_codex_body):
		var c_scroll := Input.get_axis("ui_up", "ui_down")
		if absf(c_scroll) > 0.2:
			var vsb := _codex_body.get_v_scroll_bar()
			if is_instance_valid(vsb):
				vsb.value += c_scroll * 220.0 * delta

	if is_instance_valid(_history_modal) and _history_modal.visible and is_instance_valid(_history_body):
		var h_scroll := Input.get_axis("ui_up", "ui_down")
		if absf(h_scroll) > 0.2:
			var hvsb := _history_body.get_v_scroll_bar()
			if is_instance_valid(hvsb):
				hvsb.value += h_scroll * 220.0 * delta

	if is_instance_valid(_pause_modal) and _pause_modal.visible and is_instance_valid(_pause_build_body):
		var p_axis := Input.get_joy_axis(SettingsManager.last_joypad_id, JOY_AXIS_RIGHT_Y)
		if absf(p_axis) > 0.25:
			var pvsb := _pause_build_body.get_v_scroll_bar()
			if is_instance_valid(pvsb):
				pvsb.value += p_axis * 220.0 * delta

	if _rebind_cancel_guard:
		_rebind_cancel_guard = false
		return

	if _has_sub_modal():
		if Input.is_action_just_pressed("ui_cancel"):
			_close_top_sub_modal()
		return

	if is_instance_valid(_title_modal) and _title_modal.visible:
		return

	if is_instance_valid(_boon_modal) and _boon_modal.visible:
		_boon_input_guard = maxf(0.0, _boon_input_guard - delta)
		return

	if is_instance_valid(_relic_modal) and _relic_modal.visible:
		_relic_input_guard = maxf(0.0, _relic_input_guard - delta)
		return
	if is_instance_valid(_xmas_gift_modal) and _xmas_gift_modal.visible:
		return

	if is_instance_valid(_end_modal) and _end_modal.visible:
		if Input.is_action_just_pressed("reset_wave"):
			_safe_reload_scene()
		return

	if Input.is_action_just_pressed("pause_game") or (is_instance_valid(_pause_modal) and _pause_modal.visible and Input.is_action_just_pressed("ui_cancel")):
		_toggle_pause()
		return

	if not _game_started or get_tree().paused:
		return

	if _victory_delay_timer > 0.0:
		_victory_delay_timer -= delta
		if _victory_delay_timer <= 0.0:
			_victory_delay_timer = -1.0
			_show_end_modal(true)
		return

	if not _room_cleared and _pending_wave2.size() > 0 and CombatJuice.arena_right_x > 660.0 and is_instance_valid(player) and player.global_position.x >= 760.0:
		_trigger_wave2()

	if not _room_cleared and _moon_event_countdown > 0.0:
		_moon_event_countdown -= delta
		if not _moon_event_warned and _moon_event_countdown <= 3.0 and _moon_event_countdown > 0.0:
			_moon_event_warned = true
			if is_instance_valid(player) and is_instance_valid(effects_layer):
				CombatJuice.spawn_callout(player.global_position + Vector2(-46, -44), "✦ 血月古钟将鸣 (3s)...", Color(1.0, 0.42, 0.48), effects_layer)
		if _moon_event_countdown <= 0.0:
			_moon_event_active_timer = 8.0
			CombatJuice.blood_moon_frenzy_active = true
			CombatJuice.play_sfx("bell_toll", 0.03, 0.0)
			CombatJuice.flash_screen_vignette(hud, Color(0.68, 0.04, 0.14, 0.62), 0.70)
			MODAL_UI.show_narrative_subtitle(hud, "永夜血钟狂潮", "「午夜霜钟敲响！8秒内敌我高伤互博，清房额外赏金 +35 灵魂！」", Color(1.0, 0.28, 0.38), 2.8)
	if is_instance_valid(_ghost_runner) and _game_started and not _in_dojo_mode:
		var el := CombatJuice.get_run_seconds()
		_ghost_runner.update_tick(delta, el, player, player.facing if is_instance_valid(player) else 1, _in_forge_room or _in_pawnshop_room or _in_boss_rush or _in_secret_act4)
		if is_instance_valid(_ghost_split_label):
			var stxt: String = _ghost_runner.get_live_split_text(el)
			if stxt != _last_ghost_split_txt:
				_last_ghost_split_txt = stxt
				_ghost_split_label.text = stxt
				_ghost_split_label.visible = not stxt.is_empty()
			if _ghost_split_label.visible:
				var scol: Color = _ghost_runner.get_live_split_color(el)
				if scol != _last_ghost_split_col:
					_last_ghost_split_col = scol
					_ghost_split_label.add_theme_color_override("font_color", scol)
	if _in_dojo_mode and _game_started and not get_tree().paused:
		if _dojo_inf_flame and is_instance_valid(player):
			player.soul_flame = 100.0
		_update_dojo_hud(delta)
	if _game_started and _active_room_act == 2 and not SettingsManager.reduced_screen_fx and not _in_forge_room and not _in_pawnshop_room:
		_blood_lightning_timer -= delta
		if _blood_lightning_timer <= 0.0:
			_blood_lightning_timer = RunRng.combat().randf_range(9.5, 15.5)
			CombatJuice.flash_screen_vignette(hud, Color(0.85, 0.12, 0.24, 0.24), 0.35)
	if _cursed_trial_active and _game_started and not get_tree().paused:
		_cursed_trial_timer -= delta
		if _cursed_trial_timer <= 0.0:
			_cursed_trial_active = false
			_cursed_trial_timer = 0.0
			CombatJuice.play_sfx("pawn_whisper", 0.05, -2.5)
			if is_instance_valid(player):
				CombatJuice.spawn_callout(player.global_position + Vector2(-52, -36), "宿命血试超时 · 额外赏金消散", Color(0.76, 0.68, 0.84), effects_layer)
	if _moon_event_active_timer > 0.0:
		_moon_event_active_timer -= delta
		if _moon_event_active_timer <= 0.0:
			_clear_blood_moon_event(false)
	if not _room_cleared and not _in_dojo_mode and enemy_container.get_child_count() == 0:
		if not is_instance_valid(player) or player.hp <= 0:
			return
		if _pending_wave2.size() > 0:
			_trigger_wave2()
		else:
			_on_room_cleared()

	if _room_cleared and _portal_choices.size() > 0 and is_instance_valid(player) and player.hp > 0 and not is_instance_valid(_end_modal) and not _reloading_scene:
		_portal_grace_timer = maxf(0.0, _portal_grace_timer - delta)
		var confirm_pressed := Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_accept")
		var active_portal: Dictionary = {}
		for p_entry in _portal_choices:
			var p_node: Node2D = p_entry["node"]
			if is_instance_valid(p_node):
				var p_spr: Sprite2D = p_entry["sprite"]
				var p_prompt: Label = p_entry["prompt"]
				if is_instance_valid(p_spr):
					p_spr.position.y = sin(t * 4.5 + p_node.position.x * 0.02) * 3.0
				var near := player.global_position.distance_to(p_node.global_position) <= 36.0
				if is_instance_valid(p_prompt):
					p_prompt.visible = near and _portal_grace_timer <= 0.0
				if near and active_portal.is_empty():
					active_portal = p_entry
				if near and _portal_grace_timer <= 0.0 and confirm_pressed:
					_enter_next_room(String(p_entry["route"]))
					break
		_update_portal_intel_card(active_portal)
	elif is_instance_valid(_portal_intel_card):
		_portal_intel_card.visible = false

func _input(event: InputEvent) -> void:
	if _listening_action != "" and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		if event is InputEventJoypadButton and event.pressed and (event.button_index == JOY_BUTTON_B or event.button_index == JOY_BUTTON_START):
			_rebind_focus_action = _listening_action
			_listening_action = ""
			_listening_btn = null
			_rebind_cancel_guard = true
			_open_rebind_modal(_listening_return_to)
		get_viewport().set_input_as_handled()
		return
	# Intercept raw key press when waiting for key rebind
	if _listening_action != "" and event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if kc == KEY_ESCAPE:
			_rebind_focus_action = _listening_action
			_listening_action = ""
			_rebind_cancel_guard = true
			_open_rebind_modal(_listening_return_to)
		elif kc != KEY_F11 and kc != KEY_NONE:
			var target_act := _listening_action
			var res := SettingsManager.rebind_action_key(target_act, kc)
			_rebind_focus_action = target_act
			_listening_action = ""
			if res == "reserved":
				_rebind_toast = "⚠ 该按键为系统保留键，无法绑定！"
				CombatJuice.play_sfx("hit_impact", 0.06, -8.0)
			elif res.begins_with("swapped:"):
				_rebind_toast = "⇄ 按键冲突，已与【%s】自动互换！" % res.substr(8)
				CombatJuice.play_sfx("boon_chime", 0.05, -4.0)
			else:
				_rebind_toast = "✓ 按键绑定已保存"
				CombatJuice.play_sfx("boon_chime", 0.05, -4.0)
			_open_rebind_modal(_listening_return_to)
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if _in_dojo_mode and _game_started and not get_tree().paused and event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_F1:
			_dojo_inf_flame = not _dojo_inf_flame
			if is_instance_valid(player):
				CombatJuice.spawn_callout(player.global_position + Vector2(-42, -34), "练武场：无限魂焰 " + ("开启" if _dojo_inf_flame else "关闭"), Color(0.42, 0.96, 1.0), effects_layer)
			get_viewport().set_input_as_handled()
			return
		elif k == KEY_F2 and is_instance_valid(player):
			var removed := false
			for en in enemy_container.get_children():
				if is_instance_valid(en) and not (en is TrainingDummy):
					en.queue_free()
					removed = true
			for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
				if is_instance_valid(proj):
					proj.queue_free()
			if removed:
				CombatJuice.spawn_callout(player.global_position + Vector2(-42, -34), "练武场：已清除陪练怪", Color(0.82, 0.86, 0.94), effects_layer)
			else:
				_spawn_enemy("skeleton", 520.0, 300.0, false)
				CombatJuice.spawn_callout(player.global_position + Vector2(-48, -34), "练武场：召唤骷髅陪练怪！", Color(1.0, 0.62, 0.34), effects_layer)
			get_viewport().set_input_as_handled()
			return
		elif k == KEY_F3 and is_instance_valid(player):
			_dojo_all_relics = not _dojo_all_relics
			if _dojo_all_relics:
				for rel in RelicData.RELICS:
					player.grant_relic(String(rel["id"]))
			else:
				player.relics.clear()
				player._emit_stats()
			_update_boon_list_label()
			CombatJuice.spawn_callout(player.global_position + Vector2(-48, -34), "练武场：全血月遗物 " + ("已装备" if _dojo_all_relics else "已清空"), Color(1.0, 0.84, 0.34), effects_layer)
			get_viewport().set_input_as_handled()
			return
		elif k == KEY_F4 and is_instance_valid(player):
			for en in enemy_container.get_children():
				if is_instance_valid(en) and not (en is TrainingDummy):
					en.queue_free()
			for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
				if is_instance_valid(proj):
					proj.queue_free()
			_dojo_elite_idx = (_dojo_elite_idx + 1) % 4
			match _dojo_elite_idx:
				1:
					_spawn_enemy("shield_knight", 510.0, 300.0, true)
					CombatJuice.spawn_callout(player.global_position + Vector2(-56, -34), "练武场：召唤精英盾卫（可练绕背/拼刀）！", Color(1.0, 0.78, 0.34), effects_layer)
				2:
					_spawn_enemy("runemancer", 510.0, 210.0, true)
					CombatJuice.spawn_callout(player.global_position + Vector2(-56, -34), "练武场：召唤精英符文师（可练断法破招）！", Color(0.45, 0.94, 1.0), effects_layer)
				3:
					_spawn_enemy("shadow_hound", 510.0, 300.0, true)
					CombatJuice.spawn_callout(player.global_position + Vector2(-56, -34), "练武场：召唤影缚猎犬（可练拼刀破猎）！", Color(1.0, 0.44, 0.56), effects_layer)
				_:
					_spawn_enemy("blood_cantor", 510.0, 145.0, true)
					CombatJuice.spawn_callout(player.global_position + Vector2(-56, -34), "练武场：召唤血钟司祭（可练对空断咏）！", Color(1.0, 0.80, 0.36), effects_layer)
			get_viewport().set_input_as_handled()
			return
		elif k == KEY_F5 and is_instance_valid(player):
			_dojo_dmg_events.clear()
			_dojo_combo_dmg = 0
			_dojo_best_hit = 0
			_dojo_combo_idle = 0.0
			_update_dojo_hud()
			CombatJuice.spawn_callout(player.global_position + Vector2(-42, -34), "练武场：DPS 统计已重置", Color(0.75, 0.96, 0.84), effects_layer)
			get_viewport().set_input_as_handled()
			return
		elif k == KEY_F6 and is_instance_valid(player):
			_dojo_duo_idx = (_dojo_duo_idx + 1) % BOON_MANAGER.DUO_BOONS.size()
			var duo: Dictionary = BOON_MANAGER.DUO_BOONS[_dojo_duo_idx]
			for rq in duo["requires"]:
				player.grant_boon(String(rq))
			player.grant_boon(String(duo["id"]))
			_update_boon_list_label()
			CombatJuice.play_sfx("boon_chime", 0.04, -2.0)
			CombatJuice.spawn_callout(player.global_position + Vector2(-62, -34), "练武场：装载双生【%s】(%d/%d)" % [String(duo["name"]), _dojo_duo_idx + 1, BOON_MANAGER.DUO_BOONS.size()], Color(1.0, 0.86, 0.32), effects_layer)
			get_viewport().set_input_as_handled()
			return
		elif k == KEY_F7 and is_instance_valid(player):
			player.boons.clear()
			_dojo_duo_idx = -1
			_update_boon_list_label()
			CombatJuice.spawn_callout(player.global_position + Vector2(-46, -34), "练武场：已清空全部测试魂印", Color(0.82, 0.86, 0.94), effects_layer)
			get_viewport().set_input_as_handled()
			return
		elif k == KEY_F8 and is_instance_valid(player):
			var next_on := not (CombatJuice.pawn_vision_active and CombatJuice.pawn_time_active)
			CombatJuice.pawn_vision_active = next_on
			CombatJuice.pawn_time_active = next_on
			CombatJuice._last_vig_mode = -1
			player.pawn_crit_mult_bonus = 0.45 if next_on else 0.0
			player._emit_stats()
			CombatJuice.spawn_callout(player.global_position + Vector2(-56, -34), "练武场：视力+时间双血契 " + ("已开启" if next_on else "已关闭"), Color(0.76, 0.56, 1.0), effects_layer)
			get_viewport().set_input_as_handled()
			return
		elif k >= KEY_1 and k <= KEY_7 and is_instance_valid(player) and player.has_method("set_weapon_by_index"):
			player.call("set_weapon_by_index", int(k - KEY_1))
			get_viewport().set_input_as_handled()
			return
	if _listening_action != "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if is_instance_valid(_boon_modal) and _boon_modal.visible:
			if _boon_input_guard > 0.0:
				return
			if event.keycode == KEY_1 and _current_choices.size() > 0:
				_select_boon(0)
			elif event.keycode == KEY_2 and _current_choices.size() > 1:
				_select_boon(1)
			elif event.keycode == KEY_3 and _current_choices.size() > 2:
				_select_boon(2)
			return
		if is_instance_valid(_relic_modal) and _relic_modal.visible:
			if _relic_input_guard > 0.0:
				return
			var r_idx := -1
			if event.keycode == KEY_1:
				r_idx = 0
			elif event.keycode == KEY_2:
				r_idx = 1
			elif event.keycode == KEY_3:
				r_idx = 2
			if r_idx >= 0 and r_idx < _relic_choices.size():
				_pick_relic(String(_relic_choices[r_idx]["id"]))
			return
		if event.keycode == KEY_M:
			var on := CombatJuice.toggle_bgm()
			CombatJuice.spawn_callout(player.global_position, "音乐: 开" if on else "音乐: 关", Color(0.75, 0.85, 1.0), effects_layer)

func _find_first_focusable_button(node: Node) -> Control:
	if not is_instance_valid(node):
		return null
	for ch in node.get_children():
		if ch is BaseButton and (ch as Control).visible and not (ch as BaseButton).disabled:
			return ch as Control
		if ch is Control and (ch as Control).visible:
			var nested := _find_first_focusable_button(ch)
			if is_instance_valid(nested):
				return nested
	return null

func _close_top_sub_modal() -> void:
	if is_instance_valid(_receipt_modal) and _receipt_modal.visible:
		_receipt_modal.queue_free()
		_receipt_modal = null
		_receipt_body = null
		if is_instance_valid(_end_modal):
			var eb := _find_first_focusable_button(_end_modal)
			if is_instance_valid(eb):
				eb.grab_focus()
		return
	if is_instance_valid(_forge_modal) and _forge_modal.visible:
		_close_forge(false)
		return
	if is_instance_valid(_rebind_modal):
		_listening_action = ""
		_listening_btn = null
		_rebind_modal.queue_free()
		_rebind_modal = null
		_open_settings_modal(_listening_return_to)
	elif is_instance_valid(_settings_modal):
		SettingsManager.save_settings()
		_settings_modal.queue_free()
		_settings_modal = null
		if _listening_return_to == "title":
			_show_title_screen()
		elif is_instance_valid(_pause_modal):
			_pause_modal.visible = true
			var pb := _find_first_focusable_button(_pause_modal)
			if is_instance_valid(pb):
				pb.grab_focus()
	elif is_instance_valid(_heat_modal):
		_heat_focus_pid = ""
		_heat_modal.queue_free()
		_heat_modal = null
		_show_title_screen()
	elif is_instance_valid(_pawnshop_modal):
		_close_pawnshop(false, false)
	elif is_instance_valid(_history_modal):
		_history_modal.queue_free()
		_history_modal = null
		_history_body = null
		_open_codex_modal()
	elif is_instance_valid(_codex_modal):
		_codex_modal.queue_free()
		_codex_modal = null
		_codex_body = null
		_show_title_screen()
	elif is_instance_valid(_mastery_modal):
		_mastery_modal.queue_free()
		_mastery_modal = null
		_open_altar_modal()
	elif is_instance_valid(_altar_modal):
		_altar_modal.queue_free()
		_altar_modal = null
		_show_title_screen()

func _show_title_screen() -> void:
	TitleSettingsModals.show_title_screen(self, "DARK FANTASY ACTION ROGUELITE · v40.6.0 圣诞特别版")

func _open_altar_modal() -> void:
	MetaModals.open_altar_modal(self)

func _open_mastery_modal(focus_wid: String = "") -> void:
	MetaModals.open_mastery_modal(self, focus_wid)

func _open_settings_modal(return_to: String, focus_lang: bool = false) -> void:
	TitleSettingsModals.open_settings_modal(self, return_to, focus_lang)

func _open_rebind_modal(return_to: String) -> void:
	TitleSettingsModals.open_rebind_modal(self, return_to)

func _clear_blood_moon_event(award_bonus: bool = false) -> void:
	var was_active := _moon_event_active_timer > 0.0 or CombatJuice.blood_moon_frenzy_active
	_moon_event_countdown = -1.0
	_moon_event_active_timer = 0.0
	_xmas_naughty_bell_timer = -1.0
	_xmas_naughty_frenzy_timer = 0.0
	_xmas_naughty_warned = false
	_moon_event_warned = false
	CombatJuice.blood_moon_frenzy_active = false
	if award_bonus and was_active:
		CombatJuice.bonus_souls += 35
		if is_instance_valid(player) and is_instance_valid(effects_layer):
			CombatJuice.spawn_callout(player.global_position + Vector2(-42, -40), "✦ 血月狂潮清房赏金 +35 灵魂！", Color(1.0, 0.34, 0.45), effects_layer)


func _begin_dojo_mode() -> void:
	if _game_started or _reloading_scene:
		return
	_begin_run(false, true)
	_dojo_inf_flame = true
	if is_instance_valid(player):
		player.max_hp = maxi(player.max_hp, 100 + CombatJuice.altar_hp_lvl * 20)
		player.hp = player.max_hp
	_dojo_dmg_events.clear()
	_dojo_combo_dmg = 0
	_dojo_best_hit = 0
	_dojo_combo_idle = 0.0
	CombatJuice.in_dojo_mode = true
	_clear_portals()
	for en in enemy_container.get_children():
		if is_instance_valid(en):
			en.queue_free()
	CombatJuice.clear_active_vfx()
	for ef in effects_layer.get_children():
		if is_instance_valid(ef) and not ef.has_meta("_vfx_pooled"):
			ef.queue_free()
	_active_boss = null
	if is_instance_valid(training_dummy):
		training_dummy.visible = false
		if training_dummy.is_in_group("damageable"):
			training_dummy.remove_from_group("damageable")
	if is_instance_valid(_ghost_split_label):
		_ghost_split_label.visible = false
	_active_room_act = 1
	_active_room_is_boss = false
	_room_cleared = false
	_build_room_geometry("arena_sanctuary")
	_add_void_rift(240.0, 326.0)
	_room_label.text = "⚔ 斩魂练武场"
	_room_sub_label.text = "自由连招 · 破韧处决 · 虚空聚怪"
	if is_instance_valid(player):
		player.global_position = Vector2(120.0, 300.0)
		player.velocity = Vector2.ZERO
		player.soul_flame = 100.0
		player.hp = player.max_hp
		if player.has_method("set_weapon_by_index"):
			player.call("set_weapon_by_index", SettingsManager.get_starting_weapon_index(), true)
	var dummy := TrainingDummy.new()
	dummy.global_position = Vector2(430.0, 312.0)
	dummy.dummy_damaged.connect(_on_dojo_dummy_damaged)
	enemy_container.add_child(dummy)
	if is_instance_valid(_dojo_hud_label):
		_dojo_hud_label.queue_free()
	CombatJuice.play_bgm_track("bgm_dungeon", 0.4)
	_dojo_hud_label = Label.new()
	_dojo_hud_label.position = Vector2(12, 62)
	_dojo_hud_label.size = Vector2(486, 48)
	_dojo_hud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dojo_hud_label.add_theme_font_size_override("font_size", 8)
	_dojo_hud_label.add_theme_constant_override("outline_size", 2)
	_dojo_hud_label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04, 0.92))
	_dojo_hud_label.add_theme_color_override("font_color", Color(0.48, 0.98, 0.78))
	hud.add_child(_dojo_hud_label)
	_update_dojo_hud(0.0)
	get_tree().paused = false
	CombatJuice.spawn_callout(Vector2(210, 120), "⚔ 欢迎来到斩魂练武场 · 自由连招试刀！", Color(0.42, 0.96, 0.76), effects_layer)

func _on_dojo_dummy_damaged(amount: int, _is_crit: bool) -> void:
	var now_s := Time.get_ticks_msec() * 0.001
	_dojo_dmg_events.append({"t": now_s, "d": amount})
	_dojo_combo_dmg += amount
	_dojo_best_hit = maxi(_dojo_best_hit, amount)
	_dojo_combo_idle = 0.0

func _update_dojo_hud(delta: float = 0.0) -> void:
	if not is_instance_valid(_dojo_hud_label):
		return
	var now_s := Time.get_ticks_msec() * 0.001
	while not _dojo_dmg_events.is_empty() and now_s - float(_dojo_dmg_events[0]["t"]) > 3.0:
		_dojo_dmg_events.pop_front()
	var sum_3s := 0
	for ev in _dojo_dmg_events:
		sum_3s += int(ev["d"])
	if _dojo_combo_dmg > 0:
		_dojo_combo_idle += delta
		if _dojo_combo_idle >= 3.2:
			_dojo_combo_dmg = 0
			_dojo_combo_idle = 0.0
	var dps := int(round(float(sum_3s) / 3.0))
	var inf_txt := "开" if _dojo_inf_flame else "关"
	var back_hint := "[Start]返回" if SettingsManager.using_gamepad else "[ESC]返回"
	var sw_key := "[RB]切兵" if SettingsManager.using_gamepad else "[1-7]切兵"
	var next_txt := "⚔ 练武场  |  实时DPS: %d  |  连击总伤: %d  |  最高单击: %d\n%s  [F1]魂焰(%s)  [F2]骷髅  [F3]全遗物  [F4]4精英\n[F5]清DPS  [F6]双生流派  [F7]清魂印  [F8]双血契  %s" % [dps, _dojo_combo_dmg, _dojo_best_hit, sw_key, inf_txt, back_hint]
	if _dojo_hud_label.text != next_txt:
		_dojo_hud_label.text = next_txt

func _begin_run(auto_start_room: bool = true, is_dojo: bool = false) -> void:
	if _game_started or _reloading_scene:
		return
	_game_started = true
	CombatJuice.in_title_screen = false
	CombatJuice.in_safe_room = false
	_in_dojo_mode = is_dojo
	CombatJuice.in_dojo_mode = is_dojo
	if is_instance_valid(_dojo_hud_label):
		_dojo_hud_label.queue_free()
		_dojo_hud_label = null
	if is_instance_valid(_mastery_modal):
		_mastery_modal.queue_free()
		_mastery_modal = null
	if is_instance_valid(_history_modal):
		_history_modal.queue_free()
		_history_modal = null
	if is_instance_valid(_combat_hud_root):
		_combat_hud_root.visible = true
	if is_instance_valid(_title_modal):
		_title_modal.visible = false
		_title_modal.queue_free()
		_title_modal = null
	_victory_delay_timer = -1.0
	_endless_loop = 1
	CombatJuice.endless_loop = 1
	_in_secret_act4 = false
	_blood_moon_deals = 0
	_act3_souls_paid = false
	_act3_ghost_result = {}
	_next_void_altar_asura_boost = false
	_void_altar_asura_hp_boost = false
	_run_history_recorded = false
	_pawnshop_debt_owed = false
	_pawnshop_heist_used = false
	_in_boss_rush = false
	_xmas_gift_opened_this_run = false
	_xmas_krampus_curse_next = false
	if is_instance_valid(player):
		player._xmas_sleigh_bonus_mult = 1.0
	_cursed_trial_active = false
	_cursed_trial_timer = 0.0
	_dojo_all_relics = false
	_boss_rush_idx = 0
	if SettingsManager.custom_run_seed != 0:
		RunRng.seed_run(SettingsManager.custom_run_seed)
		seed(SettingsManager.custom_run_seed)
	else:
		RunRng.seed_run(0)
		randomize()
	_blood_lightning_timer = RunRng.combat().randf_range(7.0, 12.0)
	_pending_wave2.clear()
	_memory_shards = 0
	_shard_collected_acts.clear()
	CombatJuice.cancel_hitstop()
	get_tree().paused = false
	CombatJuice.reset_run_counters()
	var base_hp := 100 + CombatJuice.altar_hp_lvl * 20
	if SettingsManager.has_heat_pact("fragile_soul"):
		base_hp = maxi(40, int(round(float(base_hp) * 0.80)))
	if SettingsManager.challenge_trial == "one_hp_asura":
		base_hp = 1
	elif SettingsManager.challenge_trial == "iron_discipline":
		base_hp = int(round(float(base_hp) * 1.25))
	player.max_hp = base_hp
	player.hp = player.max_hp
	player.forge_serrated_stacks = 0
	player.forge_prism_stacks = 0
	player.relics.clear()
	player.pawn_crit_mult_bonus = 0.0
	player.clear_transient_combat_states()
	if SettingsManager.challenge_trial == "pawn_addict" and not _in_dojo_mode:
		CombatJuice.pawn_vision_active = true
		CombatJuice.pawn_time_active = true
		CombatJuice._last_vig_mode = -1
		CombatJuice.run_pawn_contracts.append("典当视力")
		CombatJuice.run_pawn_contracts.append("典当时间")
		player.pawn_crit_mult_bonus += 0.45
		player.grant_relic("taunt_ticket")
		player.grant_relic("pocket_belfry")
	player.soul_aegis_charges = 0
	if player.has_method("set_weapon_by_index"):
		player.call("set_weapon_by_index", SettingsManager.get_starting_weapon_index(), true)
	_clear_blood_moon_event(false)
	_in_forge_room = false
	_forge_used = false
	var start_flame := CombatJuice.altar_flame_lvl * 15.0 + (50.0 if SettingsManager.has_heat_pact("fragile_soul") else 0.0)
	player.soul_flame = min(100.0, start_flame)
	player._flame_decay_delay = 3.5
	_in_pawnshop_room = false
	_pawnshop_traded = false
	_last_hp_ratio = 1.0
	_hp_lag_fill.size.x = 176.0
	player._emit_stats()
	CombatJuice.start_bgm()
	_next_route_mod = "normal"
	_active_route_mod = "normal"
	_pending_boon_picks = 0
	_boon_reroll_count = 0
	_boon_miss_streak = 0
	_pawn_awaken_count = 0
	if is_instance_valid(_ghost_runner):
		_ghost_runner.start_run(auto_start_room)
	if auto_start_room:
		_start_room(0)
		if SettingsManager.challenge_trial != "standard":
			CombatJuice.spawn_callout(player.global_position + Vector2(-42, -36), "✦ %s · %s" % [SettingsManager.get_trial_label(), SettingsManager.get_trial_desc()], Color(1.0, 0.72, 0.34), effects_layer)

func _begin_boss_rush() -> void:
	if _game_started or _reloading_scene:
		return
	_begin_run(false)
	_in_boss_rush = true
	_boss_rush_idx = 0
	var starter := BOON_MANAGER.pick_three(player.boons, [], 0, SettingsManager.challenge_trial)
	for bi in range(mini(2, starter.size())):
		player.grant_boon(String(starter[bi]["id"]))
	_update_boon_list_label()
	_start_boss_rush_stage(0)

func _start_boss_rush_stage(stage_idx: int) -> void:
	_cursed_trial_active = false
	_cursed_trial_timer = 0.0
	_clear_blood_moon_event(false)
	CombatJuice.set_combat_bgm_intensity(true)
	if is_instance_valid(player) and player.has_method("reset_room_combat_limits"):
		player.reset_room_combat_limits()
	_boss_rush_idx = stage_idx
	_room_cleared = false
	_next_void_altar_asura_boost = false
	_void_altar_asura_hp_boost = false
	_clear_portals()
	for echo in get_tree().get_nodes_in_group("shadow_echoes"):
		if is_instance_valid(echo):
			echo.queue_free()
	CombatJuice.clear_active_vfx()
	for ef in effects_layer.get_children():
		if is_instance_valid(ef) and not ef.has_meta("_vfx_pooled"):
			ef.queue_free()
	for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()
	for en in enemy_container.get_children():
		if is_instance_valid(en):
			en.queue_free()
	_active_boss = null
	if is_instance_valid(player):
		var cam := player.get_node_or_null("Camera2D")
		if is_instance_valid(cam) and cam.get("active_boss") != null:
			cam.set("active_boss", null)
	if is_instance_valid(training_dummy):
		training_dummy.visible = false
		if training_dummy.is_in_group("damageable"):
			training_dummy.remove_from_group("damageable")
	var room_data: Dictionary = ChapterData.BOSS_RUSH_ROOMS[clampi(stage_idx, 0, ChapterData.BOSS_RUSH_ROOMS.size() - 1)]
	var act_num := int(room_data.get("act", 1))
	_active_room_act = act_num
	_active_room_is_boss = true
	_in_secret_act4 = false
	_build_room_geometry(String(room_data["layout"]))
	CombatJuice.mirror_walls_active = (act_num == 4)
	_apply_act_atmosphere(act_num)
	_play_room_fade_in()
	background.texture = BG_ABYSS if act_num >= 3 else (BG_BLOODMOON if act_num == 2 else BG_DUNGEON)
	if is_instance_valid(_parallax_mid):
		_parallax_mid.texture = PARALLAX_ABYSS if act_num >= 3 else (PARALLAX_BLOOD if act_num == 2 else PARALLAX_DUNGEON)
		_parallax_mid.modulate = Color(0.86, 0.90, 1.0, 0.92) if act_num == 4 else Color.WHITE
	player.global_position = Vector2(96, 300)
	player.velocity = Vector2.ZERO
	_show_boss_bar()
	_last_boss_ratio = 1.0
	_boss_hp_lag_fill.size.x = 316.0
	_room_label.text = String(room_data["name"])
	_room_sub_label.text = "四王连战模式 · 每战 +20 灵魂，终战 +60（共 +140 灵魂）！"
	CombatJuice.play_bgm_track("bgm_mirror_boss" if act_num == 4 else "bgm_boss", 0.5)
	MODAL_UI.show_narrative_subtitle(hud, "极夜雪橇连战", String(room_data["hint"]), Color(1.0, 0.42, 0.52), 2.6)
	if _xmas_krampus_curse_next:
		_xmas_krampus_curse_next = false
		if is_instance_valid(effects_layer) and is_instance_valid(player):
			CombatJuice.spawn_callout(player.global_position + Vector2(-46, -50), "❄ 坎卜斯黑炭诅咒生效！敌群狂暴！", Color(1.0, 0.36, 0.42), effects_layer)
	for s in room_data["spawns"]:
		_spawn_enemy(s["type"], float(s["x"]), float(s["y"]), bool(s["elite"]))

func _toggle_pause() -> void:
	if not _game_started or is_instance_valid(_end_modal) or is_instance_valid(_boon_modal) or is_instance_valid(_relic_modal) or is_instance_valid(_xmas_gift_modal) or _has_sub_modal():
		return
	if is_instance_valid(_pause_modal):
		_pause_modal.queue_free()
		_pause_modal = null
		_pause_build_body = null
		get_tree().paused = false
		return

	CombatJuice.cancel_hitstop()
	SettingsManager.stop_gamepad_vibration()
	get_tree().paused = true
	_pause_modal = Control.new()
	_pause_modal.size = Vector2(640, 360)
	_pause_modal.z_index = 100
	_pause_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(_pause_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.03, 0.02, 0.06, 0.78)
	_pause_modal.add_child(dim)

	var lbl := Label.new()
	lbl.text = LOC.t("pause_title")
	lbl.position = Vector2(54, 68)
	lbl.size = Vector2(180, 24)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	_pause_modal.add_child(lbl)

	var b1 := Button.new()
	b1.text = LOC.t("resume_btn")
	b1.position = Vector2(54, 112)
	b1.size = Vector2(180, 36)
	b1.pressed.connect(_toggle_pause)
	_pause_modal.add_child(b1)

	var b_set := Button.new()
	b_set.text = LOC.t("pause_settings")
	b_set.clip_text = true
	b_set.position = Vector2(54, 156)
	b_set.size = Vector2(180, 36)
	b_set.pressed.connect(func(): _open_settings_modal("pause"))
	_pause_modal.add_child(b_set)

	var b2 := Button.new()
	b2.text = LOC.tf("pause_bgm", [LOC.t("on_txt") if CombatJuice.bgm_enabled else LOC.t("off_txt")])
	b2.position = Vector2(54, 200)
	b2.size = Vector2(180, 36)
	b2.pressed.connect(func():
		var on := CombatJuice.toggle_bgm()
		b2.text = LOC.tf("pause_bgm", [LOC.t("on_txt") if on else LOC.t("off_txt")])
	)
	_pause_modal.add_child(b2)

	var b3 := Button.new()
	b3.text = LOC.t("pause_title_btn") if _in_dojo_mode else LOC.t("pause_restart")
	b3.position = Vector2(54, 244)
	b3.size = Vector2(180, 36)
	b3.pressed.connect(_safe_reload_scene)
	_pause_modal.add_child(b3)

	for p_btn in [b1, b_set, b2, b3]:
		p_btn.clip_text = true
	MODAL_UI.style_gothic_button(b1, Color(1.0, 0.84, 0.36))
	MODAL_UI.style_gothic_button(b_set, Color(0.48, 0.90, 1.0))
	MODAL_UI.style_gothic_button(b2, Color(0.76, 0.80, 0.92))
	MODAL_UI.style_gothic_button(b3, Color(1.0, 0.42, 0.48))
	# Right-side Live Build Inspector Panel (本局构筑总览)
	var build_panel := MODAL_UI.create_gothic_panel(_pause_modal, Rect2(258, 62, 342, 246), Color(0.45, 0.88, 1.0))

	var bp_wid := String(player.current_weapon.get("id", "greatsword"))
	var bp_wlvl := CombatJuice.get_weapon_mastery_level(bp_wid)
	var bp_wcol: Color = player.current_weapon.get("color", Color(0.48, 0.94, 1.0))
	var bp_title := Label.new()
	bp_title.text = LOC.tf("build_title", [String(player.current_weapon.get("name", "断魂大剑")), bp_wlvl])
	bp_title.position = Vector2(12, 10)
	bp_title.add_theme_font_size_override("font_size", 13)
	bp_title.add_theme_color_override("font_color", bp_wcol)
	build_panel.add_child(bp_title)

	var dmg_pct := int(round(player._get_damage_mult() * 100.0))
	var pos_pct := int(round(CombatEventBus.get_posture_mult(player) * float(player.current_weapon.get("posture_mult", 1.0)) * 100.0))
	var law_name := SettingsManager.get_endless_law_name(_endless_loop)
	var law_str := (" | " + law_name) if law_name != "" else ""
	var stats_lbl := Label.new()
	stats_lbl.text = LOC.tf("build_stats_fmt", [dmg_pct, pos_pct, _memory_shards, LOC.t("heat_prefix"), SettingsManager.heat_level, law_str])
	stats_lbl.position = Vector2(12, 32)
	stats_lbl.size = Vector2(318, 30)
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_lbl.add_theme_font_size_override("font_size", 9)
	stats_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.72))
	build_panel.add_child(stats_lbl)

	var duo_names: Array[String] = []
	var base_names: Array[String] = []
	for d in BOON_MANAGER.DUO_BOONS:
		if CombatEventBus.has_boon(String(d["id"]), player):
			duo_names.append(String(d["name"]))
	for b in BOON_MANAGER.BOONS:
		if CombatEventBus.has_boon(String(b["id"]), player):
			base_names.append(String(b["name"]))
	var p_rel_names: Array[String] = []
	for rk in player.relics.keys():
		var rd := RelicData.get_relic(String(rk))
		if not rd.is_empty():
			p_rel_names.append(String(rd["name"]))
	var body_txt := ""
	if not CombatJuice.active_endless_affixes.is_empty():
		var af_parts: Array[String] = []
		for aid in CombatJuice.active_endless_affixes:
			var a_inf := AffixData.get_affix(String(aid))
			if not a_inf.is_empty():
				af_parts.append("%s(%s)" % [String(a_inf["name"]), String(a_inf["desc"])])
		body_txt += "%s\n  %s\n\n" % [LOC.tf("sec_affix", [af_parts.size()]), " · ".join(af_parts)]
	body_txt += "%s\n" % LOC.tf("sec_relic", [p_rel_names.size()])
	body_txt += ("  " + " · ".join(p_rel_names) if not p_rel_names.is_empty() else LOC.t("none_relic"))
	body_txt += "\n\n%s\n" % LOC.tf("sec_duo", [duo_names.size()])
	body_txt += ("  " + " · ".join(duo_names) if not duo_names.is_empty() else LOC.t("none_duo"))
	body_txt += "\n\n%s\n" % LOC.tf("sec_boon", [base_names.size()])
	body_txt += ("  " + " · ".join(base_names) if not base_names.is_empty() else LOC.t("none_boon"))

	var bp_body := RichTextLabel.new()
	_pause_build_body = bp_body
	bp_body.bbcode_enabled = false
	bp_body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	bp_body.position = Vector2(12, 64)
	bp_body.size = Vector2(318, 158)
	bp_body.text = body_txt
	bp_body.add_theme_font_size_override("normal_font_size", 10)
	bp_body.add_theme_color_override("default_color", Color(0.90, 0.92, 0.98))
	bp_body.add_theme_constant_override("line_separation", 3)
	build_panel.add_child(bp_body)
	var bp_hint := Label.new()
	bp_hint.text = "右摇杆翻页 · [B/Start] 恢复战斗" if SettingsManager.using_gamepad else "滚轮翻页 · [ESC] 恢复战斗"
	bp_hint.position = Vector2(12, 226)
	bp_hint.size = Vector2(318, 14)
	bp_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bp_hint.add_theme_font_size_override("font_size", 8)
	bp_hint.add_theme_color_override("font_color", Color(0.64, 0.70, 0.82))
	build_panel.add_child(bp_hint)

	MODAL_UI.wire_grid_focus([[b1], [b_set], [b2], [b3]])
	b1.grab_focus()

func _clear_portals() -> void:
	for p_entry in _portal_choices:
		var n: Node = p_entry["node"]
		if is_instance_valid(n):
			n.queue_free()
	_portal_choices.clear()
	if is_instance_valid(_portal_intel_card):
		_portal_intel_card.visible = false

func _add_solid_platform(center_x: float, y: float, tiles: int) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(center_x, y)
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(float(tiles) * 32.0, 10.0)
	col.shape = rect
	col.one_way_collision = true
	body.add_child(col)
	var start_x := -float(tiles) * 16.0
	for i in range(tiles):
		var spr := Sprite2D.new()
		spr.texture = TILE_PLAT
		spr.centered = false
		spr.position = Vector2(start_x + float(i) * 32.0, -5.0)
		spr.z_index = -2
		body.add_child(spr)
	_room_geometry.add_child(body)

func _add_crumbling_platform(center_x: float, y: float, tiles: int) -> void:
	var plat := StaticBody2D.new()
	plat.set_script(CRUMBLING_PLAT_SCRIPT)
	plat.set("width_tiles", tiles)
	plat.position = Vector2(center_x, y)
	_room_geometry.add_child(plat)

func _add_spikes(center_x: float, y: float, width: float) -> void:
	var sp := Node2D.new()
	sp.set_script(SPIKES_SCRIPT)
	sp.set("spike_width", width)
	sp.position = Vector2(center_x, y)
	_room_geometry.add_child(sp)

func _add_void_rift(x: float, y: float) -> void:
	var vr := Node2D.new()
	vr.set_script(VOID_RIFT_SCRIPT)
	vr.position = Vector2(x, y)
	_room_geometry.add_child(vr)

func _add_cursed_shrine(x: float, y: float) -> void:
	var cs := Node2D.new()
	cs.set_script(CURSED_SHRINE_SCRIPT)
	cs.position = Vector2(x, y)
	cs.connect("cursed_trial_activated", _on_cursed_trial_activated)
	_room_geometry.add_child(cs)

func _on_cursed_trial_activated(origin: Vector2) -> void:
	if _cursed_trial_active or _in_dojo_mode or _room_cleared:
		return
	_cursed_trial_active = true
	_cursed_trial_timer = 14.0
	var sx1 := clampf(origin.x - 90.0, 64.0, CombatJuice.arena_right_x - 64.0)
	var sx2 := clampf(origin.x + 90.0, 64.0, CombatJuice.arena_right_x - 64.0)
	_spawn_enemy("skeleton", sx1, 300.0, true)
	_spawn_enemy("wraith", sx2, 238.0, true)
	CombatJuice.spawn_callout(origin + Vector2(-72.0, -34.0), "✦ 宿命血试开启！14s内清场奖 +45 魂 & 回血！", Color(1.0, 0.34, 0.46), effects_layer)

func _add_blood_crystal(x: float, y: float) -> void:
	var bc := Node2D.new()
	bc.set_script(BLOOD_CRYSTAL_SCRIPT)
	bc.position = Vector2(x, y)
	_room_geometry.add_child(bc)

func _add_ancient_bell(x: float, y: float) -> void:
	var bell := Node2D.new()
	bell.set_script(ANCIENT_BELL_SCRIPT)
	bell.position = Vector2(x, y)
	_room_geometry.add_child(bell)

func _add_chandelier(x: float, y: float) -> void:
	var ch := Node2D.new()
	ch.set_script(CHANDELIER_SCRIPT)
	ch.set("anchor_y", 0.0)
	ch.position = Vector2(x, y)
	_room_geometry.add_child(ch)

func _add_blood_brazier(x: float, y: float = 326.0) -> void:
	var bz := Node2D.new()
	bz.set_script(BLOOD_BRAZIER_SCRIPT)
	bz.position = Vector2(x, y)
	_room_geometry.add_child(bz)

func _add_stone_pillar(x: float, y: float = 326.0) -> void:
	var pil := Node2D.new()
	pil.set_script(STONE_PILLAR_SCRIPT)
	pil.position = Vector2(x, y)
	_room_geometry.add_child(pil)

func _add_iron_gate(x: float, y: float = 326.0) -> void:
	var gt := Node2D.new()
	gt.set_script(IRON_GATE_SCRIPT)
	gt.position = Vector2(x, y)
	_room_geometry.add_child(gt)

func _set_arena_width(width: float) -> void:
	CombatJuice.arena_right_x = width
	var floor_body := get_node_or_null("Floor") as StaticBody2D
	if is_instance_valid(floor_body):
		floor_body.position.x = width * 0.5
		var col := floor_body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if is_instance_valid(col) and col.shape is RectangleShape2D:
			(col.shape as RectangleShape2D).size.x = width + 80.0
	var wall_r := get_node_or_null("WallRight") as StaticBody2D
	if is_instance_valid(wall_r):
		wall_r.position.x = width + 12.0
	if is_instance_valid(player):
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if is_instance_valid(cam):
			cam.limit_right = int(width) + 16
	var is_wide := width > 660.0
	if is_instance_valid(_background_ext):
		_background_ext.visible = is_wide
	if is_instance_valid(_parallax_mid_ext):
		_parallax_mid_ext.visible = is_wide
	if is_instance_valid(_ambient_particles):
		_ambient_particles.position.x = width * 0.5
		_ambient_particles.emission_rect_extents.x = width * 0.5
		_ambient_particles.amount = 48 if is_wide else 26
	if is_instance_valid(_ember_particles):
		_ember_particles.position.x = width * 0.5
		_ember_particles.emission_rect_extents.x = width * 0.5
		_ember_particles.amount = 52 if is_wide else 28
	if is_instance_valid(_blood_rain_particles):
		_blood_rain_particles.position.x = width * 0.5
		_blood_rain_particles.emission_rect_extents.x = width * 0.5 + 80.0

func _add_mirror_walls() -> void:
	CombatJuice.mirror_walls_active = true
	var right_wx := maxf(632.0, CombatJuice.arena_right_x - 8.0)
	for wx in [8.0, right_wx]:
		var bar := ColorRect.new()
		bar.position = Vector2(wx - 4.0, 24.0)
		bar.size = Vector2(8.0, 304.0)
		bar.color = Color(0.36, 0.90, 1.0, 0.55)
		bar.material = CombatJuice.get_additive_material()
		bar.z_index = 5
		_room_geometry.add_child(bar)

		var core := ColorRect.new()
		core.position = Vector2(wx - 1.5, 24.0)
		core.size = Vector2(3.0, 304.0)
		core.color = Color(0.90, 0.98, 1.0, 0.90)
		core.material = CombatJuice.get_additive_material()
		core.z_index = 6
		_room_geometry.add_child(core)

func _setup_foreground_and_decor() -> void:
	RoomDirector.setup_foreground_and_decor(self)

func _populate_room_decor(is_scrolling: bool, is_pawnshop: bool = false) -> void:
	RoomDirector.populate_room_decor(self, is_scrolling, is_pawnshop)

func _build_room_geometry(layout_id: String) -> void:
	RoomDirector.build_room_geometry(self, layout_id)

func _start_room(idx: int) -> void:
	RoomDirector.start_room(self, idx)

func _spawn_enemy(kind: String, x: float, y: float, elite: bool) -> void:
	RoomDirector.spawn_enemy(self, kind, x, y, elite)

func _show_boss_bar() -> void:
	if is_instance_valid(hud):
		var old_banner := hud.get_node_or_null("RoomBannerRoot")
		if is_instance_valid(old_banner):
			old_banner.queue_free()
	if is_instance_valid(_boss_bar_root):
		_boss_bar_root.visible = true

func _on_boss_hp_changed(hp: int, max_hp: int, phase2: bool, boss_title: String) -> void:
	CombatJuice.set_boss_phase2_music(phase2)
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	var target_w := 316.0 * ratio
	_boss_hp_fill.size.x = target_w
	_boss_hp_fill.color = Color(0.85, 0.25, 0.95) if phase2 else Color(0.92, 0.18, 0.28)
	_boss_name_label.text = boss_title
	if ratio < _last_boss_ratio:
		if is_instance_valid(_boss_lag_tween):
			_boss_lag_tween.kill()
		_boss_lag_tween = create_tween()
		_boss_lag_tween.tween_property(_boss_hp_lag_fill, "size:x", target_w, 0.32).set_delay(0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_boss_hp_lag_fill.size.x = target_w
	_last_boss_ratio = ratio

func _on_boss_defeated() -> void:
	if SettingsManager.heat_level > 0 and not CombatJuice.in_dojo_mode:
		CombatJuice.unlock_achievement("symphony_clear")
	if is_instance_valid(player) and player.weapon_id == "abyssal_axe" and not CombatJuice.in_dojo_mode:
		CombatJuice.unlock_achievement("seven_blades")
	_boss_bar_root.visible = false
	_active_boss = null
	if is_instance_valid(player):
		var cam := player.get_node_or_null("Camera2D")
		if is_instance_valid(cam):
			cam.set("active_boss", null)
	_apply_act_atmosphere(_active_room_act)

func _spawn_branch_portal(x: float, route_id: String, title_txt: String, sub_txt: String, tint: Color) -> void:
	var root := Node2D.new()
	root.position = Vector2(x, 300.0)
	root.z_index = -1
	add_child(root)

	var spr := Sprite2D.new()
	spr.texture = PORTAL_TEX
	spr.modulate = tint
	root.add_child(spr)

	var lbl := Label.new()
	lbl.text = title_txt
	lbl.position = Vector2(-68.0, -44.0)
	lbl.size = Vector2(136.0, 18.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", tint)
	lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0.08))
	lbl.add_theme_constant_override("outline_size", 2)
	root.add_child(lbl)

	var prompt := Label.new()
	prompt.text = "▼ 按 [跳/攻] 进入 ▼"
	prompt.position = Vector2(-60.0, -72.0)
	prompt.size = Vector2(120.0, 16.0)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.visible = false
	prompt.add_theme_font_size_override("font_size", 9)
	prompt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.38))
	prompt.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.06))
	prompt.add_theme_constant_override("outline_size", 2)
	root.add_child(prompt)

	_portal_choices.append({"node": root, "sprite": spr, "prompt": prompt, "route": route_id, "title": title_txt, "sub": sub_txt, "tint": tint})

func _update_portal_intel_card(p_entry: Dictionary) -> void:
	if not is_instance_valid(hud):
		return
	if p_entry.is_empty():
		if is_instance_valid(_portal_intel_card):
			_portal_intel_card.visible = false
		return
	if not is_instance_valid(_portal_intel_card):
		_portal_intel_card = MODAL_UI.create_gothic_panel(hud, Rect2(130, 184, 380, 54), Color(0.88, 0.72, 0.34))
		_portal_intel_card.z_index = 42
		_portal_intel_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_portal_intel_title = Label.new()
		_portal_intel_title.position = Vector2(12, 5)
		_portal_intel_title.size = Vector2(356, 18)
		_portal_intel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_portal_intel_title.clip_text = true
		_portal_intel_title.add_theme_font_size_override("font_size", 11)
		_portal_intel_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_portal_intel_card.add_child(_portal_intel_title)
		_portal_intel_body = Label.new()
		_portal_intel_body.position = Vector2(12, 23)
		_portal_intel_body.size = Vector2(356, 26)
		_portal_intel_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_portal_intel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_portal_intel_body.add_theme_font_size_override("font_size", 9)
		_portal_intel_body.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
		_portal_intel_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_portal_intel_card.add_child(_portal_intel_body)
	var tint: Color = p_entry.get("tint", Color(1.0, 0.86, 0.38))
	var p_route: String = String(p_entry.get("route", ""))
	var next_name: String = RouteResolver.resolve_portal_next_name(p_route, _in_boss_rush, _in_secret_act4, _current_room, ROOMS)
	var jump_key := SettingsManager.get_action_prompt("jump")
	var atk_key := SettingsManager.get_action_prompt("attack")
	_portal_intel_title.text = "%s%s" % [String(p_entry.get("title", "")), next_name]
	_portal_intel_title.add_theme_color_override("font_color", tint)
	_portal_intel_body.text = "%s  |  按 [%s/%s] 进入" % [String(p_entry.get("sub", "")), jump_key, atk_key]
	_portal_intel_card.visible = true

func _trigger_wave2() -> void:
	var wave := _pending_wave2.duplicate()
	_pending_wave2.clear()
	CombatJuice.play_sfx("boss_roar", 0.14, -6.0)
	CombatJuice.shake(4.5, Vector2.UP)
	var w2_pos := (player.global_position + Vector2(0.0, -48.0)) if is_instance_valid(player) else Vector2(240.0, 148.0)
	CombatJuice.spawn_callout(w2_pos, "第二波精锐增援抵达！", Color(1.0, 0.45, 0.32), effects_layer)
	for s in wave:
		var sx := float(s["x"])
		var sy := float(s["y"])
		CombatJuice.spawn_ring_wave(Vector2(sx, sy), 6.0, 42.0, Color(1.0, 0.35, 0.45, 0.9), 0.28, effects_layer, 3.0, 1.0)
		_spawn_enemy(String(s["type"]), sx, sy, bool(s["elite"]))

func _grant_memory_shard(act_num: int) -> void:
	if _shard_collected_acts.has(act_num):
		return
	_shard_collected_acts[act_num] = true
	_memory_shards = mini(3, _memory_shards + 1)
	var shard_name: String = String(ChapterData.SHARD_NAMES.get(act_num, "记忆残片"))
	CombatJuice.bonus_souls += 15
	CombatJuice.play_sfx("debt_clear", 0.05, -1.0)
	CombatJuice.spawn_ring_wave(player.global_position, 10.0, 88.0, Color(0.45, 0.96, 1.0, 0.95), 0.36, effects_layer, 4.0, 1.0)
	CombatJuice.spawn_callout(player.global_position + Vector2(0, -34), "✦ 获得 %s (%d/3) +15魂" % [shard_name, _memory_shards], Color(0.45, 0.96, 1.0), effects_layer)
	var whisper: String = String(ChapterData.SHARD_WHISPERS.get(act_num, ""))
	if whisper != "":
		CombatJuice.spawn_callout(player.global_position + Vector2(0, -54), whisper, Color(0.84, 0.92, 1.0), effects_layer)

func _on_room_cleared() -> void:
	if not is_instance_valid(player) or player.hp <= 0:
		return
	_room_cleared = true
	_xmas_naughty_bell_timer = -1.0
	_xmas_naughty_warned = false
	if _xmas_naughty_frenzy_timer > 0.0:
		_xmas_naughty_frenzy_timer = 0.0
		CombatJuice.blood_moon_frenzy_active = false
	if _active_room_is_boss and not _in_dojo_mode and SettingsManager.has_heat_pact("naughty_list"):
		CombatJuice.unlock_achievement("naughty_list")
	if SettingsManager.has_heat_pact("naughty_list") and not _active_room_is_boss and not _in_boss_rush and not _in_dojo_mode:
		CombatJuice.bonus_souls += 40
		if is_instance_valid(player) and is_instance_valid(effects_layer):
			CombatJuice.spawn_callout(player.global_position + Vector2(-46, -54), "❄ 顽皮清单清房赏金 +40 灵魂", Color(1.0, 0.86, 0.36), effects_layer)
	if _debt_collector_room_active:
		_debt_collector_room_active = false
		CombatJuice.bonus_souls += 45
		if is_instance_valid(player) and is_instance_valid(effects_layer):
			CombatJuice.spawn_callout(player.global_position + Vector2(-42, -48), "✦ 讨债人伏诛！清房赏金 +45 灵魂", Color(1.0, 0.82, 0.32), effects_layer)
	if is_instance_valid(player) and not _in_dojo_mode:
		var xp_gain := 35 if _active_room_is_boss else 8
		CombatJuice.add_weapon_mastery_xp(player.weapon_id, xp_gain, player.global_position, effects_layer)
		CombatJuice._save_data()
	_clear_blood_moon_event(true)
	for gchild in _room_geometry.get_children():
		if is_instance_valid(gchild) and gchild.has_method("disarm_silent"):
			gchild.call("disarm_silent")
	if _cursed_trial_active:
		_cursed_trial_active = false
		_cursed_trial_timer = 0.0
		CombatJuice.unlock_achievement("blood_trial")
		CombatJuice.bonus_souls += 45
		if is_instance_valid(player):
			var can_heal := SettingsManager.challenge_trial != "one_hp_asura"
			if can_heal:
				player.heal(24)
			player.rally_hp = 0.0
			CombatJuice.play_sfx("relic_claim", 0.04, -1.5, false)
			var reward_txt := "✦ 宿命血试征服！+45 灵魂 · 魂血回春！" if can_heal else "✦ 宿命血试征服！+45 灵魂！"
			CombatJuice.spawn_callout(player.global_position + Vector2(-68, -42), reward_txt, Color(1.0, 0.86, 0.34), effects_layer)
	CombatJuice.set_combat_bgm_intensity(false)
	for p in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(p):
			p.queue_free()

	# Award branch-specific bonuses on room clear (including blood_surge before Boss early-return)
	if _active_route_mod == "memory_rift":
		_grant_memory_shard(_active_room_act)
	elif _room_is_soul_vault:
		CombatJuice.bonus_souls += 30
		CombatJuice.spawn_callout(player.global_position + Vector2(0, -24), "魂火宝库清空！+30 额外灵魂", Color(1.0, 0.86, 0.32), effects_layer)
	var mg_relic_fallback := false
	if _active_route_mod == "blood_surge":
		CombatJuice.bonus_souls += 20
	elif _active_route_mod == "mirror_gambit":
		CombatJuice.mirror_gambit_active = false
		CombatJuice.unlock_achievement("mirror_gambler")
		var mg_trial := "" if _in_dojo_mode else SettingsManager.challenge_trial
		var mg_picks := RelicData.pick_three(player.relics, mg_trial)
		if mg_picks.size() > 0:
			var mg_rel: Dictionary = mg_picks[0]
			player.grant_relic(String(mg_rel["id"]))
			CombatJuice.bonus_souls += 50
			_update_boon_list_label()
			CombatJuice.spawn_callout(player.global_position + Vector2(-56, -30), "✦ 镜渊赌约凯旋！获遗物【%s】+50魂！" % String(mg_rel["name"]), Color(0.84, 0.56, 1.0), effects_layer)
		else:
			mg_relic_fallback = true
			CombatJuice.bonus_souls += 80
			player._emit_stats()
			CombatJuice.spawn_callout(player.global_position + Vector2(-48, -30), "✦ 镜渊赌约凯旋！双倍魂印 +80魂！", Color(0.84, 0.56, 1.0), effects_layer)

	# 4-Boss Rush Progression
	if _in_boss_rush:
		if _boss_rush_idx + 1 < ChapterData.BOSS_RUSH_ROOMS.size():
			CombatJuice.bonus_souls += 20
			player._invuln_timer = maxf(player._invuln_timer, 2.0)
			player._blood_debt = 0
			player._pact_active_timer = 0.0
			player._pact_leverage = 0
			var is_asura_br := SettingsManager.challenge_trial == "one_hp_asura" and not _in_dojo_mode
			var br_rec_txt := "已回复45%血"
			if is_asura_br:
				player.soul_aegis_charges = maxi(player.soul_aegis_charges, 1)
				player.soul_flame = 100.0
				player._flame_decay_delay = 3.5
				player._emit_stats()
				br_rec_txt = "护命魂珠+满魂焰"
			else:
				var heal_amt := int(round(float(player.max_hp) * 0.45))
				player.heal(heal_amt)
			CombatJuice.play_sfx("boon_chime", 0.05, -2.0)
			var next_num := _boss_rush_idx + 2
			var total_num := ChapterData.BOSS_RUSH_ROOMS.size()
			var main_stages := maxi(1, total_num - 1)
			var br_sub := ("%s · 终极加演：血月审讯庭！" % br_rec_txt) if next_num == total_num else ("%s · 迎接第 %d/%d 战" % [br_rec_txt, next_num, main_stages])
			_spawn_branch_portal(480.0, "boss_rush_next", "【极夜雪橇门】下一位圣诞君主", br_sub, Color(1.0, 0.36, 0.48))
			_spawn_branch_portal(160.0, "sleigh_throne_gift", "【雪橇王座礼盒】二选一补给", "拆开圣夜礼盒强化自身后再迎战下位君主", Color(1.0, 0.86, 0.34))
			_portal_grace_timer = 0.55
			_refresh_dynamic_key_prompts()
			_pending_boon_picks = 1
			_show_boon_modal()
		else:
			CombatJuice.bonus_souls += 60
			player._invuln_timer = maxf(player._invuln_timer, 5.0)
			_victory_delay_timer = 1.1
		return

	# End of Act 3 Final Boss (or Secret Act 4)
	if _in_secret_act4:
		player._invuln_timer = maxf(player._invuln_timer, 5.0)
		_victory_delay_timer = 1.1
		return
	if _current_room >= ROOMS.size() - 1:
		player._invuln_timer = maxf(player._invuln_timer, 5.0)
		if _memory_shards >= 3:
			CombatJuice.play_sfx("debt_clear", 0.04, -1.0)
			CombatJuice.trigger_shockwave(Vector2(490.0, 290.0), 0.04, 0.42)
			_spawn_branch_portal(360.0, "finish_act3", "【金门】凯旋结算", "完成三幕通关并领取灵魂", Color(1.0, 0.86, 0.35))
			_spawn_branch_portal(520.0, "secret_act4_rift", "【秘境裂缝】镜渊自我战", "三枚记忆残片共鸣 · 真结局", Color(0.45, 0.96, 1.0))
			_portal_grace_timer = 0.65
			_refresh_dynamic_key_prompts()
			CombatJuice.spawn_callout(Vector2(210, 196), "✦ 三枚记忆残片共鸣！镜渊秘境裂缝已撕开！", Color(0.45, 0.96, 1.0), effects_layer)
		else:
			_victory_delay_timer = 1.1
		return

	var cleared_was_boss := bool(ROOMS[clampi(_current_room, 0, ROOMS.size() - 1)].get("is_boss", false))
	CombatJuice.play_sfx("boon_chime", 0.04, -3.0)
	var next_room: Dictionary = ROOMS[_current_room + 1]
	var has_p: bool = is_instance_valid(player)
	var px: Dictionary = RouteResolver.compute_portal_x_positions(_current_layout_id, CombatJuice.arena_right_x, has_p, player.global_position.x if has_p else 320.0)
	var px_mid: float = float(px.get("mid", 365.0))
	var portal_specs: Array[Dictionary] = RouteResolver.build_portal_specs(_current_room, next_room, _shard_collected_acts, _memory_shards, _pawnshop_heist_used, _in_dojo_mode, px)
	for spec in portal_specs:
		_spawn_branch_portal(float(spec["x"]), String(spec["route"]), String(spec["title"]), String(spec["sub"]), spec["tint"])
	if not _xmas_gift_opened_this_run and not _active_room_is_boss and not _in_boss_rush and not _in_secret_act4:
		var px_left: float = float(px.get("left", 150.0))
		var gift_x := 196.0 if _current_layout_id == "crumbling_bridge" else (px_left - 96.0 if CombatJuice.arena_right_x > 660.0 else 90.0)
		_spawn_branch_portal(gift_x, "xmas_mystery_gift", "【平安夜神秘礼盒】三选一盲盒", "拆开圣诞魔君留下的神秘礼盒（每局一次）", Color(1.0, 0.86, 0.36))

	_portal_grace_timer = 0.55
	_refresh_dynamic_key_prompts()
	CombatJuice.spawn_callout(Vector2(px_mid - 75.0, 224.0), "分支传送门已开启 — 站入后按确认键进入！", Color(1.0, 0.86, 0.38), effects_layer)

	if _active_route_mod == "blood_surge" or (_active_route_mod == "mirror_gambit" and mg_relic_fallback):
		_pending_boon_picks = 2
	else:
		_pending_boon_picks = 1
	if cleared_was_boss and player.relics.size() < RelicData.RELICS.size():
		_show_relic_modal()
	else:
		_show_boon_modal()

func _enter_next_room(route_id: String) -> void:
	if route_id == "xmas_mystery_gift":
		for pi in range(_portal_choices.size() - 1, -1, -1):
			if String(_portal_choices[pi].get("route", "")) == "xmas_mystery_gift":
				var pnode: Node = _portal_choices[pi].get("node") as Node
				if is_instance_valid(pnode):
					pnode.queue_free()
				_portal_choices.remove_at(pi)
		if is_instance_valid(_portal_intel_card):
			_portal_intel_card.visible = false
		_show_xmas_mystery_gift_modal()
		return
	if route_id == "sleigh_throne_gift":
		_clear_portals()
		_show_sleigh_throne_gift_modal()
		return
	RouteResolver.enter_next_room(self, route_id)

func _show_pawnshop_modal() -> void:
	CombatJuice.cancel_hitstop()
	get_tree().paused = true
	if is_instance_valid(_pawnshop_modal):
		_pawnshop_modal.queue_free()
	_pawnshop_modal = Control.new()
	_pawnshop_modal.size = Vector2(640, 360)
	_pawnshop_modal.z_index = 100
	_pawnshop_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(_pawnshop_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.06, 0.02, 0.10, 0.84)
	_pawnshop_modal.add_child(dim)
	MODAL_UI.create_gothic_panel(_pawnshop_modal, Rect2(26, 22, 588, 316), Color(0.84, 0.44, 1.0))

	var ttl := Label.new()
	ttl.text = XMAS_EVENT.PAWNSHOP_TITLE
	ttl.position = Vector2(40, 34)
	ttl.size = Vector2(560, 22)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 14)
	ttl.add_theme_color_override("font_color", Color(0.88, 0.48, 1.0))
	_pawnshop_modal.add_child(ttl)

	SettingsManager.stop_gamepad_vibration()
	var awaken_cost := 80 + _pawn_awaken_count * 60
	var awaken_capped := _pawn_awaken_count >= 3
	var bm_min_hp := maxi(1, int(round(float(player.max_hp) * 0.30)))
	var bm_capped := _blood_moon_deals >= 2
	var deals := [
		{
			"title": "典当魂甲",
			"cost": "代价：最大生命 -18%（需 >55 上限）",
			"reward": "回报：立刻连选 2 次魂印",
			"color": Color(0.95, 0.32, 0.48),
			"disabled": player.max_hp <= 55,
			"fn": _pawn_deal_soul_armor,
		},
		{
			"title": "血月永燃 (%d/2)" % _blood_moon_deals,
			"cost": ("已达本局上限 (2/2)" if bm_capped else ("需实血 > %d（当前 %d）" % [bm_min_hp, player.hp] if player.hp <= bm_min_hp else "代价：当前 50% 实血转为虚血 (锁留4.5s)")),
			"reward": "回报：本局独立全伤 ×1.15 + 魂焰回满",
			"color": Color(1.0, 0.56, 0.24),
			"disabled": bm_capped or player.hp <= bm_min_hp,
			"fn": _pawn_deal_blood_moon.bind(bm_min_hp),
		},
		{
			"title": "神兵觉醒 (%d/3)" % _pawn_awaken_count,
			"cost": ("已达本局上限 (3/3)" if awaken_capped else ("代价：消耗 %d 灵魂（当前 %d）" % [awaken_cost, CombatJuice.soul_points])),
			"reward": "回报：暴击率 +12% / 暴伤 +25% + " + ("魂焰回满" if (SettingsManager.challenge_trial == "one_hp_asura" and not _in_dojo_mode) else "回复35%血"),
			"color": Color(0.36, 0.96, 0.76),
			"disabled": awaken_capped or CombatJuice.soul_points < awaken_cost,
			"fn": _pawn_deal_weapon_awaken.bind(awaken_cost),
		},
		{
			"title": "典当视力" + (" (已典)" if CombatJuice.pawn_vision_active else ""),
			"cost": ("本局已典当双目" if CombatJuice.pawn_vision_active else "代价：本局视野暗角收窄（深渊暗雾）"),
			"reward": "回报：暴伤 +45% + 灵魂 ×1.25 + 魂焰回满",
			"color": Color(0.72, 0.44, 1.0),
			"disabled": CombatJuice.pawn_vision_active,
			"fn": _pawn_deal_vision,
		},
		{
			"title": "典当时间" + (" (已典)" if CombatJuice.pawn_time_active else ""),
			"cost": ("本局已典当流光" if CombatJuice.pawn_time_active else "代价：全敌移速与攻势加速 ×1.18"),
			"reward": "回报：技能CD -28% + 攻速 +12% + 灵魂 ×1.20",
			"color": Color(0.38, 0.84, 1.0),
			"disabled": CombatJuice.pawn_time_active,
			"fn": _pawn_deal_time,
		}
	]

	var first_b: Button = null
	var deal_btns: Array = []
	for i in range(deals.size()):
		var d: Dictionary = deals[i]
		var btn := Button.new()
		btn.position = Vector2(34 + i * 115, 74)
		btn.size = Vector2(111, 198)
		btn.clip_contents = true
		btn.disabled = bool(d.get("disabled", false))
		btn.pressed.connect(d["fn"])
		MODAL_UI.style_gothic_button(btn, d["color"])
		_pawnshop_modal.add_child(btn)
		deal_btns.append(btn)
		if first_b == null and not btn.disabled:
			first_b = btn

		var bar := ColorRect.new()
		bar.size = Vector2(107, 5)
		bar.position = Vector2(2, 2)
		bar.color = Color(0.36, 0.34, 0.42, 0.55) if btn.disabled else d["color"]
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(bar)

		var lbl := RichTextLabel.new()
		lbl.bbcode_enabled = false
		lbl.position = Vector2(5, 13)
		lbl.size = Vector2(101, 178)
		lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		lbl.add_theme_font_size_override("normal_font_size", 9)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = "%s\n\n%s\n\n%s" % [d["title"], d["cost"], d["reward"]]
		if btn.disabled:
			lbl.modulate = Color(0.55, 0.55, 0.62, 0.78)
		btn.add_child(lbl)

	var heist_btn := Button.new()
	heist_btn.text = ("已赊账（本局限 1 次）" if _pawnshop_heist_used else "⚠ 强行赊账（免费+1魂印+35魂焰 · 下房双讨债人）")
	heist_btn.position = Vector2(46, 292)
	heist_btn.size = Vector2(344, 32)
	heist_btn.clip_text = true
	heist_btn.add_theme_font_size_override("font_size", 9)
	heist_btn.disabled = _pawnshop_heist_used
	heist_btn.pressed.connect(_pawn_deal_heist)
	MODAL_UI.style_gothic_button(heist_btn, Color(1.0, 0.30, 0.42))
	_pawnshop_modal.add_child(heist_btn)

	var leave_btn := Button.new()
	leave_btn.text = "转身离开（不签契约）"
	leave_btn.position = Vector2(402, 292)
	leave_btn.size = Vector2(192, 32)
	leave_btn.clip_text = true
	leave_btn.add_theme_font_size_override("font_size", 11)
	leave_btn.pressed.connect(func(): _close_pawnshop(false, false))
	MODAL_UI.style_gothic_button(leave_btn, Color(0.72, 0.76, 0.86))
	_pawnshop_modal.add_child(leave_btn)
	MODAL_UI.wire_grid_focus([deal_btns, [heist_btn, leave_btn]])
	if is_instance_valid(first_b):
		first_b.grab_focus()
	else:
		leave_btn.grab_focus()

func _open_codex_modal() -> void:
	MetaModals.open_codex_modal(self)

func _open_history_modal() -> void:
	MetaModals.open_history_modal(self)

func _start_secret_act4() -> void:
	if _reloading_scene or _in_secret_act4:
		return
	_in_secret_act4 = true
	_run_history_recorded = false
	_cursed_trial_active = false
	_cursed_trial_timer = 0.0
	_pending_wave2.clear()
	_clear_blood_moon_event(false)
	CombatJuice.set_combat_bgm_intensity(true)
	if is_instance_valid(player) and player.has_method("reset_room_combat_limits"):
		player.reset_room_combat_limits()
	_next_void_altar_asura_boost = false
	_void_altar_asura_hp_boost = false
	if not _act3_souls_paid:
		_unlock_act3_clear_achievements()
		CombatJuice.award_run_souls(true)
		_act3_souls_paid = true
		if is_instance_valid(_ghost_runner) and not _in_boss_rush and _endless_loop == 1:
			_act3_ghost_result = _ghost_runner.finish_run(true, CombatJuice.get_run_seconds())
			CombatJuice.run_ghost_has_best = bool(_act3_ghost_result.get("has_best", false))
			CombatJuice.run_ghost_is_pb = bool(_act3_ghost_result.get("is_pb", false))
			CombatJuice.run_ghost_delta = float(_act3_ghost_result.get("delta", 0.0))
	_active_room_act = 4
	_active_room_is_boss = true
	if is_instance_valid(_room_sub_label):
		_room_sub_label.text = "第四幕 · 终焉镜渊 · 斩断自我"
	CombatJuice.reset_payout_counters()
	CombatJuice.mirror_walls_active = true
	_apply_act_atmosphere(4)
	_play_room_fade_in()
	for echo in get_tree().get_nodes_in_group("shadow_echoes"):
		if is_instance_valid(echo):
			echo.queue_free()
	for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()
	CombatJuice.clear_active_vfx()
	for ef in effects_layer.get_children():
		if is_instance_valid(ef) and not ef.has_meta("_vfx_pooled"):
			ef.queue_free()
	for en in enemy_container.get_children():
		if is_instance_valid(en):
			en.queue_free()
	_active_boss = null
	if is_instance_valid(player):
		var cam := player.get_node_or_null("Camera2D")
		if is_instance_valid(cam):
			cam.set("active_boss", null)
	_room_cleared = false
	_clear_portals()
	if is_instance_valid(_end_modal):
		_end_modal.visible = false
		_end_modal.queue_free()
		_end_modal = null
	player.global_position = Vector2(96, 300)
	player.velocity = Vector2.ZERO
	if SettingsManager.challenge_trial == "one_hp_asura" and not _in_dojo_mode:
		player.soul_aegis_charges = maxi(player.soul_aegis_charges, 1)
		player.soul_flame = 100.0
		player._flame_decay_delay = 3.5
		player._emit_stats()
	else:
		player.heal(int(round(float(player.max_hp) * 0.60)))
	_show_boss_bar()
	_last_boss_ratio = 1.0
	_boss_hp_lag_fill.size.x = 316.0
	var room_data: Dictionary = ChapterData.SECRET_ACT4_ROOM
	_build_room_geometry(String(room_data["layout"]))
	_room_label.text = "%s (终极真结局)" % String(room_data["name"])
	background.texture = BG_ABYSS
	if is_instance_valid(_parallax_mid):
		_parallax_mid.texture = PARALLAX_ABYSS
		_parallax_mid.modulate = Color(0.86, 0.90, 1.0, 0.92)
	CombatJuice.play_bgm_track("bgm_mirror_boss", 0.5)
	CombatJuice.spawn_callout(Vector2(210, 128), "隐藏第四幕 · 镜渊自我战!", Color(1.0, 0.34, 0.56), effects_layer)
	MODAL_UI.show_narrative_subtitle(hud, "极夜冰镜残影", "「三枚圣夜记忆已归位——踏入冰镜，斩断与你同源的极夜执念吧。」", Color(0.56, 0.96, 1.0), 2.8)
	for s in room_data["spawns"]:
		_spawn_enemy(s["type"], float(s["x"]), float(s["y"]), bool(s["elite"]))
	get_tree().paused = false

func _enter_forge_room() -> void:
	_clear_blood_moon_event(false)
	for p_f in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(p_f):
			p_f.queue_free()
	CombatJuice.clear_active_vfx()
	if is_instance_valid(effects_layer):
		for ef_c in effects_layer.get_children():
			if is_instance_valid(ef_c) and not ef_c.has_meta("_vfx_pooled"):
				ef_c.queue_free()
	_in_forge_room = true
	_forge_used = false
	_room_cleared = true
	_pending_wave2.clear()
	_clear_portals()
	for echo in get_tree().get_nodes_in_group("shadow_echoes"):
		if is_instance_valid(echo):
			echo.queue_free()
	_active_room_act = 1
	_build_room_geometry("sanctuary_hub")
	_apply_act_atmosphere(1)
	_play_room_fade_in()
	background.texture = BG_DUNGEON
	if is_instance_valid(_parallax_mid):
		_parallax_mid.texture = PARALLAX_DUNGEON
		_parallax_mid.modulate = Color.WHITE
	if is_instance_valid(_room_decor_root):
		var anvil := Sprite2D.new()
		anvil.texture = PROP_FORGE_ANVIL
		anvil.position = Vector2(320.0, 314.0)
		anvil.scale = Vector2(1.4, 1.4)
		_room_decor_root.add_child(anvil)
		CombatJuice.spawn_additive_glow(Vector2(320.0, 304.0), Color(1.0, 0.56, 0.18, 0.45), 1.5, _room_decor_root, 1)
	CombatJuice.play_bgm_track("bgm_sanctuary", 0.75)
	CombatJuice.set_combat_bgm_intensity(false)
	CombatJuice.play_sfx("anvil_clang", 0.04, -2.0)
	player.global_position = Vector2(96, 300)
	player.velocity = Vector2.ZERO
	_room_label.text = "❄ 【北极霜炉 · 圣诞锻造房】重铸圣夜神兵或熔铸双神魂印"
	if is_instance_valid(_room_sub_label):
		_room_sub_label.text = "安全缓冲房 · 自由与残魂铁砧交互"
	MODAL_UI.show_narrative_subtitle(hud, "北极铁匠", "「壁炉未冷，寒铁可重铸……把你的圣诞神兵与旧印放上雪砧吧。」", Color(1.0, 0.74, 0.32), 2.8)
	_spawn_branch_portal(320.0, "forge_talk", "【残魂铁砧】", "重铸武器词缀 / 熔铸双神魂印", Color(1.0, 0.62, 0.22))
	_spawn_branch_portal(545.0, "forge_leave", "【启程传送门】", "离开铁匠铺，前往下一区域", Color(0.42, 0.92, 1.0))
	_refresh_dynamic_key_prompts()
	_portal_grace_timer = 0.45

func _show_forge_modal() -> void:
	CombatJuice.cancel_hitstop()
	SettingsManager.stop_gamepad_vibration()
	get_tree().paused = true
	if is_instance_valid(_forge_modal):
		_forge_modal.queue_free()
	_forge_modal = Control.new()
	_forge_modal.size = Vector2(640, 360)
	_forge_modal.z_index = 100
	_forge_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(_forge_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.05, 0.03, 0.02, 0.84)
	_forge_modal.add_child(dim)
	MODAL_UI.create_gothic_panel(_forge_modal, Rect2(26, 22, 588, 316), Color(1.0, 0.62, 0.22))

	var ttl := Label.new()
	ttl.text = XMAS_EVENT.FORGE_TITLE
	ttl.position = Vector2(40, 34)
	ttl.size = Vector2(560, 22)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 13)
	ttl.add_theme_color_override("font_color", Color(1.0, 0.76, 0.34))
	_forge_modal.add_child(ttl)

	var cur_wid: String = player.weapon_id
	var cur_winfo: Dictionary = WeaponData.get_weapon(cur_wid)
	var cur_wlvl := WeaponMasteryData.get_level(CombatJuice.get_weapon_mastery_xp(cur_wid))
	var active_trial_f := "" if _in_dojo_mode else SettingsManager.challenge_trial
	var has_avail_duo := false
	for d_chk in BOON_MANAGER.DUO_BOONS:
		if not player.boons.has(String(d_chk["id"])) and not BOON_MANAGER.is_duo_banned_in_trial(d_chk, active_trial_f):
			has_avail_duo = true
			break
	var can_fuse: bool = player.boons.size() >= 2 and has_avail_duo
	var opts := [
		{
			"title": "锯齿重铸 (%d/3 层)" % player.forge_serrated_stacks,
			"cost": "免费锻造（每房 1 次）" if player.forge_serrated_stacks < 3 else "已达上限 (3层)",
			"reward": "武器永久附魔「流血锯齿」：全伤独立 +18%",
			"color": Color(1.0, 0.38, 0.34),
			"disabled": player.forge_serrated_stacks >= 3,
			"fn": _forge_serrated,
		},
		{
			"title": "镜面重铸 (%d/2 层)" % player.forge_prism_stacks,
			"cost": "免费锻造（每房 1 次）" if player.forge_prism_stacks < 2 else "已达上限 (2层)",
			"reward": "武器永久附魔「镜渊棱镜」：挥斩 35% 几率附加折射剑气",
			"color": Color(0.42, 0.94, 1.0),
			"disabled": player.forge_prism_stacks >= 2,
			"fn": _forge_prism,
		},
		{
			"title": "魂印熔铸",
			"cost": ("代价：献祭末尾 2 枚已有魂印（当前 %d 枚）" % player.boons.size()) if can_fuse else ("双神共鸣池已全部解锁，无法继续熔铸" if not has_avail_duo else "需要至少 2 枚已有魂印"),
			"reward": "回报：立刻获得 1 枚高阶双神共鸣魂印 + 回复 30% 生命",
			"color": Color(1.0, 0.82, 0.32),
			"disabled": not can_fuse,
			"fn": _forge_fuse_boons,
		},
		{
			"title": "神兵淬火 · %s Lv.%d" % [String(cur_winfo["name"]), cur_wlvl],
			"cost": "免费锻造（每房 1 次）",
			"reward": ("已满级超限淬火：本局额外 +12% 全伤 · +6% 暴击 · +25 魂焰" if cur_wlvl >= 4 else ("当前神兵精通 +%d XP（解锁 Lv.2/3/4 觉醒）并回复 +25 魂焰" % WeaponMasteryData.TEMPER_XP)),
			"color": Color(0.76, 0.56, 1.0),
			"disabled": false,
			"fn": _forge_temper_mastery,
		}
	]
	var btns: Array = []
	for i in range(opts.size()):
		var o: Dictionary = opts[i]
		var col_i: int = i % 2
		var row_i: int = i >> 1
		var btn := Button.new()
		btn.position = Vector2(40 + col_i * 286, 66 + row_i * 106)
		btn.size = Vector2(274, 98)
		btn.disabled = bool(o["disabled"])
		btn.pressed.connect(o["fn"])
		MODAL_UI.style_gothic_button(btn, o["color"])
		_forge_modal.add_child(btn)
		btns.append(btn)
		var lbl := RichTextLabel.new()
		lbl.bbcode_enabled = false
		lbl.position = Vector2(10, 8)
		lbl.size = Vector2(254, 82)
		lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("normal_font_size", 10)
		lbl.text = "%s\n%s\n%s" % [o["title"], o["cost"], o["reward"]]
		if btn.disabled:
			lbl.modulate = Color(0.55, 0.55, 0.62, 0.78)
		btn.add_child(lbl)

	var leave_b := Button.new()
	leave_b.text = "暂不锻造，离开铁砧"
	leave_b.position = Vector2(210, 286)
	leave_b.size = Vector2(220, 32)
	leave_b.clip_text = true
	leave_b.pressed.connect(_close_forge.bind(false))
	MODAL_UI.style_gothic_button(leave_b, Color(0.76, 0.78, 0.88))
	_forge_modal.add_child(leave_b)
	MODAL_UI.wire_grid_focus([[btns[0], btns[1]], [btns[2], btns[3]], [leave_b]])

	var first_focus: Button = leave_b
	for fb in btns:
		if fb is Button and not (fb as Button).disabled:
			first_focus = fb as Button
			break
	first_focus.grab_focus()

func _forge_serrated() -> void:
	if _forge_used:
		return
	player.forge_serrated_stacks = mini(3, player.forge_serrated_stacks + 1)
	CombatJuice.play_sfx("anvil_clang", 0.04, -1.0)
	CombatJuice.spawn_callout(player.global_position + Vector2(-36, -32), "✦ 锯齿重铸完成！全伤 +18%", Color(1.0, 0.42, 0.34), effects_layer)
	_close_forge(true)

func _forge_prism() -> void:
	if _forge_used:
		return
	player.forge_prism_stacks = mini(2, player.forge_prism_stacks + 1)
	CombatJuice.play_sfx("anvil_clang", 0.06, -1.0)
	CombatJuice.spawn_callout(player.global_position + Vector2(-36, -32), "✦ 镜面重铸完成！挥斩附加折射剑气", Color(0.45, 0.96, 1.0), effects_layer)
	_close_forge(true)

func _forge_fuse_boons() -> void:
	if _forge_used or player.boons.size() < 2:
		return
	var active_trial := "" if _in_dojo_mode else SettingsManager.challenge_trial
	var preferred: Array = []
	var fallback_duos: Array = []
	var duo_req_map: Dictionary = {}
	for d in BOON_MANAGER.DUO_BOONS:
		var did := String(d["id"])
		var reqs: Array = d.get("requires", [])
		duo_req_map[did] = reqs
		if player.boons.has(did) or BOON_MANAGER.is_duo_banned_in_trial(d, active_trial):
			continue
		var matched := 0
		for rq in reqs:
			if player.boons.has(String(rq)):
				matched += 1
		if matched > 0:
			preferred.append(did)
		else:
			fallback_duos.append(did)
	var pool: Array = preferred if not preferred.is_empty() else fallback_duos
	if pool.is_empty():
		CombatJuice.play_sfx("hit_impact", 0.05, -8.0)
		CombatJuice.spawn_callout(player.global_position + Vector2(-46, -36), "双神共鸣池已全满，未消耗魂印", Color(0.86, 0.78, 0.56), effects_layer)
		return
	var all_keys: Array = player.boons.keys()
	var base_keys: Array = []
	var other_keys: Array = []
	for k in all_keys:
		if String(k).begins_with("duo_"):
			other_keys.append(k)
		else:
			base_keys.append(k)
	var sac_order: Array = base_keys + other_keys
	for _i in range(2):
		if not sac_order.is_empty():
			player.boons.erase(sac_order.pop_back())
	var pick_id: String = pool[RunRng.pick_index(RunRng.loot(), pool.size())]
	for rq in duo_req_map.get(pick_id, []):
		var rq_id := String(rq)
		if not player.boons.has(rq_id):
			player.grant_boon(rq_id)
	player.grant_boon(pick_id)
	player.heal(int(round(float(player.max_hp) * 0.30)))
	_update_boon_list_label()
	CombatJuice.play_sfx("anvil_clang", 0.03, 0.0)
	CombatJuice.play_sfx("debt_clear", 0.04, -2.0)
	CombatJuice.spawn_callout(player.global_position + Vector2(-46, -36), "✦ 魂印熔铸成功！双神共鸣降临 +30%血", Color(1.0, 0.86, 0.34), effects_layer)
	_close_forge(true)

func _forge_temper_mastery() -> void:
	if _forge_used:
		return
	var cur_lvl := CombatJuice.get_weapon_mastery_level(player.weapon_id)
	if cur_lvl >= 4:
		player.pawn_dmg_bonus += 0.12
		player.pawn_crit_chance_bonus += 0.06
		player.soul_flame = minf(100.0, player.soul_flame + 25.0)
		player._flame_decay_delay = 3.5
		player._emit_stats()
		CombatJuice.play_sfx("anvil_clang", 0.04, -1.0)
		CombatJuice.spawn_callout(player.global_position + Vector2(-50, -34), "✦ 满级超限淬火！本局全伤 +12% · 暴击 +6%", Color(1.0, 0.86, 0.36), effects_layer)
	else:
		CombatJuice.add_weapon_mastery_xp(player.weapon_id, WeaponMasteryData.TEMPER_XP, player.global_position, effects_layer)
		player.soul_flame = minf(100.0, player.soul_flame + 25.0)
		player._flame_decay_delay = 3.5
		player._emit_stats()
		CombatJuice.play_sfx("anvil_clang", 0.04, -1.0)
		CombatJuice.spawn_callout(player.global_position + Vector2(-46, -34), "✦ 神兵淬火！精通 +%d XP · +25 魂焰" % WeaponMasteryData.TEMPER_XP, Color(0.78, 0.58, 1.0), effects_layer)
	_close_forge(true)

func _close_forge(did_forge: bool) -> void:
	if did_forge:
		_forge_used = true
	if is_instance_valid(_forge_modal):
		_forge_modal.visible = false
		_forge_modal.queue_free()
		_forge_modal = null
	get_tree().paused = false
	_portal_grace_timer = 0.45

func _enter_pawnshop_room() -> void:
	_clear_blood_moon_event(false)
	for p_p in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(p_p):
			p_p.queue_free()
	CombatJuice.clear_active_vfx()
	if is_instance_valid(effects_layer):
		for ef_p in effects_layer.get_children():
			if is_instance_valid(ef_p) and not ef_p.has_meta("_vfx_pooled"):
				ef_p.queue_free()
	_in_pawnshop_room = true
	_pawnshop_traded = false
	_room_cleared = true
	_pending_wave2.clear()
	_clear_portals()
	for echo in get_tree().get_nodes_in_group("shadow_echoes"):
		if is_instance_valid(echo):
			echo.queue_free()
	_active_room_act = 2
	_build_room_geometry("sanctuary_hub")
	_populate_room_decor(false, true)
	_apply_act_atmosphere(2)
	_play_room_fade_in()
	background.texture = BG_BLOODMOON
	CombatJuice.play_sfx("pawn_whisper", 0.04, -2.0)
	MODAL_UI.show_narrative_subtitle(hud, "顽皮清单掌柜", "「善恶与魂火皆可称重……平安夜里，你愿典当哪一寸灵魂？」", Color(0.92, 0.58, 1.0), 2.8)
	if is_instance_valid(_parallax_mid):
		_parallax_mid.texture = PARALLAX_BLOOD
		_parallax_mid.modulate = Color.WHITE
	CombatJuice.play_bgm_track("bgm_sanctuary", 0.75)
	CombatJuice.set_combat_bgm_intensity(false)
	player.global_position = Vector2(96, 300)
	player.velocity = Vector2.ZERO
	_room_label.text = "❄ 【顽皮当铺 · 圣夜缓冲房】自由走动与顽皮掌柜交易"
	if is_instance_valid(_room_sub_label):
		_room_sub_label.text = "炉火安全房 · 自由与顽皮掌柜交易"
	CombatJuice.spawn_callout(Vector2(215, 136), "欢迎踏入黑渊当铺 — 走近中央祭台与掌柜交易", Color(0.88, 0.48, 1.0), effects_layer)
	_spawn_branch_portal(320.0, "pawnshop_talk", "【暗渊掌柜祭台】", "典当血量/灵魂换取恶魔神契", Color(0.86, 0.38, 1.0))
	_spawn_branch_portal(545.0, "pawnshop_leave", "【启程传送门】", "离开当铺，前往下一区域", Color(0.42, 0.92, 1.0))
	_refresh_dynamic_key_prompts()
	_portal_grace_timer = 0.45

func _pawn_deal_soul_armor() -> void:
	if _pawnshop_traded or not is_instance_valid(_pawnshop_modal) or not _pawnshop_modal.visible:
		return
	if player.max_hp > 55:
		player.max_hp = maxi(40, int(round(float(player.max_hp) * 0.82)))
		player.hp = mini(player.hp, player.max_hp)
		CombatJuice.run_pawn_contracts.append("典当魂甲")
		player._emit_stats()
		_close_pawnshop(true)

func _pawn_deal_blood_moon(bm_min_hp: int) -> void:
	if _pawnshop_traded or not is_instance_valid(_pawnshop_modal) or not _pawnshop_modal.visible:
		return
	if _blood_moon_deals < 2 and player.hp > bm_min_hp:
		var cut := maxi(1, int(round(float(player.hp) * 0.50)))
		if player.hp - cut < 1:
			cut = maxi(0, player.hp - 1)
		player.hp -= cut
		if not (SettingsManager.challenge_trial == "iron_discipline" and not _in_dojo_mode):
			player.rally_hp = minf(float(player.max_hp - player.hp), player.rally_hp + float(cut))
			player._rally_hold_timer = 4.5
		player.pawn_indep_mult *= 1.15
		player.soul_flame = 100.0
		player._flame_decay_delay = 3.5
		_blood_moon_deals += 1
		CombatJuice.run_pawn_contracts.append("血月永燃")
		player._emit_stats()
		_close_pawnshop(false)

func _pawn_deal_weapon_awaken(awaken_cost: int) -> void:
	if _pawnshop_traded or not is_instance_valid(_pawnshop_modal) or not _pawnshop_modal.visible:
		return
	if _pawn_awaken_count < 3 and CombatJuice.soul_points >= awaken_cost:
		CombatJuice.soul_points -= awaken_cost
		CombatJuice._save_data()
		_pawn_awaken_count += 1
		CombatJuice.run_pawn_contracts.append("神兵觉醒")
		player.pawn_crit_chance_bonus += 0.12
		player.pawn_crit_mult_bonus += 0.25
		if SettingsManager.challenge_trial == "one_hp_asura" and not _in_dojo_mode:
			player.soul_flame = 100.0
			player._flame_decay_delay = 3.5
		else:
			player.heal(int(round(float(player.max_hp) * 0.35)))
		player._emit_stats()
		_close_pawnshop(false)

func _pawn_deal_heist() -> void:
	if _pawnshop_traded or not is_instance_valid(_pawnshop_modal) or not _pawnshop_modal.visible:
		return
	if not _pawnshop_heist_used:
		_pawnshop_heist_used = true
		_pawnshop_debt_owed = true
		CombatJuice.run_pawn_contracts.append("强行赊账")
		player.soul_flame = minf(100.0, player.soul_flame + 35.0)
		player._flame_decay_delay = 3.5
		player._emit_stats()
		CombatJuice.play_sfx("boss_roar", 0.04, -3.0)
		MODAL_UI.show_narrative_subtitle(hud, "顽皮清单掌柜", "「你已被划入最黑的顽皮清单……下一个房间，讨债人将亲自上门！」", Color(1.0, 0.30, 0.42), 2.8)
		_close_pawnshop(false, true)
		_pending_boon_picks = 1
		_show_boon_modal()

func _pawn_deal_vision() -> void:
	if _pawnshop_traded or not is_instance_valid(_pawnshop_modal) or not _pawnshop_modal.visible:
		return
	if not CombatJuice.pawn_vision_active:
		CombatJuice.pawn_vision_active = true
		CombatJuice.run_pawn_contracts.append("典当视力")
		CombatJuice._last_vig_mode = -1
		player.pawn_crit_mult_bonus += 0.45
		player.soul_flame = 100.0
		player._flame_decay_delay = 3.5
		player._emit_stats()
		MODAL_UI.show_narrative_subtitle(hud, "暗渊掌柜", "「收下你的光明……从此，只凭杀意听风辨刃吧！」", Color(0.76, 0.48, 1.0), 2.8)
		_close_pawnshop(false, true)

func _pawn_deal_time() -> void:
	if _pawnshop_traded or not is_instance_valid(_pawnshop_modal) or not _pawnshop_modal.visible:
		return
	if not CombatJuice.pawn_time_active:
		CombatJuice.pawn_time_active = true
		CombatJuice.run_pawn_contracts.append("典当时间")
		player._dash_cd = 0.0
		player._skill1_cd = 0.0
		player._skill2_cd = 0.0
		player._pact_cd = 0.0
		player._air_slam_cd = 0.0
		player.soul_flame = 100.0
		player._flame_decay_delay = 3.5
		player._emit_stats()
		MODAL_UI.show_narrative_subtitle(hud, "暗渊掌柜", "「沙漏倒转……敌刃虽疾，然汝之剑速更胜流光！」", Color(0.42, 0.88, 1.0), 2.8)
		_close_pawnshop(false, true)

func _close_pawnshop(grant_double_boon: bool, signed_deal: bool = true) -> void:
	if signed_deal:
		_pawnshop_traded = true
		CombatJuice.unlock_achievement("pawn_client")
		CombatJuice.play_sfx("pawn_whisper", 0.05, -1.0)
	if is_instance_valid(_pawnshop_modal):
		_pawnshop_modal.visible = false
		_pawnshop_modal.queue_free()
		_pawnshop_modal = null
	get_tree().paused = false
	CombatJuice.play_sfx("boon_chime", 0.08, -2.0)
	if _in_pawnshop_room:
		_portal_grace_timer = 0.45
		if signed_deal:
			CombatJuice.spawn_callout(player.global_position + Vector2(0, -24), "契约已成！请走入右侧启程传送门", Color(0.86, 0.48, 1.0), effects_layer)
	else:
		_start_room(_current_room + 1)
	if grant_double_boon:
		_pending_boon_picks = 2
		_show_boon_modal()

func _show_boon_modal(exclude_ids: Array = []) -> void:
	CombatJuice.cancel_hitstop()
	SettingsManager.stop_gamepad_vibration()
	get_tree().paused = true
	for eid in exclude_ids:
		if not _boon_session_excluded.has(eid):
			_boon_session_excluded.append(eid)
	var active_trial := "" if _in_dojo_mode else SettingsManager.challenge_trial
	_current_choices = BOON_MANAGER.pick_three(player.boons, _boon_session_excluded, _boon_miss_streak, active_trial)
	if exclude_ids.is_empty():
		var has_synergy := false
		for ch_b in _current_choices:
			var bid := String(ch_b.get("id", ""))
			if BOON_MANAGER.get_unlocked_duo_hint(bid, player.boons, active_trial) != "" or bool(ch_b.get("is_duo", false)):
				has_synergy = true
				break
		_boon_miss_streak = 0 if has_synergy else (_boon_miss_streak + 1)

	if is_instance_valid(_boon_modal):
		_boon_modal.queue_free()

	_boon_modal = Control.new()
	_boon_modal.size = Vector2(640, 360)
	_boon_modal.z_index = 100
	_boon_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(_boon_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.04, 0.03, 0.08, 0.84)
	_boon_modal.add_child(dim)

	var title := Label.new()
	title.text = "魂印抉择 — 选择一项机制质变（按 1 / 2 / 3、手柄方向键或鼠标点击）"
	title.position = Vector2(0, 42)
	title.size = Vector2(640, 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	_boon_modal.add_child(title)

	var reroll_cost := mini(120, 15 + _boon_reroll_count * 15)
	var reroll_btn := Button.new()
	reroll_btn.size = Vector2(236, 26)
	reroll_btn.position = Vector2(202, 314)
	reroll_btn.text = "灵魂重随 (消耗 %d 魂 · 当前 %d)" % [reroll_cost, CombatJuice.soul_points]
	reroll_btn.clip_text = true
	reroll_btn.disabled = CombatJuice.soul_points < reroll_cost
	MODAL_UI.style_gothic_button(reroll_btn, Color(0.45, 0.88, 1.0))
	reroll_btn.pressed.connect(func():
		if _boon_input_guard > 0.0:
			return
		if CombatJuice.soul_points >= reroll_cost:
			var prev_ids: Array = []
			for pc in _current_choices:
				prev_ids.append(String(pc.get("id", "")))
			CombatJuice.soul_points -= reroll_cost
			CombatJuice._save_data()
			_boon_reroll_count += 1
			CombatJuice.play_sfx("boon_chime", 0.08, -3.0)
			_show_boon_modal(prev_ids)
	)
	_boon_modal.add_child(reroll_btn)

	var first_card: Button = null
	var boon_cards: Array = []
	for i in range(_current_choices.size()):
		var b: Dictionary = _current_choices[i]
		var card := Button.new()
		var target_pos := Vector2(34 + i * 194, 84)
		card.position = target_pos + Vector2(0, 18)
		card.size = Vector2(184, 214)
		card.pivot_offset = Vector2(92, 107)
		card.modulate.a = 0.0
		card.clip_contents = true
		card.pressed.connect(_select_boon.bind(i))
		var scale_up := func():
			if card.has_meta("_htw") and is_instance_valid(card.get_meta("_htw")):
				(card.get_meta("_htw") as Tween).kill()
			var htw := card.create_tween()
			card.set_meta("_htw", htw)
			htw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			htw.tween_property(card, "scale", Vector2(1.04, 1.04), 0.10).set_trans(Tween.TRANS_QUAD)
		var scale_down := func():
			if card.has_meta("_htw") and is_instance_valid(card.get_meta("_htw")):
				(card.get_meta("_htw") as Tween).kill()
			var htw := card.create_tween()
			card.set_meta("_htw", htw)
			htw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			htw.tween_property(card, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD)
		card.mouse_entered.connect(scale_up)
		card.mouse_exited.connect(scale_down)
		card.focus_entered.connect(scale_up)
		card.focus_exited.connect(scale_down)
		MODAL_UI.style_gothic_button(card, b["color"])
		_boon_modal.add_child(card)
		boon_cards.append(card)
		if first_card == null:
			first_card = card

		var etw := card.create_tween()
		etw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		etw.set_parallel(true)
		etw.tween_property(card, "position", target_pos, 0.22).set_delay(float(i) * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		etw.tween_property(card, "modulate:a", 1.0, 0.20).set_delay(float(i) * 0.07)

		var accent := ColorRect.new()
		accent.size = Vector2(180, 5)
		accent.position = Vector2(2, 2)
		accent.color = b["color"]
		accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(accent)

		var tag := Label.new()
		tag.text = "[%d] %s" % [i + 1, b["tag"]]
		tag.position = Vector2(12, 14)
		tag.size = Vector2(160, 18)
		tag.add_theme_font_size_override("font_size", 10)
		tag.add_theme_color_override("font_color", b["color"])
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(tag)

		var b_name := Label.new()
		b_name.text = b["name"]
		b_name.position = Vector2(12, 34)
		b_name.size = Vector2(160, 24)
		b_name.add_theme_font_size_override("font_size", 15)
		b_name.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
		b_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(b_name)

		var divider := ColorRect.new()
		divider.position = Vector2(12, 60)
		divider.size = Vector2(160, 1)
		divider.color = Color(b["color"].r, b["color"].g, b["color"].b, 0.45)
		divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(divider)

		# RichTextLabel with AUTOWRAP_ARBITRARY guarantees strict CJK line wrapping inside card width
		var desc := RichTextLabel.new()
		desc.bbcode_enabled = false
		desc.fit_content = false
		desc.scroll_active = false
		desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		desc.text = String(b["desc"])
		desc.position = Vector2(12, 68)
		desc.size = Vector2(160, 96)
		desc.add_theme_font_size_override("normal_font_size", 11)
		desc.add_theme_color_override("default_color", Color(0.88, 0.90, 0.96))
		desc.add_theme_constant_override("line_separation", 4)
		var duo_hint: String = BOON_MANAGER.get_unlocked_duo_hint(String(b["id"]), player.boons, active_trial)
		if duo_hint != "":
			var hint_lbl := Label.new()
			hint_lbl.text = duo_hint
			hint_lbl.position = Vector2(10, 168)
			hint_lbl.size = Vector2(164, 18)
			hint_lbl.clip_text = true
			hint_lbl.add_theme_font_size_override("font_size", 10)
			hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
			hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(hint_lbl)
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(desc)

		var pick_hint := Label.new()
		pick_hint.text = "按 [A] 确认选择" if SettingsManager.using_gamepad else ("点击或按 [%d] 选择" % (i + 1))
		pick_hint.position = Vector2(12, 192)
		pick_hint.size = Vector2(160, 16)
		pick_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pick_hint.add_theme_font_size_override("font_size", 9)
		pick_hint.add_theme_color_override("font_color", Color(0.70, 0.74, 0.85, 0.85))
		pick_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(pick_hint)

	MODAL_UI.wire_grid_focus([boon_cards, [reroll_btn]])
	_boon_input_guard = 0.28
	if is_instance_valid(first_card):
		var f_tw := _boon_modal.create_tween()
		f_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		if f_tw.has_method("set_ignore_time_scale"):
			f_tw.call("set_ignore_time_scale", true)
		f_tw.tween_interval(0.28)
		f_tw.tween_callback(func():
			if is_instance_valid(_boon_modal) and is_instance_valid(first_card):
				MODAL_UI.ensure_modal_focus(_boon_modal, first_card)
		)

func _select_boon(idx: int) -> void:
	if _boon_input_guard > 0.0 or not is_instance_valid(_boon_modal) or not _boon_modal.visible:
		return
	if idx < 0 or idx >= _current_choices.size():
		return
	_boon_input_guard = 0.28
	_boon_modal.visible = false
	_boon_modal.queue_free()
	_boon_modal = null
	_boon_session_excluded.clear()
	var chosen: Dictionary = _current_choices[idx]
	player.grant_boon(chosen["id"])
	_update_boon_list_label()
	CombatJuice.play_sfx("boon_chime", 0.06, -3.0)
	CombatJuice.spawn_callout(player.global_position, "获得【%s】" % chosen["name"], chosen["color"], effects_layer)
	_pending_boon_picks = maxi(0, _pending_boon_picks - 1)
	if _pending_boon_picks > 0:
		_show_boon_modal()
	else:
		get_tree().paused = false

func _on_player_died() -> void:
	_victory_delay_timer = -1.0
	if _in_dojo_mode:
		if is_instance_valid(player):
			player.hp = player.max_hp
			player.soul_flame = 100.0
			player._invuln_timer = 1.0
			player._emit_stats()
		return
	_show_end_modal(false)

func _compute_rank(victory: bool) -> String:
	if not victory:
		return "B · 雪夜幽暗行者"
	var score := CombatJuice.execute_count * 15 + CombatJuice.parry_count * 15 + CombatJuice.max_combo * 2
	if score >= 90:
		return "SSS · 永夜圣诞死神"
	elif score >= 50:
		return "S · 霜夜斩魂领主"
	return "A · 圣夜破晓骑士"

func _show_relic_modal() -> void:
	var active_trial := "" if _in_dojo_mode else SettingsManager.challenge_trial
	var choices := RelicData.pick_three(player.relics, active_trial)
	_relic_choices = choices
	_relic_input_guard = 0.24
	if choices.is_empty():
		if _pending_boon_picks > 0:
			_show_boon_modal()
		else:
			get_tree().paused = false
		return
	CombatJuice.cancel_hitstop()
	SettingsManager.stop_gamepad_vibration()
	get_tree().paused = true
	if is_instance_valid(_relic_modal):
		_relic_modal.queue_free()
	_relic_modal = Control.new()
	_relic_modal.size = Vector2(640, 360)
	_relic_modal.z_index = 100
	_relic_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(_relic_modal)
	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.04, 0.02, 0.06, 0.80)
	_relic_modal.add_child(dim)
	MODAL_UI.create_gothic_panel(_relic_modal, Rect2(38, 28, 564, 304), Color(1.0, 0.78, 0.30))
	var ttl := Label.new()
	ttl.text = "✦ 君主陨落 · 血月秘宝三选一（永久被动遗物）"
	ttl.position = Vector2(40, 40)
	ttl.size = Vector2(560, 22)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 14)
	ttl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	_relic_modal.add_child(ttl)
	var btns: Array = []
	for i in range(choices.size()):
		var rel: Dictionary = choices[i]
		var rid: String = String(rel["id"])
		var rcol: Color = rel["color"]
		var btn := Button.new()
		btn.position = Vector2(58 + i * 178, 78)
		btn.size = Vector2(166, 228)
		btn.pressed.connect(_pick_relic.bind(rid))
		btn.disabled = true
		MODAL_UI.style_gothic_button(btn, rcol)
		_relic_modal.add_child(btn)
		btns.append(btn)
		var icon := TextureRect.new()
		icon.texture = PROP_RELIC_PEDESTAL
		icon.position = Vector2(67, 14)
		icon.size = Vector2(32, 40)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(icon)
		var lbl := Label.new()
		lbl.position = Vector2(10, 62)
		lbl.size = Vector2(146, 138)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.98))
		lbl.text = "【%s】\n[%s]\n\n%s" % [String(rel["name"]), String(rel["tag"]), String(rel["desc"])]
		btn.add_child(lbl)
		var r_hint := Label.new()
		r_hint.text = "按 [A] 确认选择" if SettingsManager.using_gamepad else ("点击或按 [%d] 选择" % (i + 1))
		r_hint.position = Vector2(8, 204)
		r_hint.size = Vector2(150, 16)
		r_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r_hint.add_theme_font_size_override("font_size", 9)
		r_hint.add_theme_color_override("font_color", Color(0.76, 0.78, 0.88, 0.88))
		btn.add_child(r_hint)
	if btns.size() > 0:
		var first_rb: Button = btns[0]
		var rtw := _relic_modal.create_tween()
		rtw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		if rtw.has_method("set_ignore_time_scale"):
			rtw.call("set_ignore_time_scale", true)
		rtw.tween_interval(0.24)
		rtw.tween_callback(func():
			for b_i in btns:
				if is_instance_valid(b_i):
					b_i.disabled = false
			MODAL_UI.wire_focus_chain(btns, true)
			for b_lock in btns:
				if is_instance_valid(b_lock):
					var self_np: NodePath = (b_lock as Control).get_path_to(b_lock)
					(b_lock as Control).focus_neighbor_top = self_np
					(b_lock as Control).focus_neighbor_bottom = self_np
			if is_instance_valid(first_rb):
				first_rb.grab_focus()
		)

func _pick_relic(relic_id: String) -> void:
	if _relic_input_guard > 0.0 or not is_instance_valid(_relic_modal) or not _relic_modal.visible:
		return
	_relic_choices.clear()
	_relic_modal.visible = false
	_relic_modal.queue_free()
	_relic_modal = null
	var rel := RelicData.get_relic(relic_id)
	player.grant_relic(relic_id)
	_update_boon_list_label()
	CombatJuice.play_sfx("relic_claim", 0.03, -2.0)
	if is_instance_valid(effects_layer) and is_instance_valid(player):
		CombatJuice.spawn_callout(player.global_position + Vector2(-46, -38), "✦ 获得遗物【%s】！" % String(rel.get("name", relic_id)), rel.get("color", Color(1.0, 0.86, 0.38)) as Color, effects_layer)
	if _pending_boon_picks > 0:
		_show_boon_modal()
	else:
		get_tree().paused = false
		_portal_grace_timer = 0.45

func _unlock_act3_clear_achievements() -> void:
	CombatJuice.unlock_achievement("abyss_victor")
	if SettingsManager.heat_level >= 3:
		CombatJuice.unlock_achievement("heat_walker")
	if SettingsManager.challenge_trial != "standard" and not _in_dojo_mode:
		CombatJuice.unlock_achievement("trial_conqueror")
	if is_instance_valid(player) and player.relics.size() >= 4:
		CombatJuice.unlock_achievement("abyss_ascendant")
	if CombatJuice.pawn_vision_active and CombatJuice.pawn_time_active:
		CombatJuice.unlock_achievement("blind_chronos")

func _show_end_modal(victory: bool) -> void:
	EndModal.show(self, victory)

func _build_visual_tiles() -> void:
	for i in range(42):
		var s := Sprite2D.new()
		s.texture = TILE_STONE
		s.centered = false
		s.position = Vector2(i * 32, 328)
		s.z_index = -2
		add_child(s)

func _build_hud() -> void:
	HudController.build_hud(self)

func _refresh_dynamic_key_prompts() -> void:
	HudController.refresh_dynamic_key_prompts(self)

func _update_boon_list_label() -> void:
	HudController.update_boon_list_label(self)

func _on_player_stats_updated(hp: int, rally_hp: int, max_hp: int, flame: float, dash_cd: float, s1_cd: float, s2_cd: float, can_exec: bool, pact_cd: float, pact_active: float) -> void:
	HudController.on_player_stats_updated(self, hp, rally_hp, max_hp, flame, dash_cd, s1_cd, s2_cd, can_exec, pact_cd, pact_active)

func _update_cd_slot(key: String, cd: float) -> void:
	HudController.update_cd_slot(self, key, cd)

func _on_combo_changed(count: int) -> void:
	_combo_label.text = LOC.tf("hud_combo_fmt", [count]) if count >= 2 else ""

func _on_style_rank_changed(tier: int, letter: String, title: String, col: Color, progress: float, ranked_up: bool) -> void:
	HudController.on_style_rank_changed(self, tier, letter, title, col, progress, ranked_up)

func _on_weapon_changed(w_name: String, w_color: Color) -> void:
	_current_weapon_name = w_name
	_current_weapon_color = w_color
	_refresh_dynamic_key_prompts()

func _show_onboarding_tip(room_idx: int) -> void:
	HudController.show_onboarding_tip(self, room_idx)

func _play_room_fade_in() -> void:
	HudController.play_room_fade_in(self)

func _play_boss_intro_banner(boss_title: String, subtitle: String) -> void:
	HudController.play_boss_intro_banner(self, boss_title, subtitle)

func _on_boss_phase2_entered(boss_title: String, quote: String, accent_color: Color) -> void:
	if not SettingsManager.reduced_screen_fx and is_instance_valid(effects_layer):
		for b_node in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(b_node) and b_node.has_signal("boss_hp_changed"):
				var bp := (b_node as Node2D).global_position
				CombatJuice.spawn_ring_wave(bp, 14.0, 140.0, Color(0.56, 0.94, 1.0, 0.88), 0.38, effects_layer, 3.8, 1.0)
				CombatJuice.spawn_ring_wave(bp, 10.0, 105.0, accent_color, 0.30, effects_layer, 3.0, 1.0)
				CombatJuice.spawn_hit_sparks(bp, Vector2(0, -1), Color(0.82, 0.96, 1.0), 16, effects_layer)
				break
	HudController.on_boss_phase2_entered(self, boss_title, quote, accent_color)

func _open_heat_modal() -> void:
	MetaModals.open_heat_modal(self)
func _show_xmas_mystery_gift_modal() -> void:
	CombatJuice.cancel_hitstop()
	SettingsManager.stop_gamepad_vibration()
	get_tree().paused = true
	if is_instance_valid(_xmas_gift_modal):
		_xmas_gift_modal.queue_free()
	_xmas_gift_modal = Control.new()
	_xmas_gift_modal.size = Vector2(640, 360)
	_xmas_gift_modal.z_index = 100
	_xmas_gift_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(_xmas_gift_modal)
	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.03, 0.04, 0.08, 0.84)
	_xmas_gift_modal.add_child(dim)
	MODAL_UI.create_gothic_panel(_xmas_gift_modal, Rect2(38, 28, 564, 304), Color(1.0, 0.84, 0.34))
	var ttl := Label.new()
	ttl.text = "❄ 平安夜神秘礼盒 · 择一拆封（每局限定）"
	ttl.position = Vector2(40, 42)
	ttl.size = Vector2(560, 22)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 14)
	ttl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
	_xmas_gift_modal.add_child(ttl)
	var is_asura := SettingsManager.challenge_trial == "one_hp_asura" and not _in_dojo_mode
	var btns: Array = []
	for i in range(XMAS_EVENT.MYSTERY_GIFTS.size()):
		var g: Dictionary = XMAS_EVENT.MYSTERY_GIFTS[i]
		var gid := String(g["id"])
		var gcol: Color = g["color"]
		var btn := Button.new()
		btn.position = Vector2(58 + i * 178, 82)
		btn.size = Vector2(166, 220)
		btn.pressed.connect(_apply_xmas_mystery_gift.bind(gid))
		MODAL_UI.style_gothic_button(btn, gcol)
		_xmas_gift_modal.add_child(btn)
		btns.append(btn)
		var lbl := Label.new()
		lbl.position = Vector2(10, 16)
		lbl.size = Vector2(146, 188)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.98))
		var desc_txt := String(g["asura_desc"]) if is_asura else String(g["desc"])
		lbl.text = "【%s】\n[%s]\n\n%s" % [String(g["name"]), String(g["tag"]), desc_txt]
		btn.add_child(lbl)
	MODAL_UI.wire_focus_chain(btns, true)
	if not btns.is_empty():
		(btns[0] as Button).grab_focus()

func _apply_xmas_mystery_gift(gid: String) -> void:
	if not is_instance_valid(_xmas_gift_modal) or not _xmas_gift_modal.visible:
		return
	_xmas_gift_opened_this_run = true
	_xmas_gift_modal.visible = false
	_xmas_gift_modal.queue_free()
	_xmas_gift_modal = null
	CombatJuice.play_sfx("gift_burst", 0.04, -1.0)
	var is_asura := SettingsManager.challenge_trial == "one_hp_asura" and not _in_dojo_mode
	if gid == "gift_crimson_box":
		if is_instance_valid(player):
			if is_asura:
				player.soul_flame = maxf(0.0, player.soul_flame - 20.0)
			else:
				player.hp = maxi(1, player.hp - 18)
			var rel_choices := RelicData.pick_three(player.relics, SettingsManager.challenge_trial if not _in_dojo_mode else "")
			if not rel_choices.is_empty():
				player.grant_relic(String(rel_choices[0]["id"]))
			player._emit_stats()
		CombatJuice.bonus_souls += 45
		get_tree().paused = false
	elif gid == "gift_frost_box":
		if is_instance_valid(player):
			if is_asura:
				player.soul_aegis_charges = mini(2, player.soul_aegis_charges + 1)
				player._gain_soul_flame(50.0)
			else:
				player.heal(int(round(float(player.max_hp) * 0.35)))
				player._gain_soul_flame(40.0)
			player._emit_stats()
		_pending_boon_picks += 1
		_show_boon_modal()
	else:
		CombatJuice.bonus_souls += 90
		_xmas_krampus_curse_next = true
		_pending_boon_picks += 1
		_show_boon_modal()
	_portal_grace_timer = 0.45

func _show_sleigh_throne_gift_modal() -> void:
	CombatJuice.cancel_hitstop()
	SettingsManager.stop_gamepad_vibration()
	get_tree().paused = true
	if is_instance_valid(_xmas_gift_modal):
		_xmas_gift_modal.queue_free()
	_xmas_gift_modal = Control.new()
	_xmas_gift_modal.size = Vector2(640, 360)
	_xmas_gift_modal.z_index = 100
	_xmas_gift_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(_xmas_gift_modal)
	var dim := ColorRect.new()
	dim.size = Vector2(640, 360)
	dim.color = Color(0.03, 0.04, 0.08, 0.84)
	_xmas_gift_modal.add_child(dim)
	MODAL_UI.create_gothic_panel(_xmas_gift_modal, Rect2(88, 56, 464, 248), Color(1.0, 0.84, 0.34))
	var ttl := Label.new()
	ttl.text = "❄ 雪橇王座礼盒 · 战前补给二选一"
	ttl.position = Vector2(96, 70)
	ttl.size = Vector2(448, 22)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 14)
	ttl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
	_xmas_gift_modal.add_child(ttl)
	var is_asura := SettingsManager.challenge_trial == "one_hp_asura" and not _in_dojo_mode
	var btns: Array = []
	for i in range(XMAS_EVENT.SLEIGH_THRONE_GIFTS.size()):
		var sg: Dictionary = XMAS_EVENT.SLEIGH_THRONE_GIFTS[i]
		var sgid := String(sg["id"])
		var btn := Button.new()
		btn.position = Vector2(114 + i * 214, 108)
		btn.size = Vector2(198, 170)
		btn.pressed.connect(_apply_sleigh_throne_gift.bind(sgid))
		MODAL_UI.style_gothic_button(btn, sg["color"])
		_xmas_gift_modal.add_child(btn)
		btns.append(btn)
		var lbl := Label.new()
		lbl.position = Vector2(12, 20)
		lbl.size = Vector2(174, 134)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "【%s】\n\n%s" % [String(sg["name"]), String(sg["asura_desc"]) if is_asura else String(sg["desc"])]
		btn.add_child(lbl)
	MODAL_UI.wire_focus_chain(btns, true)
	if not btns.is_empty():
		(btns[0] as Button).grab_focus()

func _apply_sleigh_throne_gift(sgid: String) -> void:
	if not is_instance_valid(_xmas_gift_modal) or not _xmas_gift_modal.visible:
		return
	_xmas_gift_modal.visible = false
	_xmas_gift_modal.queue_free()
	_xmas_gift_modal = null
	CombatJuice.play_sfx("gift_burst", 0.04, -1.0)
	var is_asura := SettingsManager.challenge_trial == "one_hp_asura" and not _in_dojo_mode
	if sgid == "sleigh_heal":
		if is_instance_valid(player):
			if is_asura:
				player.soul_aegis_charges = mini(2, player.soul_aegis_charges + 1)
				player._gain_soul_flame(50.0)
			else:
				player.heal(int(round(float(player.max_hp) * 0.50)))
				player._gain_soul_flame(45.0)
			player.clear_transient_combat_states()
			player._emit_stats()
	else:
		if is_instance_valid(player):
			player._xmas_sleigh_bonus_mult += 0.15
		CombatJuice.bonus_souls += 35
	get_tree().paused = false
	_start_boss_rush_stage(_boss_rush_idx + 1)
