extends Node

signal settings_changed
signal bindings_changed
signal input_device_changed(is_gamepad: bool)
signal skin_changed(skin_id: String)

const SETTINGS_PATH := "user://shadow_slash_settings_xmas.cfg"
const SETTINGS_TMP := "user://shadow_slash_settings_xmas.cfg.tmp"
const SETTINGS_BAK := "user://shadow_slash_settings_xmas.cfg.bak"
const XMAS_BRANCH_ACTIVE := true
const SETTINGS_VERSION := 2

const HEAT_PACTS := [
	{
		"id": "blood_tax",
		"name": "血债倍增",
		"name_en": "Blood Tax",
		"heat": 2,
		"desc": "血债透支反噬伤害 +50%，但清偿血债后暴击率额外 +15%。",
		"desc_en": "Overdraft backlash DMG +50%, but clearing debt grants +15% Crit."
	},
	{
		"id": "no_sanctuary",
		"name": "绝迹神殿",
		"name_en": "No Sanctuary",
		"heat": 2,
		"desc": "Boss 前不再出现【静谧神殿】回血门，强制在血祭试炼与魂火宝库间抉择。",
		"desc_en": "Removes pre-Boss Sanctuary heal doors; choose Blood Trials or Vaults."
	},
	{
		"id": "swift_foes",
		"name": "狂暴深渊",
		"name_en": "Abyssal Frenzy",
		"heat": 3,
		"desc": "敌方与 Boss 伤害进一步 +15%、魂韧上限 +20%，极高战斗压迫感。",
		"desc_en": "Enemy & Boss DMG +15%, Posture cap +20% for relentless pressure."
	},
	{
		"id": "fragile_soul",
		"name": "琉璃魂躯",
		"name_en": "Glass Soul",
		"heat": 3,
		"desc": "最大生命上限 -20%，但开局直接获得 +50% 魂焰且全局灵魂收益额外 +20%。",
		"desc_en": "Max HP -20%, but start with +50% Soul Flame and +20% Souls gained."
	},
	{
		"id": "hazard_frenzy",
		"name": "机关狂乱",
		"name_en": "Trap Frenzy",
		"heat": 2,
		"desc": "敌方生命 +15%，但所有地形机关伤害与削韧提升 +40%，鼓励极限地形杀。",
		"desc_en": "Enemy HP +15%, but arena traps deal +40% DMG & Posture break."
	},
	{
		"id": "boss_enrage",
		"name": "镇魂绝境",
		"name_en": "Boss Enrage",
		"heat": 2,
		"desc": "Boss 韧性上限 +25%，但每次【破韧吞噬】伤害升至 28% 并额外掉落 +15 灵魂。",
		"desc_en": "Boss Posture +25%, but Posture Devour deals 28% HP and +15 Souls."
	},
	{
		"id": "naughty_list",
		"name": "顽皮清单",
		"name_en": "Naughty List",
		"heat": 2,
		"desc": "非 Boss 房开战 10 秒必响【坎卜斯霜钟】（8秒高伤互博），清房额外赏金 +40 灵魂。",
		"desc_en": "Krampus Bell rings 10s into non-Boss fights (8s frenzy); +40 Souls on clear."
	},
	{
		"id": "bitter_winter",
		"name": "严冬寒夜",
		"name_en": "Bitter Winter",
		"heat": 2,
		"desc": "常规回血量减半，但每次弹反或斩魂处决额外回复 +8 魂焰并赏赐 +5 灵魂。",
		"desc_en": "Standard healing halved, but every Parry or Execute grants +8 Flame & +5 Souls."
	}
]

# Display settings
var window_mode: int = 0          # 0 = Windowed, 1 = Borderless Fullscreen, 2 = Exclusive Fullscreen
var vsync_enabled: bool = true
var reduced_screen_fx: bool = false
var vibration_enabled: bool = true
var bgm_muted: bool = false
var selected_skin: String = "shadow_knight"
var starting_weapon: String = "greatsword"
var heat_level: int = 0
var custom_run_seed: int = 0
const PRESET_SEEDS := [0, 7749, 2026, 9999]
var challenge_trial: String = "standard"
const CHALLENGE_TRIALS := ["standard", "one_hp_asura", "parry_master", "echo_puppeteer", "blade_tempest", "iron_discipline", "pawn_addict"]
var active_pacts: Dictionary = {}
var language: String = "zh"

