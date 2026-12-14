extends Node

signal combo_changed(count: int)
signal style_rank_changed(tier: int, letter: String, title: String, color: Color, progress: float, ranked_up: bool)
signal kills_changed(count: int)

var camera_shake_node: Node = null
var screen_fx_mat: ShaderMaterial = null

var combo_count: int = 0
var max_combo: int = 0
var kill_count: int = 0
var execute_count: int = 0
var parry_count: int = 0
var bonus_souls: int = 0
var endless_loop: int = 1
var lifetime_kills: int = 0
var lifetime_parries: int = 0
var unlocked_achievements: Dictionary = {}
var mirror_walls_active: bool = false
var in_title_screen: bool = true
var in_safe_room: bool = false
var blood_moon_frenzy_active: bool = false
var mirror_gambit_active: bool = false
var pawn_vision_active: bool = false
var pawn_time_active: bool = false
var run_pawn_contracts: Array[String] = []
var run_dual_harmony_count: int = 0
var run_exec_chain_count: int = 0
var run_chalice_uses: int = 0
var run_ghost_has_best: bool = false
var run_ghost_is_pb: bool = false
var run_ghost_delta: float = 0.0
var run_newly_unlocked_achs: Array[String] = []
var arena_right_x: float = 640.0

var _run_elapsed_sec: float = 0.0
var _combo_timer: float = 0.0
var _hitstop_end_usec: int = 0
var _in_hitstop: bool = false

var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_ui_players: Array[AudioStreamPlayer] = []
var _sfx_slot_meta: Array[Dictionary] = []
var _sfx_last_msec: Dictionary = {}
var _sfx_last_pitch: Dictionary = {}
var _sfx_ui_idx: int = 0
var _bgm_bus_idx: int = -1
var _sfx_combat_bus_idx: int = -1
var _bgm_lpf: AudioEffectLowPassFilter = null
var _sfx_crowd_lpf: AudioEffectLowPassFilter = null
var _sfx_combat_bus_name: String = "Master"
var _sfx_hero_bus_name: String = "Master"
var _last_vig_mode: int = -1
var _is_web: bool = false
var _last_reduced_screen_fx: bool = false
var _active_flash_lights: Array[PointLight2D] = []
var _dmg_label_pool: Array[Label] = []
var _cutin_overlay: Control = null
var weapon_mastery_xp: Dictionary = {}
var active_endless_affixes: Array[String] = []
var in_dojo_mode: bool = false
var style_rank: CombatStyleRank = CombatStyleRank.new()
var _dmg_pool_idx: int = 0
var _spark_pool: Array[CPUParticles2D] = []
var _spark_pool_idx: int = 0
var _callout_pool: Array[Label] = []
var _callout_pool_idx: int = 0
var _afterimage_pool: Array[Sprite2D] = []
var _afterimage_pool_idx: int = 0
var _ring_pool: Array[Line2D] = []
var _ring_pool_idx: int = 0
var _ring_unit_pts: PackedVector2Array = PackedVector2Array()

const SFX_PRIORITY := {
	"execute_boom": 3, "debt_clear": 3, "sub_thump": 3, "boss_roar": 3, "aegis_break": 3, "relic_claim": 3, "rank_up": 2,
	"parry_clang": 2, "gift_burst": 2, "blood_pact": 2, "chalice_drink": 2, "crystal_pulse": 2, "void_pull": 2,
	"crit_impact": 1, "hit_impact": 1, "slash_axe_cleave": 1
}
const SFX_COOLDOWN_MS := {
	"debt_clear": 90, "execute_boom": 70, "gift_burst": 90, "boss_roar": 180,
	"land_thud": 70,
	"shield_break": 85,
	"ui_click": 35,
	"pawn_whisper": 160,
	"anvil_clang": 120,
	"bell_toll": 250,
	"chalice_drink": 200,
	"aegis_break": 200,
	"crystal_pulse": 140,
	"relic_claim": 160,
	"void_pull": 180,
	"rank_up": 220,
	"parry_clang": 45, "slash_heavy": 65, "skill_wave": 60,
	"dash": 75, "jump": 75, "bow_shoot": 70, "blood_pact": 160,
	"slash_light": 45, "slash_chain": 45, "slash_gunshot": 55, "slash_pierce": 45, "slash_greatsword_cleave": 55, "slash_scythe_reap": 60, "slash_axe_cleave": 55, "slash_frost_cleave": 55, "slash_reaper_whoosh": 60, "sub_thump": 55, "soul_pickup": 40, "crit_impact": 35, "hit_impact": 35
}
const BGM_TRACK_DB := {
	"bgm_dungeon": -9.5, "bgm_title": -11.0,
	"bgm_blood_castle": -11.5, "bgm_boss": -12.5, "bgm_mirror_boss": -13.0, "bgm_abyss": -13.0, "bgm_sanctuary": -11.5
}

var _bgm_player: AudioStreamPlayer
var _bgm_player_b: AudioStreamPlayer
var _bgm_layer_player: AudioStreamPlayer = null
var _bgm_tracks: Dictionary = {}
var _bgm_layers: Dictionary = {}
var _current_bgm_name: String = ""
var _bgm_crossfade_tween: Tween = null
var bgm_enabled: bool = true
var _is_low_hp: bool = false
var _is_blood_debt: bool = false
var _impact_frame_tween: Tween = null
var _duck_timer: float = 0.0
var _last_real_usec: int = 0
var _fx_tween: Tween = null
var _shock_tween: Tween = null
var _warmed_up: bool = false
var _additive_mat: CanvasItemMaterial = null
var _radial_light_tex: GradientTexture2D = null

