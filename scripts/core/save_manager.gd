class_name SaveManager
extends RefCounted

const SAVE_PATH := "user://shadow_slash_save_xmas.cfg"
const SAVE_TMP := "user://shadow_slash_save_xmas.cfg.tmp"
const SAVE_BAK := "user://shadow_slash_save_xmas.cfg.bak"
const SAVE_VERSION := 1

static func safe_int(v: Variant, def: int) -> int:
	if typeof(v) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
		return int(v)
	if typeof(v) == TYPE_STRING and String(v).is_valid_int():
		return String(v).to_int()
	return def

static func write_config_safe(cfg: ConfigFile, path: String, tmp_path: String, bak_path: String) -> int:
	if OS.has_feature("web"):
		return cfg.save(path)
	var err := cfg.save(tmp_path)
	if err != OK:
		return err
	if FileAccess.file_exists(path) and not bak_path.is_empty():
		var probe := ConfigFile.new()
		if probe.load(path) == OK and not probe.get_sections().is_empty():
			DirAccess.copy_absolute(
				ProjectSettings.globalize_path(path),
				ProjectSettings.globalize_path(bak_path)
			)
	var tmp_abs := ProjectSettings.globalize_path(tmp_path)
	var dst_abs := ProjectSettings.globalize_path(path)
	if DirAccess.rename_absolute(tmp_abs, dst_abs) != OK:
		if DirAccess.copy_absolute(tmp_abs, dst_abs) == OK:
			DirAccess.remove_absolute(tmp_abs)
		else:
			return ERR_FILE_CANT_WRITE
	return OK

static func _is_valid_text_source(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var rf := FileAccess.open(path, FileAccess.READ)
	if rf == null:
		return false
	var raw := rf.get_as_text()
	var read_err := rf.get_error()
	rf.close()
	if read_err != OK and read_err != ERR_FILE_EOF:
		return false
	var trimmed := raw.strip_edges()
	if trimmed.is_empty():
		return false
	if path.ends_with(".json"):
		return JSON.parse_string(trimmed) != null
	return true

static func write_text_safe(content: String, path: String, tmp_path: String, bak_path: String) -> bool:
	if OS.has_feature("web"):
		var wf := FileAccess.open(path, FileAccess.WRITE)
		if wf == null:
			return false
		wf.store_string(content)
		wf.flush()
		var w_err := wf.get_error()
		wf.close()
		return w_err == OK
	var tf := FileAccess.open(tmp_path, FileAccess.WRITE)
	if tf == null:
		return false
	tf.store_string(content)
	tf.flush()
	var t_err := tf.get_error()
	tf.close()
	var tmp_abs := ProjectSettings.globalize_path(tmp_path)
	if t_err != OK:
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(tmp_abs)
		return false
	if not bak_path.is_empty() and _is_valid_text_source(path):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(path),
			ProjectSettings.globalize_path(bak_path)
		)
	var dst_abs := ProjectSettings.globalize_path(path)
	if DirAccess.rename_absolute(tmp_abs, dst_abs) != OK:
		if DirAccess.copy_absolute(tmp_abs, dst_abs) == OK:
			DirAccess.remove_absolute(tmp_abs)
		else:
			return false
	return true

static func backup_corrupt_file(path: String) -> void:
	if OS.has_feature("web") or not FileAccess.file_exists(path):
		return
	DirAccess.copy_absolute(
		ProjectSettings.globalize_path(path),
		ProjectSettings.globalize_path(path + ".corrupt")
	)

static func save_profile(cj: Node) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SAVE_VERSION)
	cfg.set_value("altar", "soul_points", maxi(0, int(cj.get("soul_points"))))
	cfg.set_value("altar", "hp_lvl", clampi(int(cj.get("altar_hp_lvl")), 0, 5))
	cfg.set_value("altar", "flame_lvl", clampi(int(cj.get("altar_flame_lvl")), 0, 4))
	cfg.set_value("altar", "exec_lvl", clampi(int(cj.get("altar_exec_lvl")), 0, 4))
	cfg.set_value("stats", "lifetime_kills", int(cj.get("lifetime_kills")))
	cfg.set_value("stats", "lifetime_parries", int(cj.get("lifetime_parries")))
	var achs: Dictionary = cj.get("unlocked_achievements")
	cfg.set_value("stats", "achievements", achs.keys())
	var wm: Dictionary = cj.get("weapon_mastery_xp")
	for wid in WeaponData.WEAPON_ORDER:
		cfg.set_value("weapon_mastery", wid, clampi(int(wm.get(wid, 0)), 0, WeaponMasteryData.XP_LV4))
	write_config_safe(cfg, SAVE_PATH, SAVE_TMP, SAVE_BAK)

static func _migrate_profile_cfg(cfg: ConfigFile) -> bool:
	var ver: int = safe_int(cfg.get_value("meta", "version", 0), 0)
	if ver >= SAVE_VERSION:
		return false
	if ver < 1:
		if not cfg.has_section_key("altar", "soul_points") and cfg.has_section_key("altar", "souls"):
			cfg.set_value("altar", "soul_points", safe_int(cfg.get_value("altar", "souls", 0), 0))
		cfg.set_value("meta", "version", 1)
	cfg.set_value("meta", "version", SAVE_VERSION)
	return true

static func load_profile(cj: Node) -> void:
	var achs: Dictionary = cj.get("unlocked_achievements")
	var wm: Dictionary = cj.get("weapon_mastery_xp")
	achs.clear()
	wm.clear()
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	var recovered_from_bak := false
	if (err != OK or (not cfg.has_section("altar") and not cfg.has_section("stats"))) and FileAccess.file_exists(SAVE_BAK):
		backup_corrupt_file(SAVE_PATH)
		cfg = ConfigFile.new()
		err = cfg.load(SAVE_BAK)
		if err == OK and (cfg.has_section("altar") or cfg.has_section("stats")):
			recovered_from_bak = true
	if err == OK and not cfg.get_sections().is_empty():
		var migrated: bool = _migrate_profile_cfg(cfg)
		cj.set("soul_points", maxi(0, safe_int(cfg.get_value("altar", "soul_points", 0), 0)))
		cj.set("altar_hp_lvl", clampi(safe_int(cfg.get_value("altar", "hp_lvl", 0), 0), 0, 5))
		cj.set("altar_flame_lvl", clampi(safe_int(cfg.get_value("altar", "flame_lvl", 0), 0), 0, 4))
		cj.set("altar_exec_lvl", clampi(safe_int(cfg.get_value("altar", "exec_lvl", 0), 0), 0, 4))
		cj.set("lifetime_kills", maxi(0, safe_int(cfg.get_value("stats", "lifetime_kills", 0), 0)))
		cj.set("lifetime_parries", maxi(0, safe_int(cfg.get_value("stats", "lifetime_parries", 0), 0)))
		var valid_ach_ids: Dictionary = {}
		for ach_def in CodexData.ACHIEVEMENTS:
			valid_ach_ids[String(ach_def["id"])] = true
		var raw_ach: Variant = cfg.get_value("stats", "achievements", [])
		if raw_ach is Array:
			for a in raw_ach:
				if typeof(a) in [TYPE_STRING, TYPE_STRING_NAME]:
					var aid := String(a)
					if valid_ach_ids.has(aid):
						achs[aid] = true
		for wid in WeaponData.WEAPON_ORDER:
			wm[wid] = clampi(safe_int(cfg.get_value("weapon_mastery", wid, 0), 0), 0, WeaponMasteryData.XP_LV4)
		if recovered_from_bak or migrated:
			write_config_safe(cfg, SAVE_PATH, SAVE_TMP, SAVE_BAK)