# Audio settings (linear 0.0 .. 1.0)
var master_volume: float = 0.85
var bgm_volume: float = 0.75
var sfx_volume: float = 0.85

# Dynamic input device tracking
var using_gamepad: bool = false
var last_joypad_id: int = 0

const RESERVED_KEYS := [KEY_ESCAPE, KEY_F11, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_M, KEY_R, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]

# Default keyboard physical_keycodes for all 11 core gameplay actions
const REBINDABLE_ACTIONS := [
	{"action": "move_left", "label": "向左移动", "label_en": "Move Left", "default_key": KEY_A, "pad": "←/摇杆", "pad_en": "←/Stick"},
	{"action": "move_right", "label": "向右移动", "label_en": "Move Right", "default_key": KEY_D, "pad": "→/摇杆", "pad_en": "→/Stick"},
	{"action": "move_down", "label": "下蹲/下穿", "label_en": "Crouch/Drop", "default_key": KEY_S, "pad": "↓/摇杆", "pad_en": "↓/Stick"},
	{"action": "jump", "label": "跳跃/二段跳", "label_en": "Jump/Double", "default_key": KEY_K, "pad": "A", "pad_en": "A"},
	{"action": "attack", "label": "近战连斩", "label_en": "Melee Slash", "default_key": KEY_J, "pad": "X", "pad_en": "X"},
	{"action": "dash", "label": "暗影翻滚", "label_en": "Shadow Roll", "default_key": KEY_L, "pad": "B", "pad_en": "B"},
	{"action": "skill_1", "label": "处决 / 剑气", "label_en": "Execute/Wave", "default_key": KEY_U, "pad": "Y", "pad_en": "Y"},
	{"action": "skill_2", "label": "暗影乱舞", "label_en": "Shadow Flurry", "default_key": KEY_I, "pad": "LB", "pad_en": "LB"},
	{"action": "switch_weapon", "label": "切换神兵", "label_en": "Swap Weapon", "default_key": KEY_Q, "pad": "RB", "pad_en": "RB"},
	{"action": "blood_pact", "label": "血契抵押", "label_en": "Blood Pact", "default_key": KEY_O, "pad": "RT", "pad_en": "RT"},
	{"action": "chalice", "label": "血契圣杯/凝珠", "label_en": "Blood Chalice", "default_key": KEY_H, "pad": "R3", "pad_en": "R3"},
]