# Persistent Soul Altar Meta-Progression (atomic .tmp + .bak save)
var soul_points: int = 0
var altar_hp_lvl: int = 0      # +20 Max HP per level (max 5)
var altar_flame_lvl: int = 0   # +15% starting Soul Flame per level (max 4)
var altar_exec_lvl: int = 0    # +6 execution heal per level (max 4)
const UI_SFX := {"boon_chime": true, "victory_fanfare": true, "ui_click": true, "rank_up": true}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_save()

	_additive_mat = CanvasItemMaterial.new()
	_additive_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var lgrad := Gradient.new()
	lgrad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	lgrad.add_point(0.45, Color(1.0, 1.0, 1.0, 0.45))
	lgrad.set_color(lgrad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	_radial_light_tex = GradientTexture2D.new()
	_radial_light_tex.gradient = lgrad
	_radial_light_tex.fill = GradientTexture2D.FILL_RADIAL
	_radial_light_tex.fill_from = Vector2(0.5, 0.5)
	_radial_light_tex.fill_to = Vector2(0.5, 0.0)
	_radial_light_tex.width = 96
	_radial_light_tex.height = 96

	var names := [
		"slash_light", "slash_heavy", "hit_impact", "crit_impact",
		"dash", "jump", "skill_wave", "soul_pickup",
		"execute_boom", "parry_clang", "bow_shoot", "boon_chime",
		"boss_roar", "victory_fanfare", "blood_pact", "debt_clear",
		"land_thud", "shield_break", "ui_click", "pawn_whisper",
		"anvil_clang", "bell_toll", "chalice_drink", "aegis_break", "crystal_pulse", "relic_claim", "void_pull", "rank_up", "slash_chain", "slash_gunshot", "slash_pierce", "slash_greatsword_cleave", "slash_scythe_reap", "slash_axe_cleave", "slash_frost_cleave", "slash_reaper_whoosh", "sub_thump", "gift_burst"
	]
	for n in names:
		var path: String = "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			_sfx_cache[n] = load(path)

	_sfx_combat_bus_idx = AudioServer.get_bus_index("SFX_Combat")
	var combat_bus := "SFX_Combat" if _sfx_combat_bus_idx >= 0 else "Master"
	_sfx_combat_bus_name = combat_bus
	_sfx_hero_bus_name = "SFX_Hero" if AudioServer.get_bus_index("SFX_Hero") >= 0 else combat_bus
	var ui_bus := "SFX_UI" if AudioServer.get_bus_index("SFX_UI") >= 0 else "Master"
	_is_web = OS.has_feature("web")
	_last_reduced_screen_fx = SettingsManager.reduced_screen_fx
	var sfx_pool_size := 12 if _is_web else 24
	for i in range(sfx_pool_size):
		var p := AudioStreamPlayer.new()
		p.bus = combat_bus
		add_child(p)
		_sfx_players.append(p)
		_sfx_slot_meta.append({"name": "", "prio": 0, "msec": 0})
	for i in range(4):
		var up := AudioStreamPlayer.new()
		up.bus = ui_bus
		add_child(up)
		_sfx_ui_players.append(up)

	_bgm_bus_idx = AudioServer.get_bus_index("BGM")
	if _bgm_bus_idx >= 0 and AudioServer.get_bus_effect_count(_bgm_bus_idx) > 0:
		var bfx := AudioServer.get_bus_effect(_bgm_bus_idx, 0)
		if bfx is AudioEffectLowPassFilter:
			_bgm_lpf = bfx as AudioEffectLowPassFilter
	if _sfx_combat_bus_idx >= 0 and AudioServer.get_bus_effect_count(_sfx_combat_bus_idx) > 1:
		var sfx := AudioServer.get_bus_effect(_sfx_combat_bus_idx, 1)
		if sfx is AudioEffectLowPassFilter:
			_sfx_crowd_lpf = sfx as AudioEffectLowPassFilter
	if _is_web:
		if _sfx_combat_bus_idx >= 0:
			for eidx in range(AudioServer.get_bus_effect_count(_sfx_combat_bus_idx)):
				var e := AudioServer.get_bus_effect(_sfx_combat_bus_idx, eidx)
				if e is AudioEffectReverb:
					AudioServer.set_bus_effect_enabled(_sfx_combat_bus_idx, eidx, false)
		if _bgm_bus_idx >= 0:
			for eidx in range(AudioServer.get_bus_effect_count(_bgm_bus_idx)):
				var e := AudioServer.get_bus_effect(_bgm_bus_idx, eidx)
				if e is AudioEffectCompressor:
					AudioServer.set_bus_effect_enabled(_bgm_bus_idx, eidx, false)
	bgm_enabled = not SettingsManager.bgm_muted
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "BGM" if _bgm_bus_idx >= 0 else "Master"
	_bgm_player.volume_db = -11.0
	for track_name in ["bgm_title", "bgm_dungeon", "bgm_blood_castle", "bgm_abyss", "bgm_boss", "bgm_mirror_boss", "bgm_sanctuary"]:
		var bp: String = "res://assets/sfx/%s.wav" % track_name
		if ResourceLoader.exists(bp):
			var st: Resource = load(bp)
			if st is AudioStreamWAV:
				st.loop_mode = AudioStreamWAV.LOOP_FORWARD
				st.loop_end = int(st.get_length() * st.mix_rate)
			_bgm_tracks[track_name] = st
	if _bgm_tracks.has("bgm_title"):
		_bgm_player.stream = _bgm_tracks["bgm_title"]
		_current_bgm_name = "bgm_title"
	elif _bgm_tracks.has("bgm_dungeon"):
		_bgm_player.stream = _bgm_tracks["bgm_dungeon"]
		_current_bgm_name = "bgm_dungeon"
	add_child(_bgm_player)
	_bgm_player_b = AudioStreamPlayer.new()
	_bgm_player_b.bus = _bgm_player.bus
	_bgm_player_b.volume_db = -40.0
	add_child(_bgm_player_b)
	for layer_name in ["bgm_layer_combat", "bgm_layer_boss"]:
		var lp: String = "res://assets/sfx/%s.wav" % layer_name
		if ResourceLoader.exists(lp):
			var lst: Resource = load(lp)
			if lst is AudioStreamWAV:
				lst.loop_mode = AudioStreamWAV.LOOP_FORWARD
				lst.loop_end = int(lst.get_length() * lst.mix_rate)
			_bgm_layers[layer_name] = lst
	_bgm_layer_player = AudioStreamPlayer.new()
	_bgm_layer_player.bus = _bgm_player.bus
	_bgm_layer_player.volume_db = -42.0
	add_child(_bgm_layer_player)
	var p1 := _bgm_player
	var p2 := _bgm_player_b
	p1.finished.connect(func():
		if bgm_enabled and p1 == _bgm_player and is_instance_valid(p1.stream):
			p1.play()
	)
	p2.finished.connect(func():
		if bgm_enabled and p2 == _bgm_player and is_instance_valid(p2.stream):
			p2.play()
	)

func set_screen_frost(intensity: float, color: Color = Color(0.68, 0.88, 1.0)) -> void:
	if not is_instance_valid(screen_fx_mat):
		return
	var eff := 0.0 if SettingsManager.reduced_screen_fx else clampf(intensity, 0.0, 0.85)
	screen_fx_mat.set_shader_parameter("frost_intensity", eff)
	screen_fx_mat.set_shader_parameter("frost_color", color)

func get_additive_material() -> CanvasItemMaterial:
	return _additive_mat

func is_in_hitstop() -> bool:
	return _in_hitstop

func reset_scene_refs() -> void:
	if is_instance_valid(_impact_frame_tween):
		_impact_frame_tween.kill()
	if is_instance_valid(_fx_tween):
		_fx_tween.kill()
	if is_instance_valid(_shock_tween):
		_shock_tween.kill()
	if is_instance_valid(_bgm_crossfade_tween):
		_bgm_crossfade_tween.kill()
	if is_instance_valid(_bgm_pitch_tween):
		_bgm_pitch_tween.kill()
	if is_instance_valid(_bgm_intensity_tween):
		_bgm_intensity_tween.kill()
	if is_instance_valid(_bgm_player_b) and _bgm_player_b.playing:
		_bgm_player_b.stop()
	var target_p := _get_target_bgm_pitch()
	if is_instance_valid(_bgm_player) and _bgm_player.playing and _current_bgm_name != "":
		_bgm_player.volume_db = _get_target_bgm_db(_current_bgm_name)
		_bgm_player.pitch_scale = target_p
	if is_instance_valid(_bgm_layer_player):
		_bgm_layer_player.pitch_scale = target_p
		_bgm_layer_player.volume_db = -42.0
		if _bgm_layer_player.playing:
			_bgm_layer_player.stop()
	_duck_timer = 0.0
	if is_instance_valid(_bgm_lpf):
		_bgm_lpf.cutoff_hz = 20500.0
	if is_instance_valid(_sfx_crowd_lpf):
		_sfx_crowd_lpf.cutoff_hz = 18000.0
	if _bgm_bus_idx >= 0 and not AudioServer.is_bus_mute(_bgm_bus_idx):
		AudioServer.set_bus_volume_db(_bgm_bus_idx, SettingsManager.get_bgm_base_db())
	screen_fx_mat = null
	camera_shake_node = null
	_last_vig_mode = -1
	_active_flash_lights.clear()
	_dmg_label_pool.clear()
	if is_instance_valid(_cutin_overlay):
		_cutin_overlay.queue_free()
	_cutin_overlay = null
	_dmg_pool_idx = 0
	_spark_pool.clear()
	_spark_pool_idx = 0
	_callout_pool.clear()
	_callout_pool_idx = 0
	_afterimage_pool.clear()
	_afterimage_pool_idx = 0
	_ring_pool.clear()
	_ring_pool_idx = 0

func _get_target_bgm_db(track_name: String) -> float:
	var base_db := float(BGM_TRACK_DB.get(track_name, -11.0))
	return base_db if _bgm_combat_active else (base_db - 4.5)

func _get_target_bgm_pitch() -> float:
	return (1.035 if _boss_phase2_music_active else 1.0) if _bgm_combat_active else 0.94

func _sync_bgm_layer_stream(track_name: String) -> void:
	if not is_instance_valid(_bgm_layer_player):
		return
	var layer_key := ""
	if track_name in ["bgm_boss", "bgm_mirror_boss"]:
		layer_key = "bgm_layer_boss"
	elif track_name in ["bgm_dungeon", "bgm_blood_castle", "bgm_abyss"]:
		layer_key = "bgm_layer_combat"
	if layer_key == "" or not _bgm_layers.has(layer_key) or not bgm_enabled:
		if _bgm_layer_player.playing:
			_bgm_layer_player.stop()
		return
	var sync_pos := 0.0
	if is_instance_valid(_bgm_player) and _bgm_player.playing:
		var layer_len := (_bgm_layers[layer_key] as AudioStream).get_length()
		sync_pos = fposmod(_bgm_player.get_playback_position(), maxf(0.1, layer_len))
	if _bgm_layer_player.playing and _bgm_layer_player.stream == _bgm_layers[layer_key] and absf(_bgm_layer_player.get_playback_position() - sync_pos) < 0.04:
		return
	_bgm_layer_player.stream = _bgm_layers[layer_key]
	_bgm_layer_player.pitch_scale = _get_target_bgm_pitch()
	_bgm_layer_player.volume_db = -42.0
	_bgm_layer_player.play(sync_pos)

func _tween_bgm_pitch(target_pitch: float, dur: float) -> void:
	if not is_instance_valid(_bgm_player):
		return
	if is_instance_valid(_bgm_pitch_tween):
		_bgm_pitch_tween.kill()
	_bgm_pitch_tween = create_tween()
	_bgm_pitch_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if _bgm_pitch_tween.has_method("set_ignore_time_scale"):
		_bgm_pitch_tween.call("set_ignore_time_scale", true)
	_bgm_pitch_tween.set_parallel(true)
	_bgm_pitch_tween.tween_property(_bgm_player, "pitch_scale", target_pitch, dur)
	if is_instance_valid(_bgm_layer_player):
		_bgm_pitch_tween.tween_property(_bgm_layer_player, "pitch_scale", target_pitch, dur)

func start_bgm() -> void:
	bgm_enabled = not SettingsManager.bgm_muted
	if bgm_enabled and is_instance_valid(_bgm_player.stream):
		_bgm_player.volume_db = _get_target_bgm_db(_current_bgm_name)
		_bgm_player.pitch_scale = _get_target_bgm_pitch()
		if not _bgm_player.playing:
			_bgm_player.play()
		_sync_bgm_layer_stream(_current_bgm_name)

func toggle_bgm() -> bool:
	bgm_enabled = not bgm_enabled
	SettingsManager.set_bgm_muted(not bgm_enabled)
	if is_instance_valid(_bgm_crossfade_tween):
		_bgm_crossfade_tween.kill()
	if is_instance_valid(_bgm_pitch_tween):
		_bgm_pitch_tween.kill()
	if is_instance_valid(_bgm_intensity_tween):
		_bgm_intensity_tween.kill()
	if bgm_enabled:
		start_bgm()
	else:
		_bgm_player.stop()
		if is_instance_valid(_bgm_player_b):
			_bgm_player_b.stop()
		if is_instance_valid(_bgm_layer_player):
			_bgm_layer_player.stop()
	return bgm_enabled

func play_bgm_track(track_name: String, fade_sec: float = 0.65) -> void:
	if not _bgm_tracks.has(track_name):
		return
	var target_db := _get_target_bgm_db(track_name)
	if _current_bgm_name == track_name and _bgm_player.playing:
		set_boss_phase2_music(false)
		return
	_current_bgm_name = track_name
	_boss_phase2_music_active = false
	if is_instance_valid(_bgm_pitch_tween):
		_bgm_pitch_tween.kill()
	if is_instance_valid(_bgm_intensity_tween):
		_bgm_intensity_tween.kill()
	bgm_enabled = not SettingsManager.bgm_muted
	if not bgm_enabled:
		if is_instance_valid(_bgm_crossfade_tween):
			_bgm_crossfade_tween.kill()
		if is_instance_valid(_bgm_player) and _bgm_player.playing:
			_bgm_player.stop()
		if is_instance_valid(_bgm_player_b) and _bgm_player_b.playing:
			_bgm_player_b.stop()
		if is_instance_valid(_bgm_layer_player) and _bgm_layer_player.playing:
			_bgm_layer_player.stop()
		_bgm_player.stream = _bgm_tracks[track_name]
		_bgm_player.volume_db = target_db
		_bgm_player.pitch_scale = _get_target_bgm_pitch()
		return
	if is_instance_valid(_bgm_crossfade_tween):
		_bgm_crossfade_tween.kill()
		if is_instance_valid(_bgm_player_b) and _bgm_player_b.playing:
			_bgm_player_b.stop()
	var old_p := _bgm_player
	var new_p := _bgm_player_b
	_bgm_player = new_p
	_bgm_player_b = old_p
	_bgm_player.stream = _bgm_tracks[track_name]
	_bgm_player.pitch_scale = _get_target_bgm_pitch()
	_bgm_player.volume_db = -36.0
	_bgm_player.play()
	_bgm_crossfade_tween = create_tween()
	_bgm_crossfade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if _bgm_crossfade_tween.has_method("set_ignore_time_scale"):
		_bgm_crossfade_tween.call("set_ignore_time_scale", true)
	_bgm_crossfade_tween.set_parallel(true)
	_bgm_crossfade_tween.tween_property(_bgm_player, "volume_db", target_db, fade_sec)
	if old_p.playing:
		_bgm_crossfade_tween.tween_property(old_p, "volume_db", -42.0, fade_sec)
	if is_instance_valid(_bgm_layer_player) and _bgm_layer_player.playing:
		_bgm_crossfade_tween.tween_property(_bgm_layer_player, "volume_db", -42.0, minf(0.30, fade_sec))
	_bgm_crossfade_tween.chain().tween_callback(func():
		if is_instance_valid(old_p) and old_p.playing:
			old_p.stop()
		_sync_bgm_layer_stream(_current_bgm_name)
		if is_instance_valid(_bgm_player):
			var latest_db := _get_target_bgm_db(_current_bgm_name)
			if absf(_bgm_player.volume_db - latest_db) > 0.25:
				if is_instance_valid(_bgm_intensity_tween):
					_bgm_intensity_tween.kill()
				_bgm_intensity_tween = create_tween()
				_bgm_intensity_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				if _bgm_intensity_tween.has_method("set_ignore_time_scale"):
					_bgm_intensity_tween.call("set_ignore_time_scale", true)
				_bgm_intensity_tween.tween_property(_bgm_player, "volume_db", latest_db, 0.25)
	)

var _boss_phase2_music_active: bool = false
var _bgm_combat_active: bool = true
var _bgm_pitch_tween: Tween = null
var _bgm_intensity_tween: Tween = null

func set_boss_phase2_music(active: bool) -> void:
	if not is_instance_valid(_bgm_player):
		return
	if _boss_phase2_music_active == active:
		return
	_boss_phase2_music_active = active
	_tween_bgm_pitch(_get_target_bgm_pitch(), 0.55)

func set_combat_bgm_intensity(in_combat: bool) -> void:
	var changed := (_bgm_combat_active != in_combat)
	_bgm_combat_active = in_combat
	if not is_instance_valid(_bgm_player) or not _bgm_player.playing or not changed:
		return
	_tween_bgm_pitch(_get_target_bgm_pitch(), 0.65)
	if is_instance_valid(_bgm_crossfade_tween) and _bgm_crossfade_tween.is_running():
		return
	if is_instance_valid(_bgm_intensity_tween):
		_bgm_intensity_tween.kill()
	_bgm_intensity_tween = create_tween()
	_bgm_intensity_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if _bgm_intensity_tween.has_method("set_ignore_time_scale"):
		_bgm_intensity_tween.call("set_ignore_time_scale", true)
	_bgm_intensity_tween.tween_property(_bgm_player, "volume_db", _get_target_bgm_db(_current_bgm_name), 0.65)

func spawn_dissolve_corpse(src_sprite: Sprite2D, effects_parent: Node, edge_color: Color = Color(1.0, 0.36, 0.22, 1.0), dur: float = 0.45) -> void:
	if not is_instance_valid(src_sprite) or not is_instance_valid(effects_parent):
		return
	var ghost := Sprite2D.new()
	ghost.texture = src_sprite.texture
	ghost.offset = src_sprite.offset
	ghost.global_position = src_sprite.global_position
	ghost.scale = src_sprite.global_scale
	ghost.flip_h = src_sprite.flip_h
	ghost.z_index = 7
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/hit_flash.gdshader")
	mat.set_shader_parameter("dissolve_amount", 0.0)
	mat.set_shader_parameter("dissolve_edge_color", edge_color)
	ghost.material = mat
	effects_parent.add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_method(func(v: float):
		if is_instance_valid(mat):
			mat.set_shader_parameter("dissolve_amount", v)
	, 0.0, 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(ghost.queue_free)

func set_low_hp_state(is_low: bool) -> void:
	_is_low_hp = is_low

func set_blood_debt_state(active: bool) -> void:
	_is_blood_debt = active

func clear_screen_fx() -> void:
	if is_instance_valid(_impact_frame_tween):
		_impact_frame_tween.kill()
	if is_instance_valid(_fx_tween):
		_fx_tween.kill()
	if is_instance_valid(_shock_tween):
		_shock_tween.kill()
	if is_instance_valid(_cutin_overlay):
		_cutin_overlay.queue_free()
		_cutin_overlay = null
	if is_instance_valid(screen_fx_mat):
		screen_fx_mat.set_shader_parameter("aberration_amount", 0.0)
		screen_fx_mat.set_shader_parameter("desaturate", 0.0)
		screen_fx_mat.set_shader_parameter("impact_frame", 0.0)
		screen_fx_mat.set_shader_parameter("shockwave_strength", 0.0)
		screen_fx_mat.set_shader_parameter("shockwave_radius", 0.0)
		screen_fx_mat.set_shader_parameter("vignette_color", Color(0.04, 0.02, 0.07, 1.0))
		screen_fx_mat.set_shader_parameter("vignette_intensity", 0.18 if SettingsManager.reduced_screen_fx else 0.28)
	_last_vig_mode = -1

func trigger_impact_frame(dur: float = 0.055) -> void:
	if not is_instance_valid(screen_fx_mat) or SettingsManager.reduced_screen_fx:
		return
	if is_instance_valid(_impact_frame_tween):
		_impact_frame_tween.kill()
	screen_fx_mat.set_shader_parameter("impact_frame", 0.92)
	_impact_frame_tween = create_tween()
	_impact_frame_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if _impact_frame_tween.has_method("set_ignore_time_scale"):
		_impact_frame_tween.call("set_ignore_time_scale", true)
	_impact_frame_tween.tween_interval(dur)
	_impact_frame_tween.tween_callback(func():
		if is_instance_valid(screen_fx_mat):
			screen_fx_mat.set_shader_parameter("impact_frame", 0.0)
	)

func duck_bgm(duration: float = 0.36) -> void:
	_duck_timer = maxf(_duck_timer, duration)

func trigger_screen_impact(aberration: float = 0.0085, desat: float = 0.55, dur: float = 0.24) -> void:
	if not is_instance_valid(screen_fx_mat):
		return
	if SettingsManager.reduced_screen_fx:
		aberration *= 0.20
		desat *= 0.35
	if is_instance_valid(_fx_tween):
		_fx_tween.kill()
	screen_fx_mat.set_shader_parameter("aberration_amount", aberration)
	screen_fx_mat.set_shader_parameter("desaturate", desat)
	_fx_tween = create_tween()
	_fx_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if _fx_tween.has_method("set_ignore_time_scale"):
		_fx_tween.call("set_ignore_time_scale", true)
	_fx_tween.set_parallel(true)
	_fx_tween.tween_method(func(v: float):
		if is_instance_valid(screen_fx_mat):
			screen_fx_mat.set_shader_parameter("aberration_amount", v)
	, aberration, 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fx_tween.tween_method(func(v: float):
		if is_instance_valid(screen_fx_mat):
			screen_fx_mat.set_shader_parameter("desaturate", v)
	, desat, 0.0, dur * 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func warmup(effects_parent: Node) -> void:
	if _warmed_up or not is_instance_valid(effects_parent):
		return
	_warmed_up = true
	if is_instance_valid(screen_fx_mat):
		screen_fx_mat.set_shader_parameter("aberration_amount", 0.001)
		screen_fx_mat.set_shader_parameter("shockwave_strength", 0.001)
		screen_fx_mat.set_shader_parameter("shockwave_radius", 0.05)
		screen_fx_mat.set_shader_parameter("desaturate", 0.01)
		screen_fx_mat.set_shader_parameter("impact_frame", 0.02)
		get_tree().create_timer(0.05).timeout.connect(func():
			if is_instance_valid(screen_fx_mat):
				screen_fx_mat.set_shader_parameter("aberration_amount", 0.0)
				screen_fx_mat.set_shader_parameter("shockwave_strength", 0.0)
				screen_fx_mat.set_shader_parameter("shockwave_radius", 0.0)
				screen_fx_mat.set_shader_parameter("desaturate", 0.0)
				screen_fx_mat.set_shader_parameter("impact_frame", 0.0)
		)
	var dummy := Sprite2D.new()
	dummy.texture = _radial_light_tex
	dummy.material = _additive_mat
	dummy.modulate = Color(1, 1, 1, 0.004)
	dummy.position = Vector2(8, 8)
	effects_parent.add_child(dummy)
	var flash_dummy := Sprite2D.new()
	flash_dummy.texture = _radial_light_tex
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/hit_flash.gdshader")
	fm.set_shader_parameter("dissolve_amount", 0.05)
	fm.set_shader_parameter("outline_width", 1.0)
	fm.set_shader_parameter("flash_amount", 0.5)
	fm.set_shader_parameter("telegraph_amount", 0.2)
	fm.set_shader_parameter("skin_enabled", 1.0)
	fm.set_shader_parameter("sheen_strength", 0.35)
	fm.set_shader_parameter("aura_pulse", 0.25)
	flash_dummy.material = fm
	flash_dummy.modulate = Color(1, 1, 1, 0.004)
	flash_dummy.position = Vector2(12, 8)
	effects_parent.add_child(flash_dummy)
	var mirror_dummy := Sprite2D.new()
	mirror_dummy.texture = _radial_light_tex
	var mm := ShaderMaterial.new()
	mm.shader = preload("res://shaders/mirror_water.gdshader")
	mirror_dummy.material = mm
	mirror_dummy.modulate = Color(1, 1, 1, 0.004)
	mirror_dummy.position = Vector2(16, 8)
	effects_parent.add_child(mirror_dummy)
	get_tree().create_timer(0.06).timeout.connect(func():
		if is_instance_valid(dummy):
			dummy.queue_free()
		if is_instance_valid(flash_dummy):
			flash_dummy.queue_free()
		if is_instance_valid(mirror_dummy):
			mirror_dummy.queue_free()
	)

func zoom_punch(amount: float = 0.075) -> void:
	if is_instance_valid(camera_shake_node) and camera_shake_node.has_method("add_zoom_punch"):
		camera_shake_node.add_zoom_punch(amount)

func trigger_shockwave(world_pos: Vector2, strength: float = 0.032, dur: float = 0.32) -> void:
	if not is_instance_valid(screen_fx_mat):
		return
	var fx_scale := 0.28 if SettingsManager.reduced_screen_fx else 1.0
	var adj_str := strength * fx_scale
	if adj_str <= 0.001:
		return
	if is_instance_valid(_shock_tween):
		_shock_tween.kill()
	var vp := get_viewport()
	var vp_size := vp.get_visible_rect().size if vp != null else Vector2(640.0, 360.0)
	var screen_pos := (vp.get_canvas_transform() * world_pos) if vp != null else world_pos
	var uv := Vector2(clampf(screen_pos.x / maxf(1.0, vp_size.x), 0.05, 0.95), clampf(screen_pos.y / maxf(1.0, vp_size.y), 0.05, 0.95))
	screen_fx_mat.set_shader_parameter("shockwave_center", uv)
	screen_fx_mat.set_shader_parameter("shockwave_radius", 0.01)
	screen_fx_mat.set_shader_parameter("shockwave_strength", adj_str)
	_shock_tween = create_tween()
	_shock_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if _shock_tween.has_method("set_ignore_time_scale"):
		_shock_tween.call("set_ignore_time_scale", true)
	_shock_tween.set_parallel(true)
	_shock_tween.tween_method(func(v: float):
		if is_instance_valid(screen_fx_mat):
			screen_fx_mat.set_shader_parameter("shockwave_radius", v)
	, 0.01, 0.72, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_shock_tween.tween_method(func(v: float):
		if is_instance_valid(screen_fx_mat):
			screen_fx_mat.set_shader_parameter("shockwave_strength", v)
	, adj_str, 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func reset_payout_counters() -> void:
	kill_count = 0
	execute_count = 0
	parry_count = 0
	bonus_souls = 0
	combo_count = 0
	max_combo = 0
	_combo_timer = 0.0
	_run_elapsed_sec = 0.0
	run_dual_harmony_count = 0
	run_exec_chain_count = 0
	run_chalice_uses = 0
	blood_moon_frenzy_active = false
	mirror_gambit_active = false
	in_safe_room = false
	_duck_timer = 0.0
	run_newly_unlocked_achs.clear()
	style_rank.reset()
	combo_changed.emit(0)
	kills_changed.emit(0)
	style_rank_changed.emit(0, "", "", Color.WHITE, 0.0, false)

func cancel_hitstop() -> void:
	if _in_hitstop or Engine.time_scale != 1.0:
		Engine.time_scale = 1.0
		_in_hitstop = false
		_hitstop_end_usec = 0

func _process(delta: float) -> void:
	var tree_s := get_tree()
	if tree_s == null:
		return
	if _in_hitstop:
		if tree_s.paused or Time.get_ticks_usec() >= _hitstop_end_usec:
			Engine.time_scale = 1.0
			_in_hitstop = false

	# Compute real unscaled delta so BGM ducking & LPF stay smooth during hitstop
	var now_usec := Time.get_ticks_usec()
	var real_dt := clampf(float(now_usec - _last_real_usec) * 0.000001, 0.001, 0.05) if _last_real_usec > 0 else delta
	_last_real_usec = now_usec

	var is_paused := tree_s.paused and not in_title_screen
	if _duck_timer > 0.0 and not is_paused:
		_duck_timer = maxf(0.0, _duck_timer - real_dt)
	if _bgm_bus_idx >= 0 and not AudioServer.is_bus_mute(_bgm_bus_idx):
		var base_db := SettingsManager.get_bgm_base_db()
		var target_db := (base_db - 4.0) if is_paused else ((base_db - 7.5) if _duck_timer > 0.0 else base_db)
		var cur_db := AudioServer.get_bus_volume_db(_bgm_bus_idx)
		if absf(cur_db - target_db) > 0.05:
			AudioServer.set_bus_volume_db(_bgm_bus_idx, lerpf(cur_db, target_db, minf(1.0, real_dt * (20.0 if _duck_timer > 0.0 else 6.0))))

		if is_instance_valid(_bgm_lpf):
			var target_hz := 2800.0 if is_paused else (850.0 if _duck_timer > 0.0 else (1100.0 if _is_blood_debt else (1450.0 if _is_low_hp else 20500.0)))
			if absf(_bgm_lpf.cutoff_hz - target_hz) > 15.0:
				var rate := 16.0 if _duck_timer > 0.0 else 6.0
				var alpha := 1.0 - exp(-real_dt * rate)
				_bgm_lpf.cutoff_hz = exp(lerpf(log(maxf(80.0, _bgm_lpf.cutoff_hz)), log(target_hz), alpha))
	if is_instance_valid(_bgm_layer_player) and _bgm_layer_player.playing and not (is_instance_valid(_bgm_crossfade_tween) and _bgm_crossfade_tween.is_running()):
		var layer_target_db := -42.0
		if not is_paused and not in_title_screen and not in_safe_room and _bgm_combat_active:
			if style_rank.tier >= 7 or _boss_phase2_music_active:
				layer_target_db = -9.0
			elif style_rank.tier >= 5 or blood_moon_frenzy_active:
				layer_target_db = -13.5
			elif style_rank.tier >= 3:
				layer_target_db = -19.5
		if absf(_bgm_layer_player.volume_db - layer_target_db) > 0.05:
			_bgm_layer_player.volume_db = lerpf(_bgm_layer_player.volume_db, layer_target_db, minf(1.0, real_dt * 4.5))
	if is_instance_valid(_sfx_crowd_lpf):
		var active_combat_sfx := 0
		for sp in _sfx_players:
			if sp.playing and sp.bus == _sfx_combat_bus_name:
				active_combat_sfx += 1
		var sfx_target_hz := 9200.0 if active_combat_sfx >= 8 else (13500.0 if active_combat_sfx >= 5 else 18000.0)
		if absf(_sfx_crowd_lpf.cutoff_hz - sfx_target_hz) > 15.0:
			var sfx_alpha := 1.0 - exp(-real_dt * 12.0)
			_sfx_crowd_lpf.cutoff_hz = exp(lerpf(log(maxf(200.0, _sfx_crowd_lpf.cutoff_hz)), log(sfx_target_hz), sfx_alpha))

	var cur_reduced_fx := SettingsManager.reduced_screen_fx
	if cur_reduced_fx != _last_reduced_screen_fx:
		_last_reduced_screen_fx = cur_reduced_fx
		if cur_reduced_fx:
			clear_screen_fx()
		else:
			_last_vig_mode = -1

	if is_instance_valid(screen_fx_mat):
		var vig_scale := 0.65 if cur_reduced_fx else 1.0
		var vis_bonus := (0.14 if cur_reduced_fx else 0.24) if pawn_vision_active else 0.0
		var vis_mode_off := (10 if pawn_vision_active else 0) + (20 if cur_reduced_fx else 0)
		if _is_blood_debt:
			_last_vig_mode = 2 + vis_mode_off
			var freq := 0.00314 if cur_reduced_fx else 0.010
			var amp := 0.04 if cur_reduced_fx else 0.12
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * freq)
			screen_fx_mat.set_shader_parameter("vignette_color", Color(0.28, 0.02, 0.06, 1.0))
			screen_fx_mat.set_shader_parameter("vignette_intensity", minf(0.66, (0.40 * vig_scale) + vis_bonus + amp * pulse))
		elif _is_low_hp:
			if _last_vig_mode != (1 + vis_mode_off):
				_last_vig_mode = 1 + vis_mode_off
				screen_fx_mat.set_shader_parameter("vignette_color", Color(0.20, 0.02, 0.05, 1.0))
				screen_fx_mat.set_shader_parameter("vignette_intensity", 0.36 * vig_scale + vis_bonus)
		else:
			if _last_vig_mode != (0 + vis_mode_off):
				_last_vig_mode = 0 + vis_mode_off
				screen_fx_mat.set_shader_parameter("vignette_color", Color(0.05, 0.01, 0.10, 1.0) if pawn_vision_active else Color(0.04, 0.02, 0.07, 1.0))
				screen_fx_mat.set_shader_parameter("vignette_intensity", 0.28 * vig_scale + vis_bonus)

	# Freeze run timer and combo decay while paused
	if not tree_s.paused:
		_run_elapsed_sec += delta
		if combo_count > 0:
			_combo_timer -= delta
			if _combo_timer <= 0.0:
				combo_count = 0
				combo_changed.emit(0)
	if style_rank.score > 0.0 and not mirror_gambit_active and tree_s != null and not tree_s.paused:
		var prev_s := style_rank.score
		style_rank.tick(delta)
		if not is_equal_approx(prev_s, style_rank.score):
			style_rank_changed.emit(style_rank.tier, style_rank.get_letter(), style_rank.get_title(), style_rank.get_color(), style_rank.get_tier_progress(), false)

func trigger_finisher_cutin(hud_node: Node, accent: Color = Color(1.0, 0.24, 0.36)) -> void:
	if SettingsManager.reduced_screen_fx or not is_instance_valid(hud_node):
		return
	zoom_punch(0.16)
	if is_instance_valid(_cutin_overlay):
		_cutin_overlay.queue_free()
	var overlay := Control.new()
	overlay.size = Vector2(640, 360)
	overlay.z_index = 88
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_node.add_child(overlay)
	_cutin_overlay = overlay
	var top_bar := ColorRect.new()
	top_bar.size = Vector2(640, 34)
	top_bar.color = Color(0.03, 0.01, 0.05, 0.92)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(top_bar)
	var bot_bar := ColorRect.new()
	bot_bar.position = Vector2(0, 326)
	bot_bar.size = Vector2(640, 34)
	bot_bar.color = Color(0.03, 0.01, 0.05, 0.92)
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(bot_bar)
	var flash := ColorRect.new()
	flash.size = Vector2(640, 360)
	flash.color = Color(accent.r, accent.g, accent.b, 0.28)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(flash)
	var tw := overlay.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if tw.has_method("set_ignore_time_scale"):
		tw.call("set_ignore_time_scale", true)
	tw.set_parallel(true)
	tw.tween_property(flash, "color:a", 0.0, 0.26)
	tw.tween_property(top_bar, "position:y", -36.0, 0.28).set_delay(0.10)
	tw.tween_property(bot_bar, "position:y", 362.0, 0.28).set_delay(0.10)
	tw.chain().tween_callback(func():
		if _cutin_overlay == overlay:
			_cutin_overlay = null
		if is_instance_valid(overlay):
			overlay.queue_free()
	)

func reset_run_counters() -> void:
	blood_moon_frenzy_active = false
	mirror_gambit_active = false
	pawn_vision_active = false
	pawn_time_active = false
	run_pawn_contracts.clear()
	_last_vig_mode = -1
	in_safe_room = false
	in_dojo_mode = false
	arena_right_x = 640.0
	set_combat_bgm_intensity(true)
	run_dual_harmony_count = 0
	run_exec_chain_count = 0
	run_chalice_uses = 0
	run_ghost_has_best = false
	active_endless_affixes.clear()
	style_rank.reset()
	style_rank_changed.emit(0, "", "", Color.WHITE, 0.0, false)
	run_ghost_is_pb = false
	run_ghost_delta = 0.0
	run_newly_unlocked_achs.clear()
	cancel_hitstop()
	set_boss_phase2_music(false)
	_is_low_hp = false
	_is_blood_debt = false
	_duck_timer = 0.0
	combo_count = 0
	max_combo = 0
	kill_count = 0
	execute_count = 0
	parry_count = 0
	bonus_souls = 0
	mirror_walls_active = false
	_run_elapsed_sec = 0.0
	_combo_timer = 0.0
	combo_changed.emit(0)
	kills_changed.emit(0)

func register_hit() -> void:
	combo_count += 1
	if combo_count > max_combo:
		max_combo = combo_count
	_combo_timer = 3.2
	combo_changed.emit(combo_count)

func get_weapon_mastery_xp(weapon_id: String) -> int:
	return int(weapon_mastery_xp.get(weapon_id, 0))

func get_weapon_mastery_level(weapon_id: String) -> int:
	return WeaponMasteryData.get_level(get_weapon_mastery_xp(weapon_id))

func add_weapon_mastery_xp(weapon_id: String, amount: int, callout_pos: Vector2 = Vector2.ZERO, effects_node: Node = null) -> void:
	if weapon_id.is_empty() or amount <= 0:
		return
	var cur_xp := get_weapon_mastery_xp(weapon_id)
	var old_lvl := WeaponMasteryData.get_level(cur_xp)
	var new_xp := mini(WeaponMasteryData.XP_LV4, cur_xp + amount)
	weapon_mastery_xp[weapon_id] = new_xp
	var new_lvl := WeaponMasteryData.get_level(new_xp)
	if new_lvl > old_lvl:
		if new_lvl >= 3 and weapon_id == "abyssal_axe":
			unlock_achievement("seven_blades")
		if new_lvl >= 4:
			unlock_achievement("grand_armory")
		_save_data()
		play_sfx("relic_claim", 0.04, -1.5, false)
		if is_instance_valid(effects_node):
			var w_dict := WeaponData.get_weapon(weapon_id)
			var w_name := String(w_dict.get("name", weapon_id))
			var lv_msg: String = "✦ 神兵精通升级！%s Lv.%d" % [w_name, new_lvl]
			if new_lvl >= 4:
				var p4_title := String(WeaponMasteryData.get_lv4_info(weapon_id).get("title", ""))
				lv_msg = "★ 终极觉醒 Lv.4！%s · 【%s】" % [w_name, p4_title]
			elif new_lvl >= 3:
				var p_title := String(WeaponMasteryData.get_passive_info(weapon_id).get("title", ""))
				lv_msg = "✦ 神兵觉醒 Lv.3！%s · 【%s】" % [w_name, p_title]
			spawn_callout(callout_pos + Vector2(-52.0, -40.0), lv_msg, Color(1.0, 0.88, 0.34), effects_node)

func get_temper_needed_xp(weapon_id: String) -> int:
	return mini(WeaponMasteryData.TEMPER_XP, maxi(0, WeaponMasteryData.XP_LV4 - get_weapon_mastery_xp(weapon_id)))

func get_temper_cost(weapon_id: String) -> int:
	var needed := get_temper_needed_xp(weapon_id)
	if needed <= 0:
		return 0
	return maxi(10, int(ceil(float(WeaponMasteryData.TEMPER_COST) * float(needed) / float(WeaponMasteryData.TEMPER_XP))))

func temper_weapon_mastery(weapon_id: String) -> bool:
	var cur_xp := get_weapon_mastery_xp(weapon_id)
	var actual_cost := get_temper_cost(weapon_id)
	if cur_xp >= WeaponMasteryData.XP_LV4 or actual_cost <= 0 or soul_points < actual_cost:
		return false
	soul_points -= actual_cost
	var next_xp := mini(WeaponMasteryData.XP_LV4, cur_xp + WeaponMasteryData.TEMPER_XP)
	weapon_mastery_xp[weapon_id] = next_xp
	var next_lvl := WeaponMasteryData.get_level(next_xp)
	if next_lvl >= 3 and weapon_id == "abyssal_axe":
		unlock_achievement("seven_blades")
	if next_lvl >= 4:
		unlock_achievement("grand_armory")
	_save_data()
	play_sfx("relic_claim", 0.05, -2.0, false)
	return true

func add_style_points(tag: String, pts: float) -> void:
	var ranked_up := style_rank.add_action(tag, pts)
	if style_rank.tier >= 7 and not in_dojo_mode:
		unlock_achievement("style_sss")
	if ranked_up and style_rank.tier >= 3:
		play_sfx("rank_up", 0.03, -2.5, false, 0.92 + float(style_rank.tier) * 0.04)
	style_rank_changed.emit(style_rank.tier, style_rank.get_letter(), style_rank.get_title(), style_rank.get_color(), style_rank.get_tier_progress(), ranked_up)

func on_style_hurt() -> void:
	if mirror_gambit_active:
		return
	if style_rank.on_hurt():
		style_rank_changed.emit(style_rank.tier, style_rank.get_letter(), style_rank.get_title(), style_rank.get_color(), style_rank.get_tier_progress(), false)

func get_style_speed_mult() -> float:
	return style_rank.get_speed_mult()

func has_endless_affix(affix_id: String) -> bool:
	return active_endless_affixes.has(affix_id)

func roll_endless_affixes(loop_num: int) -> void:
	active_endless_affixes.clear()
	if loop_num >= 2:
		active_endless_affixes = AffixData.roll_affixes(2 if loop_num >= 3 else 1, SettingsManager.challenge_trial)

func register_kill() -> void:
	if in_dojo_mode:
		return
	kill_count += 1
	lifetime_kills += 1
	if lifetime_kills >= 100:
		unlock_achievement("slayer_100")
	var tree := get_tree()
	if tree != null:
		var pl := tree.get_first_node_in_group("player")
		if is_instance_valid(pl) and ("weapon_id" in pl):
			var wid := String(pl.get("weapon_id"))
			var ef := tree.get_first_node_in_group("effects_layer")
			var pos := (pl as Node2D).global_position if pl is Node2D else Vector2.ZERO
			add_weapon_mastery_xp(wid, 3, pos, ef)
			if has_endless_affix("affix_blood_frenzy") and pl.has_method("_gain_soul_flame"):
				pl.call("_gain_soul_flame", 8.0)
	kills_changed.emit(kill_count)

func register_execute() -> void:
	if in_dojo_mode:
		return
	execute_count += 1
	unlock_achievement("first_exec")

func register_parry() -> void:
	if in_dojo_mode:
		return
	parry_count += 1
	lifetime_parries += 1
	if lifetime_parries >= 15:
		unlock_achievement("parry_master")

func get_run_seconds() -> float:
	return maxf(1.0, _run_elapsed_sec)

func award_run_souls(victory: bool) -> int:
	if in_dojo_mode:
		return 0
	var raw_gain := kill_count * 2 + execute_count * 4 + parry_count * 3 + bonus_souls + (40 if victory else 10)
	var affix_soul_mult := 1.25 if has_endless_affix("volatile_souls") else 1.0
	var endless_law_mult := 1.0
	if endless_loop >= 2:
		var law_key := mini(endless_loop, 5)
		if ChapterData.ENDLESS_LAWS.has(law_key):
			endless_law_mult = float(ChapterData.ENDLESS_LAWS[law_key]["soul_mult"])
	var vision_soul_mult := 1.25 if pawn_vision_active else 1.0
	var time_soul_mult := 1.20 if pawn_time_active else 1.0
	var total_soul_mult := minf(5.0, (SettingsManager.get_heat_soul_mult() * SettingsManager.get_trial_soul_mult()) * endless_law_mult * affix_soul_mult * vision_soul_mult * time_soul_mult * style_rank.get_soul_mult())
	var earned := int(round(float(raw_gain) * total_soul_mult))
	soul_points += earned
	_save_data()
	return earned

func upgrade_altar(kind: String) -> bool:
	var cost := get_altar_cost(kind)
	if soul_points < cost:
		return false
	match kind:
		"hp":
			if altar_hp_lvl >= 5: return false
			soul_points -= cost
			altar_hp_lvl += 1
		"flame":
			if altar_flame_lvl >= 4: return false
			soul_points -= cost
			altar_flame_lvl += 1
		"exec":
			if altar_exec_lvl >= 4: return false
			soul_points -= cost
			altar_exec_lvl += 1
		_:
			return false
	_save_data()
	play_sfx("boon_chime", 0.04, -3.0)
	return true

func get_altar_cost(kind: String) -> int:
	match kind:
		"hp":
			var costs := [25, 70, 130, 210, 310]
			return costs[clampi(altar_hp_lvl, 0, costs.size() - 1)]
		"flame":
			var costs := [35, 90, 170, 280]
			return costs[clampi(altar_flame_lvl, 0, costs.size() - 1)]
		"exec":
			var costs := [45, 110, 190, 310]
			return costs[clampi(altar_exec_lvl, 0, costs.size() - 1)]
	return 999

func _save_data() -> void:
	SaveManager.save_profile(self)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Engine.time_scale = 1.0
		_save_data()
		SettingsManager.save_settings()

func _load_save() -> void:
	SaveManager.load_profile(self)

func hitstop(duration_sec: float, time_scale: float = 0.04) -> void:
	if get_tree().paused:
		return
	var target_end := Time.get_ticks_usec() + int(duration_sec * 1_000_000.0)
	if target_end > _hitstop_end_usec:
		_hitstop_end_usec = target_end
	Engine.time_scale = min(Engine.time_scale, time_scale) if _in_hitstop else time_scale
	_in_hitstop = true

func shake(strength: float, direction: Vector2 = Vector2.ZERO) -> void:
	if is_instance_valid(camera_shake_node) and camera_shake_node.has_method("add_shake"):
		camera_shake_node.add_shake(strength, direction)
	if strength >= 4.0:
		var intensity := clampf(strength / 9.5, 0.2, 0.95)
		SettingsManager.vibrate_gamepad(intensity * 0.65, intensity, 0.14 if strength < 7.0 else 0.24)

func play_sfx(sfx_name: String, pitch_variance: float = 0.12, volume_db: float = -4.0, use_combo_pitch: bool = true, pitch_override: float = -1.0, bypass_cooldown: bool = false) -> void:
	if not _sfx_cache.has(sfx_name):
		return
	var now_ms := Time.get_ticks_msec()
	if UI_SFX.has(sfx_name):
		var ui_cd := int(SFX_COOLDOWN_MS.get(sfx_name, 0))
		if not bypass_cooldown and ui_cd > 0 and now_ms - int(_sfx_last_msec.get(sfx_name, -9999)) < ui_cd:
			return
		_sfx_last_msec[sfx_name] = now_ms
		var up := _sfx_ui_players[_sfx_ui_idx]
		_sfx_ui_idx = (_sfx_ui_idx + 1) % _sfx_ui_players.size()
		up.stream = _sfx_cache[sfx_name]
		up.volume_db = volume_db
		var raw_p := pitch_override if pitch_override > 0.0 else RunRng.fx().randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
		up.pitch_scale = clampf(raw_p, 0.74, 1.26)
		up.play()
		return

	var min_cd := int(SFX_COOLDOWN_MS.get(sfx_name, 0))
	if not bypass_cooldown and min_cd > 0 and now_ms - int(_sfx_last_msec.get(sfx_name, -9999)) < min_cd:
		return
	_sfx_last_msec[sfx_name] = now_ms

	var prio := int(SFX_PRIORITY.get(sfx_name, 0))
	if sfx_name == "parry_clang" and bypass_cooldown:
		prio = maxi(prio, 3)
	var same_active := 0
	var chosen := -1
	var oldest_lower := -1
	var oldest_lower_ms := 9223372036854775807
	var oldest_equal := -1
	var oldest_equal_ms := 9223372036854775807
	for i in range(_sfx_players.size()):
		var sp := _sfx_players[i]
		var meta := _sfx_slot_meta[i]
		if not sp.playing:
			if chosen < 0:
				chosen = i
		else:
			if String(meta["name"]) == sfx_name:
				same_active += 1
			var m_prio := int(meta["prio"])
			var m_ms := int(meta["msec"])
			if m_prio < prio and m_ms < oldest_lower_ms:
				oldest_lower_ms = m_ms
				oldest_lower = i
			elif m_prio == prio and m_ms < oldest_equal_ms:
				oldest_equal_ms = m_ms
				oldest_equal = i
	if chosen < 0:
		if oldest_lower >= 0:
			chosen = oldest_lower
		elif oldest_equal >= 0:
			chosen = oldest_equal
		else:
			return
	var p := _sfx_players[chosen]
	var slot: Dictionary = _sfx_slot_meta[chosen]
	slot["name"] = sfx_name
	slot["prio"] = prio
	slot["msec"] = now_ms
	var is_hero_cue := prio >= 3 or sfx_name == "sub_thump" or (sfx_name == "parry_clang" and bypass_cooldown)
	p.bus = _sfx_hero_bus_name if is_hero_cue else _sfx_combat_bus_name
	p.stream = _sfx_cache[sfx_name]
	var total_active := 0
	for sp in _sfx_players:
		if sp.playing:
			total_active += 1
	var crowd_duck := 0.0 if prio >= 3 else (-2.0 if total_active >= 8 else (-1.0 if total_active >= 5 else 0.0))
	p.volume_db = volume_db - 3.0 * (log(float(same_active + 1)) / log(2.0)) + crowd_duck
	var final_pitch := 1.0
	if pitch_override > 0.0:
		var ov_var := minf(pitch_variance, 0.08)
		final_pitch = clampf(pitch_override * (RunRng.fx().randf_range(1.0 - ov_var, 1.0 + ov_var) if ov_var > 0.005 else 1.0), 0.74, 1.26)
		if ov_var > 0.005 and _sfx_last_pitch.has(sfx_name):
			var prev_ov := float(_sfx_last_pitch[sfx_name])
			if absf(final_pitch - prev_ov) < 0.03:
				final_pitch = clampf(final_pitch + (0.04 if final_pitch <= prev_ov else -0.04), 0.74, 1.26)
	else:
		var base_pitch := 1.0
		var adj_var := pitch_variance
		if use_combo_pitch and (sfx_name == "hit_impact" or sfx_name == "crit_impact"):
			base_pitch = clampf(0.96 + float(combo_count) * 0.012, 0.96, 1.20)
			adj_var = minf(pitch_variance, 0.07)
		else:
			adj_var = minf(pitch_variance, 0.14)
		final_pitch = clampf(base_pitch * RunRng.fx().randf_range(1.0 - adj_var, 1.0 + adj_var), 0.72, 1.28)
		if adj_var > 0.01 and _sfx_last_pitch.has(sfx_name):
			var prev_p := float(_sfx_last_pitch[sfx_name])
			if absf(final_pitch - prev_p) < 0.035:
				final_pitch = clampf(final_pitch + (0.045 if final_pitch <= prev_p else -0.045), 0.72, 1.28)
	_sfx_last_pitch[sfx_name] = final_pitch
	p.pitch_scale = final_pitch
	p.play()
	if sfx_name != "sub_thump" and (sfx_name == "execute_boom" or sfx_name == "aegis_break" or (sfx_name == "parry_clang" and bypass_cooldown)):
		play_sfx("sub_thump", 0.04, -5.0, false, 1.0, false)

func spawn_additive_glow(pos: Vector2, color: Color, scale_val: float, parent: Node, z_ord: int = 8) -> Sprite2D:
	if not is_instance_valid(parent):
		return null
	var spr := Sprite2D.new()
	spr.texture = _radial_light_tex
	spr.material = _additive_mat
	spr.position = pos
	spr.scale = Vector2(scale_val, scale_val)
	spr.modulate = color
	spr.z_index = z_ord
	parent.add_child(spr)
	return spr

func clear_active_vfx() -> void:
	for arr in [_dmg_label_pool, _callout_pool, _afterimage_pool, _ring_pool]:
		for n in arr:
			if is_instance_valid(n) and not n.is_queued_for_deletion():
				if n.has_meta("_tw") and is_instance_valid(n.get_meta("_tw")):
					(n.get_meta("_tw") as Tween).kill()
				n.visible = false
	for p in _spark_pool:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			p.emitting = false
	for fl in _active_flash_lights:
		if is_instance_valid(fl) and not fl.is_queued_for_deletion():
			if fl.has_meta("_tw") and is_instance_valid(fl.get_meta("_tw")):
				(fl.get_meta("_tw") as Tween).kill()
			fl.energy = 0.0
			fl.visible = false
			fl.queue_free()
	_active_flash_lights.clear()

func _make_spark_node(parent: Node) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.lifetime = 0.26
	particles.spread = 54.0
	particles.initial_velocity_min = 85.0
	particles.initial_velocity_max = 205.0
	particles.gravity = Vector2(0, 320)
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 4.0
	particles.material = _additive_mat
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.98, 0.92, 1.0))
	grad.add_point(0.35, Color.WHITE)
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	particles.color_ramp = grad
	particles.set_meta("_vfx_pooled", true)
	parent.add_child(particles)
	return particles

func spawn_hit_sparks(pos: Vector2, direction: Vector2, color: Color, amount: int, parent: Node) -> void:
	if not is_instance_valid(parent):
		return
	var particles: CPUParticles2D = null
	var max_spark_pool := 8 if _is_web else 16
	if _spark_pool.size() < max_spark_pool:
		particles = _make_spark_node(parent)
		_spark_pool.append(particles)
	else:
		_spark_pool_idx = (_spark_pool_idx + 1) % max_spark_pool
		var raw_sp: Variant = _spark_pool[_spark_pool_idx]
		particles = (raw_sp as CPUParticles2D) if (is_instance_valid(raw_sp) and not (raw_sp as Node).is_queued_for_deletion()) else null
		if particles == null:
			particles = _make_spark_node(parent)
			_spark_pool[_spark_pool_idx] = particles
		elif particles.get_parent() != parent:
			particles.reparent(parent)
	particles.position = pos
	var adj_amt := maxi(2, int(round(float(amount) * 0.45))) if SettingsManager.reduced_screen_fx else amount
	if _is_web:
		adj_amt = maxi(2, int(round(float(adj_amt) * 0.65)))
	particles.amount = clampi(adj_amt, 2, 12 if _is_web else 24)
	particles.direction = direction.normalized() if direction.length() > 0.01 else Vector2.UP
	var grad: Gradient = particles.color_ramp
	if grad != null and grad.get_point_count() >= 3:
		grad.set_color(1, color)
		grad.set_color(2, Color(color.r, color.g, color.b, 0.0))
	particles.restart()
	particles.emitting = true

func spawn_damage_number(pos: Vector2, amount: int, is_crit: bool, parent: Node) -> void:
	if not is_instance_valid(parent):
		return
	var lbl: Label = null
	const MAX_DMG_POOL := 24
	if _dmg_label_pool.size() < MAX_DMG_POOL:
		lbl = Label.new()
		lbl.z_index = 50
		lbl.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.08))
		lbl.add_theme_constant_override("outline_size", 3)
		lbl.set_meta("_vfx_pooled", true)
		parent.add_child(lbl)
		_dmg_label_pool.append(lbl)
	else:
		_dmg_pool_idx = (_dmg_pool_idx + 1) % MAX_DMG_POOL
		var raw_dl: Variant = _dmg_label_pool[_dmg_pool_idx]
		lbl = (raw_dl as Label) if (is_instance_valid(raw_dl) and not (raw_dl as Node).is_queued_for_deletion()) else null
		if lbl == null:
			lbl = Label.new()
			lbl.z_index = 50
			lbl.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.08))
			lbl.add_theme_constant_override("outline_size", 3)
			lbl.set_meta("_vfx_pooled", true)
			parent.add_child(lbl)
			_dmg_label_pool[_dmg_pool_idx] = lbl
		elif lbl.get_parent() != parent:
			lbl.reparent(parent)
	if lbl.has_meta("_tw") and is_instance_valid(lbl.get_meta("_tw")):
		(lbl.get_meta("_tw") as Tween).kill()
	lbl.visible = true
	lbl.modulate.a = 1.0
	lbl.text = ("%d!" % amount) if is_crit else str(amount)
	lbl.position = pos + Vector2(RunRng.fx().randf_range(-8, 8), -18)
	if not lbl.has_meta("_last_crit") or bool(lbl.get_meta("_last_crit")) != is_crit:
		lbl.set_meta("_last_crit", is_crit)
		lbl.add_theme_font_size_override("font_size", 16 if is_crit else 12)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25) if is_crit else Color(0.95, 0.96, 1.0))

	var tw := lbl.create_tween()
	lbl.set_meta("_tw", tw)
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - (28.0 if is_crit else 18.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.25).set_delay(0.18)
	tw.chain().tween_callback(func():
		if is_instance_valid(lbl):
			lbl.visible = false
	)

func spawn_callout(pos: Vector2, text_str: String, color: Color, parent: Node) -> void:
	if not is_instance_valid(parent):
		return
	var lbl: Label = null
	const MAX_CALLOUT_POOL := 16
	if _callout_pool.size() < MAX_CALLOUT_POOL:
		lbl = Label.new()
		lbl.z_index = 55
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.06))
		lbl.add_theme_constant_override("outline_size", 3)
		lbl.set_meta("_vfx_pooled", true)
		parent.add_child(lbl)
		_callout_pool.append(lbl)
	else:
		_callout_pool_idx = (_callout_pool_idx + 1) % MAX_CALLOUT_POOL
		var raw_cl: Variant = _callout_pool[_callout_pool_idx]
		lbl = (raw_cl as Label) if (is_instance_valid(raw_cl) and not (raw_cl as Node).is_queued_for_deletion()) else null
		if lbl == null:
			lbl = Label.new()
			lbl.z_index = 55
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.06))
			lbl.add_theme_constant_override("outline_size", 3)
			lbl.set_meta("_vfx_pooled", true)
			parent.add_child(lbl)
			_callout_pool[_callout_pool_idx] = lbl
		elif lbl.get_parent() != parent:
			lbl.reparent(parent)
	if lbl.has_meta("_tw") and is_instance_valid(lbl.get_meta("_tw")):
		(lbl.get_meta("_tw") as Tween).kill()
	lbl.visible = true
	lbl.modulate.a = 1.0
	lbl.text = text_str
	lbl.position = pos + Vector2(-28, -30)
	if not lbl.has_meta("_last_col") or not (lbl.get_meta("_last_col") as Color).is_equal_approx(color):
		lbl.set_meta("_last_col", color)
		lbl.add_theme_color_override("font_color", color)

	var tw := lbl.create_tween()
	lbl.set_meta("_tw", tw)
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 26.0, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.30).set_delay(0.24)
	tw.chain().tween_callback(func():
		if is_instance_valid(lbl):
			lbl.visible = false
	)