var custom_keys: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("web"):
		DisplayServer.window_set_min_size(Vector2i(640, 360))
	_register_default_gamepad_bindings()
	load_settings()
	apply_all_settings()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 and not OS.has_feature("web"):
			toggle_fullscreen()
			get_viewport().set_input_as_handled()
			return
		if using_gamepad:
			using_gamepad = false
			stop_gamepad_vibration()
			input_device_changed.emit(false)
	elif event is InputEventMouseButton and event.pressed:
		if using_gamepad:
			using_gamepad = false
			stop_gamepad_vibration()
			input_device_changed.emit(false)
	elif event is InputEventJoypadButton and event.pressed:
		last_joypad_id = event.device
		if not using_gamepad:
			using_gamepad = true
			input_device_changed.emit(true)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.50:
		last_joypad_id = event.device
		if not using_gamepad:
			using_gamepad = true
			input_device_changed.emit(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		stop_gamepad_vibration()

func _register_default_gamepad_bindings() -> void:
	# Add full XInput / standard gamepad controls without removing keyboard bindings
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0, 0.25)
	_add_joy_button("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0, 0.25)
	_add_joy_button("move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_axis("move_down", JOY_AXIS_LEFT_Y, 1.0, 0.35)
	_add_joy_button("move_down", JOY_BUTTON_DPAD_DOWN)

	_add_joy_button("jump", JOY_BUTTON_A)
	_add_joy_button("attack", JOY_BUTTON_X)
	_add_joy_button("dash", JOY_BUTTON_B)
	_add_joy_button("skill_1", JOY_BUTTON_Y)
	_add_joy_button("skill_2", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_button("switch_weapon", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_axis("blood_pact", JOY_AXIS_TRIGGER_RIGHT, 1.0, 0.35)
	if not InputMap.has_action("pause_game"):
		InputMap.add_action("pause_game")
		var esc_ev := InputEventKey.new()
		esc_ev.physical_keycode = KEY_ESCAPE
		InputMap.action_add_event("pause_game", esc_ev)
	_add_joy_button("pause_game", JOY_BUTTON_START)
	if not InputMap.has_action("chalice"):
		InputMap.add_action("chalice")
		var h_ev := InputEventKey.new()
		h_ev.physical_keycode = KEY_H
		InputMap.action_add_event("chalice", h_ev)
	_add_joy_button("chalice", JOY_BUTTON_RIGHT_STICK)
	_add_joy_button("ui_cancel", JOY_BUTTON_START)
	_add_joy_button("ui_cancel", JOY_BUTTON_B)
	_add_joy_button("reset_wave", JOY_BUTTON_BACK)

func _add_joy_button(action: String, btn: JoyButton) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and ev.button_index == btn:
			return
	var jb := InputEventJoypadButton.new()
	jb.button_index = btn
	InputMap.action_add_event(action, jb)

func _add_joy_axis(action: String, axis: JoyAxis, axis_val: float, deadzone: float) -> void:
	if not InputMap.has_action(action):
		return
	InputMap.action_set_deadzone(action, deadzone)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion and ev.axis == axis and signf(ev.axis_value) == signf(axis_val):
			return
	var jm := InputEventJoypadMotion.new()
	jm.axis = axis
	jm.axis_value = axis_val
	InputMap.action_add_event(action, jm)

func toggle_fullscreen() -> void:
	window_mode = 1 if window_mode == 0 else 0
	apply_display_settings()
	save_settings()
	settings_changed.emit()

func cycle_window_mode() -> void:
	window_mode = (window_mode + 1) % 3
	apply_display_settings()
	save_settings()
	settings_changed.emit()

func get_window_mode_name() -> String:
	match window_mode:
		1: return LocData.t("win_borderless")
		2: return LocData.t("win_exclusive")
		_: return LocData.t("win_windowed")

func set_vsync(enabled: bool) -> void:
	vsync_enabled = enabled
	apply_display_settings()
	save_settings()
	settings_changed.emit()

func set_master_volume(v: float, save_now: bool = true) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	apply_audio_settings()
	if save_now:
		save_settings()

func set_bgm_volume(v: float, save_now: bool = true) -> void:
	bgm_volume = clampf(v, 0.0, 1.0)
	var unmuted_now := false
	if bgm_volume > 0.01 and bgm_muted:
		bgm_muted = false
		unmuted_now = true
	apply_audio_settings()
	if unmuted_now and CombatJuice.has_method("start_bgm"):
		CombatJuice.start_bgm()
	if save_now:
		save_settings()

func set_sfx_volume(v: float, save_now: bool = true) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	apply_audio_settings()
	if save_now:
		save_settings()

func set_bgm_muted(muted: bool) -> void:
	bgm_muted = muted
	apply_audio_settings()
	save_settings()
	settings_changed.emit()

func set_vibration_enabled(enabled: bool) -> void:
	vibration_enabled = enabled
	if not enabled:
		stop_gamepad_vibration()
	save_settings()
	settings_changed.emit()

func get_bgm_base_db() -> float:
	if bgm_muted or bgm_volume <= 0.01:
		return -80.0
	return linear_to_db(pow(bgm_volume, 1.6))

func apply_all_settings() -> void:
	apply_display_settings()
	apply_audio_settings()
	apply_key_bindings()

func apply_display_settings() -> void:
	if OS.has_feature("web"):
		return
	match window_mode:
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(Vector2i(1280, 720))
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	)

func apply_audio_settings() -> void:
	_apply_bus_vol("Master", master_volume)
	_apply_bus_vol("BGM", 0.0 if bgm_muted else bgm_volume)
	_apply_bus_vol("SFX_Combat", sfx_volume)
	_apply_bus_vol("SFX_UI", sfx_volume)
	_apply_bus_vol("SFX_Hero", sfx_volume)

func _apply_bus_vol(bus_name: String, lin: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var muted := lin <= 0.01
	AudioServer.set_bus_mute(idx, muted)
	if not muted:
		AudioServer.set_bus_volume_db(idx, linear_to_db(pow(lin, 1.6)))

func _is_rebindable_action(action: String) -> bool:
	for entry in REBINDABLE_ACTIONS:
		if String(entry["action"]) == action:
			return true
	return false

func _get_default_key(action: String) -> int:
	for entry in REBINDABLE_ACTIONS:
		if String(entry["action"]) == action:
			return int(entry["default_key"])
	return 0

func get_heat_pact_name(pact: Dictionary) -> String:
	if language == "en":
		return String(pact.get("name_en", pact.get("name", "")))
	return String(pact.get("name", ""))

func get_heat_pact_desc(pact: Dictionary) -> String:
	if language == "en":
		return String(pact.get("desc_en", pact.get("desc", "")))
	return String(pact.get("desc", ""))

func get_action_label(action: String) -> String:
	for entry in REBINDABLE_ACTIONS:
		if entry["action"] == action:
			if language == "en":
				return String(entry.get("label_en", entry["label"]))
			return String(entry["label"])
	return action

func get_primary_key(action: String) -> int:
	if custom_keys.has(action):
		return int(custom_keys[action])
	return _get_default_key(action)

func rebind_action_key(action: String, physical_keycode: Key) -> String:
	if not _is_rebindable_action(action) or not InputMap.has_action(action):
		return "error"
	var kc := int(physical_keycode)
	if kc <= 0 or RESERVED_KEYS.has(kc):
		return "reserved"
	var old_key := get_primary_key(action)
	if old_key <= 0:
		return "error"
	var swapped_label := ""
	for entry in REBINDABLE_ACTIONS:
		var other_act: String = String(entry["action"])
		if other_act != action and get_primary_key(other_act) == kc:
			custom_keys[other_act] = old_key
			swapped_label = get_action_label(other_act)
			break
	custom_keys[action] = kc
	apply_key_bindings()
	save_settings()
	bindings_changed.emit()
	return ("swapped:" + swapped_label) if swapped_label != "" else "ok"

func reset_default_bindings() -> void:
	custom_keys.clear()
	for entry in REBINDABLE_ACTIONS:
		var act: String = entry["action"]
		var def_key: Key = int(entry["default_key"]) as Key
		_apply_single_key(act, def_key)
	save_settings()
	bindings_changed.emit()

func apply_key_bindings() -> void:
	for entry in REBINDABLE_ACTIONS:
		var act: String = entry["action"]
		var kc := get_primary_key(act)
		if kc > 0:
			_apply_single_key(act, kc as Key)

const SECONDARY_KEYS := {
	"move_left": [KEY_LEFT],
	"move_right": [KEY_RIGHT],
	"move_down": [KEY_DOWN],
	"jump": [KEY_W, KEY_SPACE, KEY_UP],
	"dash": [KEY_SHIFT],
}

func _apply_single_key(action: String, physical_keycode: Key) -> void:
	# Preserve all joypad events + secondary helper keys; set primary keyboard event
	var preserved: Array[InputEvent] = []
	var primary_ev := InputEventKey.new()
	primary_ev.physical_keycode = physical_keycode
	preserved.append(primary_ev)
	if SECONDARY_KEYS.has(action):
		var occupied_primaries := {}
		for entry in REBINDABLE_ACTIONS:
			occupied_primaries[get_primary_key(String(entry["action"]))] = true
		for sec_k in SECONDARY_KEYS[action]:
			var sk := int(sec_k)
			if sk != int(physical_keycode) and not occupied_primaries.has(sk):
				var s_ev := InputEventKey.new()
				s_ev.physical_keycode = sk as Key
				preserved.append(s_ev)
	for ev in InputMap.action_get_events(action):
		if not (ev is InputEventKey):
			preserved.append(ev)
	InputMap.action_erase_events(action)
	for ev in preserved:
		InputMap.action_add_event(action, ev)

func get_action_prompt(action: String) -> String:
	if using_gamepad:
		for entry in REBINDABLE_ACTIONS:
			if entry["action"] == action:
				if language == "en":
					return String(entry.get("pad_en", entry["pad"]))
				return String(entry["pad"])
	return get_action_key_name(action)

func get_action_key_name(action: String) -> String:
	if custom_keys.has(action):
		return OS.get_keycode_string(int(custom_keys[action]) as Key)
	if InputMap.has_action(action):
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				var kc: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
				if kc != KEY_NONE:
					return OS.get_keycode_string(kc)
	for entry in REBINDABLE_ACTIONS:
		if entry["action"] == action:
			return OS.get_keycode_string(int(entry["default_key"]) as Key)
	return "?"

func vibrate_gamepad(weak: float, strong: float, duration: float) -> void:
	if not vibration_enabled or not using_gamepad:
		return
	if is_nan(duration) or is_inf(duration) or duration <= 0.0:
		return
	var safe_weak := 0.0 if (is_nan(weak) or is_inf(weak)) else clampf(weak, 0.0, 1.0)
	var safe_strong := 0.0 if (is_nan(strong) or is_inf(strong)) else clampf(strong, 0.0, 1.0)
	if safe_weak <= 0.0 and safe_strong <= 0.0:
		return
	var safe_dur := clampf(duration, 0.01, 5.0)
	var pads := Input.get_connected_joypads()
	if pads.size() > 0:
		var pad_id := last_joypad_id if pads.has(last_joypad_id) else int(pads[0])
		Input.start_joy_vibration(pad_id, safe_weak, safe_strong, safe_dur)

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SETTINGS_VERSION)
	cfg.set_value("display", "window_mode", clampi(window_mode, 0, 2))
	cfg.set_value("display", "vsync", vsync_enabled)
	cfg.set_value("display", "reduced_screen_fx", reduced_screen_fx)
	cfg.set_value("display", "vibration_enabled", vibration_enabled)
	cfg.set_value("audio", "bgm_muted", bgm_muted)
	cfg.set_value("profile", "selected_skin", selected_skin)
	cfg.set_value("profile", "starting_weapon", starting_weapon)
	cfg.set_value("profile", "heat_level", heat_level)
	cfg.set_value("profile", "active_pacts", active_pacts.keys())
	cfg.set_value("profile", "challenge_trial", challenge_trial)
	cfg.set_value("profile", "custom_run_seed", custom_run_seed)
	cfg.set_value("profile", "language", language)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "bgm", bgm_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	for act in custom_keys.keys():
		cfg.set_value("keys", String(act), int(custom_keys[act]))

	SaveManager.write_config_safe(cfg, SETTINGS_PATH, SETTINGS_TMP, SETTINGS_BAK)

func _migrate_settings_cfg(cfg: ConfigFile) -> bool:
	var ver: int = _safe_int(cfg.get_value("meta", "version", 0), 0)
	if ver >= SETTINGS_VERSION:
		return false
	if ver < 1:
		if not cfg.has_section_key("display", "reduced_screen_fx"):
			cfg.set_value("display", "reduced_screen_fx", false)
		if not cfg.has_section_key("display", "vibration_enabled"):
			cfg.set_value("display", "vibration_enabled", true)
	if ver < 2:
		if not cfg.has_section_key("profile", "language"):
			cfg.set_value("profile", "language", "zh")
		if not cfg.has_section_key("profile", "custom_run_seed"):
			cfg.set_value("profile", "custom_run_seed", 0)
		cfg.set_value("display", "window_mode", clampi(_safe_int(cfg.get_value("display", "window_mode", 0), 0), 0, 2))
	cfg.set_value("meta", "version", SETTINGS_VERSION)
	return true

func load_settings() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(SETTINGS_PATH)
	var recovered_from_bak := false
	if (err != OK or cfg.get_sections().is_empty()) and FileAccess.file_exists(SETTINGS_BAK):
		SaveManager.backup_corrupt_file(SETTINGS_PATH)
		cfg = ConfigFile.new()
		err = cfg.load(SETTINGS_BAK)
		if err == OK and not cfg.get_sections().is_empty():
			recovered_from_bak = true
	if err != OK or cfg.get_sections().is_empty():
		return
	var migrated: bool = _migrate_settings_cfg(cfg)
	window_mode = clampi(_safe_int(cfg.get_value("display", "window_mode", 0), 0), 0, 2)
	vsync_enabled = bool(cfg.get_value("display", "vsync", true))
	reduced_screen_fx = bool(cfg.get_value("display", "reduced_screen_fx", false))
	vibration_enabled = bool(cfg.get_value("display", "vibration_enabled", true))
	bgm_muted = bool(cfg.get_value("audio", "bgm_muted", false))
	var raw_skin := _safe_str(cfg.get_value("profile", "selected_skin", "shadow_knight"), "shadow_knight")
	selected_skin = raw_skin if SkinData.SKIN_ORDER.has(raw_skin) else "shadow_knight"
	var raw_wep_var: Variant = cfg.get_value("profile", "starting_weapon", "greatsword")
	if typeof(raw_wep_var) == TYPE_INT and int(raw_wep_var) >= 0 and int(raw_wep_var) < WeaponData.WEAPON_ORDER.size():
		starting_weapon = WeaponData.WEAPON_ORDER[int(raw_wep_var)]
	else:
		var raw_wep := _safe_str(raw_wep_var, "greatsword")
		starting_weapon = raw_wep if WeaponData.WEAPON_ORDER.has(raw_wep) else "greatsword"
	heat_level = clampi(_safe_int(cfg.get_value("profile", "heat_level", 0), 0), 0, 18)
	active_pacts.clear()
	var valid_pact_ids: Dictionary = {}
	for pdef in HEAT_PACTS:
		valid_pact_ids[String(pdef["id"])] = true
	var has_pacts_key := cfg.has_section_key("profile", "active_pacts")
	var saved_pacts: Variant = cfg.get_value("profile", "active_pacts", [])
	if saved_pacts is Array:
		for pid in saved_pacts:
			var spid := _safe_str(pid, "")
			if valid_pact_ids.has(spid):
				active_pacts[spid] = true
	if active_pacts.size() > 0:
		_recompute_heat_from_pacts()
	elif has_pacts_key:
		heat_level = 0
	var raw_trial := _safe_str(cfg.get_value("profile", "challenge_trial", "standard"), "standard")
	challenge_trial = raw_trial if CHALLENGE_TRIALS.has(raw_trial) else "standard"
	var raw_seed := _safe_int(cfg.get_value("profile", "custom_run_seed", 0), 0)
	custom_run_seed = raw_seed if PRESET_SEEDS.has(raw_seed) else 0
	var raw_lang := _safe_str(cfg.get_value("profile", "language", "zh"), "zh")
	language = raw_lang if raw_lang in ["zh", "en"] else "zh"
	TranslationServer.set_locale(language)
	master_volume = clampf(_safe_float(cfg.get_value("audio", "master", 0.85), 0.85), 0.0, 1.0)
	bgm_volume = clampf(_safe_float(cfg.get_value("audio", "bgm", 0.75), 0.75), 0.0, 1.0)
	sfx_volume = clampf(_safe_float(cfg.get_value("audio", "sfx", 0.85), 0.85), 0.0, 1.0)
	custom_keys.clear()
	if cfg.has_section("keys"):
		var raw_custom: Dictionary = {}
		var used_kvs: Dictionary = {}
		for act in cfg.get_section_keys("keys"):
			var act_str := String(act)
			if not _is_rebindable_action(act_str) or not InputMap.has_action(act_str):
				continue
			var kv := _safe_int(cfg.get_value("keys", act, 0), 0)
			var def_kv := _get_default_key(act_str)
			if kv <= 0 or kv == def_kv or RESERVED_KEYS.has(kv) or used_kvs.has(kv):
				continue
			raw_custom[act_str] = kv
			used_kvs[kv] = true
		var changed := true
		while changed:
			changed = false
			var default_occupied: Dictionary = {}
			for entry in REBINDABLE_ACTIONS:
				var e_act: String = String(entry["action"])
				if not raw_custom.has(e_act):
					default_occupied[int(entry["default_key"])] = true
			for c_act in raw_custom.keys():
				if default_occupied.has(int(raw_custom[c_act])):
					raw_custom.erase(c_act)
					changed = true
		for final_act in raw_custom.keys():
			custom_keys[String(final_act)] = int(raw_custom[final_act])
	if recovered_from_bak or migrated:
		SaveManager.write_config_safe(cfg, SETTINGS_PATH, SETTINGS_TMP, SETTINGS_BAK)

func stop_gamepad_vibration() -> void:
	for jid in Input.get_connected_joypads():
		Input.stop_joy_vibration(jid)
	if last_joypad_id >= 0:
		Input.stop_joy_vibration(last_joypad_id)

func set_reduced_screen_fx(enabled: bool) -> void:
	reduced_screen_fx = enabled
	save_settings()
	settings_changed.emit()

func set_selected_skin(skin_id: String) -> void:
	selected_skin = skin_id
	save_settings()
	skin_changed.emit(skin_id)

func set_heat_level(lvl: int) -> void:
	heat_level = clampi(lvl, 0, 18)
	save_settings()
	settings_changed.emit()

func get_hazard_damage_mult() -> float:
	var m := 1.40 if has_heat_pact("hazard_frenzy") else 1.0
	if CombatJuice.has_endless_affix("abyssal_gravity"):
		m *= 1.35
	return m

func get_endless_law_name(loop_num: int) -> String:
	if loop_num <= 1:
		return ""
	var law_key := mini(loop_num, 5)
	if language == "en":
		match law_key:
			2: return "Abyss Law · Blood Moon Tide"
			3: return "Abyss Law · Shattered Mirror"
			4: return "Abyss Law · Eternal Night"
			_: return "Abyss Law · Final Echo"
	return "深渊法则·" + String(ChapterData.ENDLESS_LAWS.get(law_key, {}).get("name", "永夜深渊"))

func get_heat_hp_mult() -> float:
	var base := 1.0 + float(heat_level) * 0.12
	if has_heat_pact("hazard_frenzy"):
		base += 0.15
	return base

func _safe_int(v: Variant, def: int) -> int:
	if typeof(v) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
		return int(v)
	if typeof(v) == TYPE_STRING and String(v).is_valid_int():
		return String(v).to_int()
	return def

func _safe_float(v: Variant, def: float) -> float:
	var res := def
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		res = float(v)
	elif typeof(v) == TYPE_STRING and String(v).is_valid_float():
		res = String(v).to_float()
	if is_nan(res) or is_inf(res):
		return def
	return res

func _safe_str(v: Variant, def: String) -> String:
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v)
	return def

func _recompute_heat_from_pacts() -> void:
	var total := 0
	for p in HEAT_PACTS:
		if active_pacts.has(String(p["id"])):
			total += int(p["heat"])
	heat_level = clampi(total, 0, 18)

func toggle_heat_pact(pact_id: String) -> bool:
	if active_pacts.has(pact_id):
		active_pacts.erase(pact_id)
	else:
		active_pacts[pact_id] = true
	_recompute_heat_from_pacts()
	save_settings()
	settings_changed.emit()
	return active_pacts.has(pact_id)

func has_heat_pact(pact_id: String) -> bool:
	return active_pacts.has(pact_id)

func get_heat_dmg_mult() -> float:
	var bonus := 0.15 if has_heat_pact("swift_foes") else 0.0
	return 1.0 + float(heat_level) * 0.08 + bonus

func cycle_challenge_trial() -> String:
	var idx := CHALLENGE_TRIALS.find(challenge_trial)
	challenge_trial = CHALLENGE_TRIALS[(idx + 1) % CHALLENGE_TRIALS.size()]
	save_settings()
	settings_changed.emit()
	return challenge_trial

func get_trial_label() -> String:
	if language == "en":
		match challenge_trial:
			"one_hp_asura": return "Trial: 1-HP Asura (+100%)"
			"parry_master": return "Trial: Parry Master (+80%)"
			"echo_puppeteer": return "Trial: Echo Master (+80%)"
			"blade_tempest": return "Trial: Blade Tempest (+80%)"
			"iron_discipline": return "Trial: Iron Vow (+90%)"
			"pawn_addict": return "Trial: Pawn Addict (+110%)"
			_: return "Trial: Standard"
	match challenge_trial:
		"one_hp_asura": return "试炼: 一血修罗 (+100%魂)"
		"parry_master": return "试炼: 纯弹反宗师 (+80%魂)"
		"echo_puppeteer": return "试炼: 幽影傀儡师 (+80%魂)"
		"blade_tempest": return "试炼: 百兵流转 (+80%魂)"
		"iron_discipline": return "试炼: 净血苦行 (+90%魂)"
		"pawn_addict": return "试炼: 典当狂徒 (+110%魂)"
		_: return "试炼: 标准模式"

func get_trial_desc() -> String:
	if language == "en":
		match challenge_trial:
			"one_hp_asura": return "Max HP locked at 1. Master dodging and Soul Orbs."
			"parry_master": return "Basic attacks weakened; Parry & Clash DMG surges."
			"echo_puppeteer": return "Direct hits weakened; Shadow Echoes & Blasts carry."
			"blade_tempest": return "Rapid weapon swap, x1.65 swap arts, 9s Synergy."
			"iron_discipline": return "No Blood Pacts/rally heal; +25% Max HP & stronger Executes."
			"pawn_addict": return "Start with Sight+Time Pacts, Taunt Ticket & Pocket Belltower."
			_: return "Standard ShadowSlash rules with all mechanics active."
	match challenge_trial:
		"one_hp_asura": return "最大生命锁定为 1，极限走位与护命魂珠博弈"
		"parry_master": return "普攻大幅降低，弹反与拼刀伤害成倍暴涨"
		"echo_puppeteer": return "本体伤害降低，残影与影爆为核心输出"
		"blade_tempest": return "切刀冷却极短、切刀变招×1.65，双刃同调延至 9s"
		"iron_discipline": return "禁用血契与虚血回血，最大生命 +25% 且处决回血/魂焰提升"
		"pawn_addict": return "开局签订视力+时间双血契，并携挑衅当票+随身钟楼极限速杀"
		_: return "标准暗影斩魂规则，全机制开放"

func get_trial_soul_mult() -> float:
	match challenge_trial:
		"pawn_addict": return 2.1
		"one_hp_asura": return 2.0
		"iron_discipline": return 1.9
		"parry_master", "echo_puppeteer", "blade_tempest": return 1.8
		_: return 1.0

func cycle_run_seed() -> int:
	var idx := PRESET_SEEDS.find(custom_run_seed)
	custom_run_seed = PRESET_SEEDS[(idx + 1) % PRESET_SEEDS.size()]
	save_settings()
	settings_changed.emit()
	return custom_run_seed

func get_seed_label() -> String:
	if language == "en":
		return "Seed: Random" if custom_run_seed == 0 else ("Seed: #%d" % custom_run_seed)
	return "种子: 随机" if custom_run_seed == 0 else ("种子: #%d" % custom_run_seed)

func get_heat_soul_mult() -> float:
	var bonus := 0.20 if has_heat_pact("fragile_soul") else 0.0
	return 1.0 + float(heat_level) * 0.12 + bonus

func toggle_language() -> void:
	language = "en" if language == "zh" else "zh"
	TranslationServer.set_locale(language)
	save_settings()
	settings_changed.emit()

func cycle_starting_weapon() -> String:
	var idx := WeaponData.WEAPON_ORDER.find(starting_weapon)
	starting_weapon = String(WeaponData.WEAPON_ORDER[(idx + 1) % WeaponData.WEAPON_ORDER.size()])
	save_settings()
	settings_changed.emit()
	return starting_weapon

func get_starting_weapon_index() -> int:
	var idx := WeaponData.WEAPON_ORDER.find(starting_weapon)
	return idx if idx >= 0 else 0