func spawn_afterimage(source_sprite: Sprite2D, parent: Node, tint: Color = Color(0.45, 0.78, 1.0, 0.65)) -> void:
	if not is_instance_valid(source_sprite) or not is_instance_valid(parent):
		return
	var ghost: Sprite2D = null
	const MAX_AFTER_POOL := 16
	if _afterimage_pool.size() < MAX_AFTER_POOL:
		ghost = Sprite2D.new()
		ghost.set_meta("_vfx_pooled", true)
		parent.add_child(ghost)
		_afterimage_pool.append(ghost)
	else:
		_afterimage_pool_idx = (_afterimage_pool_idx + 1) % MAX_AFTER_POOL
		var raw_gh: Variant = _afterimage_pool[_afterimage_pool_idx]
		ghost = (raw_gh as Sprite2D) if (is_instance_valid(raw_gh) and not (raw_gh as Node).is_queued_for_deletion()) else null
		if ghost == null:
			ghost = Sprite2D.new()
			ghost.set_meta("_vfx_pooled", true)
			parent.add_child(ghost)
			_afterimage_pool[_afterimage_pool_idx] = ghost
		elif ghost.get_parent() != parent:
			ghost.reparent(parent)
	if ghost.has_meta("_tw") and is_instance_valid(ghost.get_meta("_tw")):
		(ghost.get_meta("_tw") as Tween).kill()
	ghost.visible = true
	ghost.texture = source_sprite.texture
	ghost.global_position = source_sprite.global_position
	ghost.offset = source_sprite.offset
	ghost.flip_h = source_sprite.flip_h
	ghost.scale = source_sprite.scale
	ghost.modulate = Color(tint.r, tint.g, tint.b, tint.a * (0.55 if SettingsManager.reduced_screen_fx else 1.0))
	ghost.z_index = source_sprite.z_index - 1
	var tw := ghost.create_tween()
	ghost.set_meta("_tw", tw)
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func():
		if is_instance_valid(ghost):
			ghost.visible = false
	)

func flash_screen_vignette(parent_hud: Node, color: Color = Color(0.04, 0.01, 0.06, 0.62), duration: float = 0.28) -> void:
	if not is_instance_valid(parent_hud):
		return
	var overlay := ColorRect.new()
	overlay.size = Vector2(640, 360)
	overlay.color = Color(color.r, color.g, color.b, color.a * (0.30 if SettingsManager.reduced_screen_fx else 1.0))
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_hud.add_child(overlay)
	parent_hud.move_child(overlay, 0)
	var tw := overlay.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if tw.has_method("set_ignore_time_scale"):
		tw.call("set_ignore_time_scale", true)
	tw.tween_property(overlay, "modulate:a", 0.0, duration)
	tw.tween_callback(overlay.queue_free)

func get_radial_light_texture() -> GradientTexture2D:
	return _radial_light_tex

func spawn_ring_wave(pos: Vector2, start_r: float, end_r: float, color: Color, duration: float, parent: Node, thickness: float = 3.0, y_squash: float = 1.0) -> void:
	if not is_instance_valid(parent):
		return
	if _ring_unit_pts.is_empty():
		const SEGS := 24
		for i in range(SEGS):
			var a := float(i) / float(SEGS) * TAU
			_ring_unit_pts.append(Vector2(cos(a), sin(a)))
	var ring: Line2D = null
	const MAX_RING_POOL := 12
	if _ring_pool.size() < MAX_RING_POOL:
		ring = Line2D.new()
		ring.closed = true
		ring.material = _additive_mat
		ring.z_index = 8
		ring.points = _ring_unit_pts
		ring.set_meta("_vfx_pooled", true)
		parent.add_child(ring)
		_ring_pool.append(ring)
	else:
		_ring_pool_idx = (_ring_pool_idx + 1) % MAX_RING_POOL
		var raw_rg: Variant = _ring_pool[_ring_pool_idx]
		ring = (raw_rg as Line2D) if (is_instance_valid(raw_rg) and not (raw_rg as Node).is_queued_for_deletion()) else null
		if ring == null:
			ring = Line2D.new()
			ring.closed = true
			ring.material = _additive_mat
			ring.z_index = 8
			ring.points = _ring_unit_pts
			ring.set_meta("_vfx_pooled", true)
			parent.add_child(ring)
			_ring_pool[_ring_pool_idx] = ring
		elif ring.get_parent() != parent:
			ring.reparent(parent)
	if ring.has_meta("_tw") and is_instance_valid(ring.get_meta("_tw")):
		(ring.get_meta("_tw") as Tween).kill()
	ring.visible = true
	ring.position = pos
	var fx_a := 0.62 if SettingsManager.reduced_screen_fx else 1.0
	ring.default_color = Color(color.r, color.g, color.b, color.a * fx_a)
	ring.modulate.a = 1.0
	var s0 := maxf(1.0, start_r)
	var s1 := maxf(1.0, end_r)
	ring.scale = Vector2(s0, s0 * y_squash)
	ring.width = thickness / s0
	var tw := ring.create_tween()
	ring.set_meta("_tw", tw)
	tw.tween_method(func(t: float):
		if not is_instance_valid(ring):
			return
		var ease_out := 1.0 - (1.0 - t) * (1.0 - t)
		var cur_s := lerpf(s0, s1, ease_out)
		ring.scale = Vector2(cur_s, cur_s * y_squash)
		ring.width = lerpf(thickness, 0.4, ease_out) / maxf(1.0, cur_s)
		ring.modulate.a = 1.0 - t * t
	, 0.0, 1.0, duration)
	tw.tween_callback(func():
		if is_instance_valid(ring):
			ring.visible = false
	)

func spawn_slash_beam(pos: Vector2, angle_rad: float, length: float, width: float, color: Color, duration: float, parent: Node) -> void:
	if not is_instance_valid(parent):
		return
	var root := Node2D.new()
	root.position = pos
	root.rotation = angle_rad
	root.z_index = 16

	var half_l := length * 0.5
	var half_w := width * 0.5
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([
		Vector2(-half_l * 1.06, 0.0),
		Vector2(-half_l * 0.24, -half_w * 1.24),
		Vector2(half_l * 1.06, 0.0),
		Vector2(-half_l * 0.24, half_w * 1.24),
	])
	shadow.color = Color(0.05, 0.01, 0.08, 0.42 if SettingsManager.reduced_screen_fx else 0.62)
	root.add_child(shadow)

	var outer := Polygon2D.new()
	outer.polygon = PackedVector2Array([
		Vector2(-half_l, 0.0),
		Vector2(-half_l * 0.25, -half_w),
		Vector2(half_l, 0.0),
		Vector2(-half_l * 0.25, half_w),
	])
	var fx_a := 0.48 if SettingsManager.reduced_screen_fx else 0.76
	outer.color = Color(color.r * 0.65, color.g * 0.55, color.b * 0.72, minf(color.a, fx_a))
	root.add_child(outer)

	var inner := Polygon2D.new()
	inner.polygon = PackedVector2Array([
		Vector2(-half_l * 0.78, 0.0),
		Vector2(-half_l * 0.2, -half_w * 0.36),
		Vector2(half_l * 0.85, 0.0),
		Vector2(-half_l * 0.2, half_w * 0.36),
	])
	inner.color = Color(1.0, 0.98, 0.92, 0.42 if SettingsManager.reduced_screen_fx else 0.72)
	inner.material = _additive_mat
	root.add_child(inner)

	root.scale = Vector2(0.35, 1.35)
	parent.add_child(root)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector2(1.28, 0.12), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 0.0, duration).set_delay(duration * 0.22)
	tw.chain().tween_callback(root.queue_free)

func spawn_blink_line(from_pos: Vector2, to_pos: Vector2, color: Color, width: float, duration: float, parent: Node) -> void:
	if not is_instance_valid(parent):
		return
	var outer := Line2D.new()
	outer.points = PackedVector2Array([from_pos, to_pos])
	outer.width = width
	outer.default_color = color
	outer.material = _additive_mat
	outer.z_index = 15
	if SettingsManager.reduced_screen_fx:
		outer.default_color.a = minf(color.a, 0.48)
	parent.add_child(outer)

	var core := Line2D.new()
	core.points = PackedVector2Array([from_pos, to_pos])
	core.width = maxf(1.5, width * 0.35)
	core.default_color = Color(1.0, 0.98, 0.92, 0.52 if SettingsManager.reduced_screen_fx else 0.95)
	core.material = _additive_mat
	core.z_index = 15
	parent.add_child(core)

	var tw := outer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(outer, "width", 0.5, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(outer, "modulate:a", 0.0, duration)
	tw.chain().tween_callback(outer.queue_free)

	var tw2 := core.create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(core, "width", 0.2, duration * 0.75)
	tw2.tween_property(core, "modulate:a", 0.0, duration * 0.75)
	tw2.chain().tween_callback(core.queue_free)

func spawn_flash_light(pos: Vector2, color: Color, energy: float, scale_val: float, duration: float, parent: Node) -> void:
	if not is_instance_valid(parent) or not is_instance_valid(_radial_light_tex):
		return
	for fl_i in range(_active_flash_lights.size() - 1, -1, -1):
		var fl_n: Variant = _active_flash_lights[fl_i]
		if not is_instance_valid(fl_n) or (fl_n as Node).is_queued_for_deletion():
			_active_flash_lights.remove_at(fl_i)
	var max_flash_lights := 1 if _is_web else 2
	while _active_flash_lights.size() >= max_flash_lights:
		var raw_oldest: Variant = _active_flash_lights.pop_front()
		if is_instance_valid(raw_oldest) and not (raw_oldest as Node).is_queued_for_deletion():
			var oldest := raw_oldest as PointLight2D
			if oldest.has_meta("_tw") and is_instance_valid(oldest.get_meta("_tw")):
				(oldest.get_meta("_tw") as Tween).kill()
			var fade_tw := oldest.create_tween()
			oldest.set_meta("_tw", fade_tw)
			if fade_tw.has_method("set_ignore_time_scale"):
				fade_tw.call("set_ignore_time_scale", true)
			fade_tw.tween_property(oldest, "energy", 0.0, 0.04)
			fade_tw.tween_callback(oldest.queue_free)
	var capped_energy := minf(energy, 0.90 if SettingsManager.reduced_screen_fx else 1.65)
	var adj_scale := scale_val * (0.72 if SettingsManager.reduced_screen_fx else 1.0)
	var light := PointLight2D.new()
	light.position = pos
	light.texture = _radial_light_tex
	light.texture_scale = adj_scale
	light.color = color
	light.energy = capped_energy
	parent.add_child(light)
	_active_flash_lights.append(light)

	var tw := light.create_tween()
	light.set_meta("_tw", tw)
	if tw.has_method("set_ignore_time_scale"):
		tw.call("set_ignore_time_scale", true)
	tw.set_parallel(true)
	tw.tween_property(light, "energy", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(light, "texture_scale", adj_scale * 1.35, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(light.queue_free)

func spawn_ground_pillar(pos: Vector2, height: float, width: float, color: Color, duration: float, parent: Node) -> void:
	if not is_instance_valid(parent):
		return
	var root := Node2D.new()
	root.position = pos
	root.z_index = 8

	var hw := width * 0.5
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(-hw, 0.0),
		Vector2(-hw * 0.45, -height),
		Vector2(0.0, -height * 1.15),
		Vector2(hw * 0.45, -height),
		Vector2(hw, 0.0),
	])
	poly.color = Color(color.r * 0.68, color.g * 0.58, color.b * 0.72, minf(color.a, 0.48 if SettingsManager.reduced_screen_fx else 0.78))
	root.add_child(poly)

	var core := Polygon2D.new()
	core.polygon = PackedVector2Array([
		Vector2(-hw * 0.35, 0.0),
		Vector2(0.0, -height * 0.92),
		Vector2(hw * 0.35, 0.0),
	])
	core.color = Color(1.0, 0.96, 0.85, 0.42 if SettingsManager.reduced_screen_fx else 0.72)
	core.material = _additive_mat
	root.add_child(core)

	root.scale = Vector2(0.7, 0.15)
	parent.add_child(root)

	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector2(1.15, 1.05), duration * 0.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(root, "scale", Vector2(0.25, 1.25), duration * 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(root, "modulate:a", 0.0, duration * 0.75)
	tw.chain().tween_callback(root.queue_free)

func unlock_achievement(ach_id: String) -> void:
	if in_dojo_mode or unlocked_achievements.has(ach_id):
		return
	unlocked_achievements[ach_id] = true
	if not run_newly_unlocked_achs.has(ach_id):
		run_newly_unlocked_achs.append(ach_id)
	_save_data()
