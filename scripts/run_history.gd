class_name RunHistory
extends RefCounted

# Grand Hall of Legends (Loop 8 v20.0):
# Atomic JSON storage of Top 10 career runs in user://run_history.json
const HISTORY_PATH := "user://run_history_xmas.json"
const HISTORY_TMP := "user://run_history_xmas.json.tmp"
const HISTORY_BAK := "user://run_history_xmas.json.bak"
const MAX_ENTRIES := 10

static func _safe_int(v: Variant, def: int) -> int:
	if typeof(v) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
		return int(v)
	if typeof(v) == TYPE_STRING and String(v).is_valid_int():
		return String(v).to_int()
	return def

static func _safe_float(v: Variant, def: float) -> float:
	var res := def
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		res = float(v)
	elif typeof(v) == TYPE_STRING and String(v).is_valid_float():
		res = String(v).to_float()
	if is_nan(res) or is_inf(res):
		return def
	return res

static func _safe_str(v: Variant, def: String) -> String:
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v)
		return s if not s.is_empty() else def
	return def

static func _sanitize_entry(item: Variant) -> Variant:
	if not (item is Dictionary):
		return null
	var d: Dictionary = item
	if not d.has("victory") or not d.has("kills") or not d.has("time_sec"):
		return null
	if typeof(d["victory"]) not in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
		return null
	var kills := _safe_int(d["kills"], -1)
	var time_sec := _safe_float(d["time_sec"], -1.0)
	if kills < 0 or time_sec < 0.0:
		return null
	return {
		"date": _safe_str(d.get("date", ""), ""),
		"mode": _safe_str(d.get("mode", "普通"), "普通"),
		"victory": bool(d["victory"]),
		"loop": maxi(1, _safe_int(d.get("loop", 1), 1)),
		"weapon": _safe_str(d.get("weapon", "断魂大剑"), "断魂大剑"),
		"kills": kills,
		"time_sec": time_sec,
		"heat": clampi(_safe_int(d.get("heat", 0), 0), 0, 14),
		"relics": maxi(0, _safe_int(d.get("relics", 0), 0)),
		"boons": maxi(0, _safe_int(d.get("boons", 0), 0)),
		"style": _safe_str(d.get("style", "-"), "-"),
	}

static func _read_json_array(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		return null
	var txt := fa.get_as_text()
	fa.close()
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Array):
		return null
	var raw_arr: Array = parsed
	var clean: Array = []
	for elem in raw_arr:
		var san: Variant = _sanitize_entry(elem)
		if san is Dictionary:
			clean.append(san)
	if not raw_arr.is_empty() and clean.is_empty():
		return null
	return clean

static func load_entries() -> Array:
	var primary: Variant = _read_json_array(HISTORY_PATH)
	if primary is Array:
		return primary as Array
	if FileAccess.file_exists(HISTORY_PATH):
		SaveManager.backup_corrupt_file(HISTORY_PATH)
	var bak: Variant = _read_json_array(HISTORY_BAK)
	if bak is Array:
		var recovered: Array = bak as Array
		SaveManager.write_text_safe(JSON.stringify(recovered, "\t"), HISTORY_PATH, HISTORY_TMP, HISTORY_BAK)
		return recovered
	return []

static func record_run(entry: Dictionary) -> void:
	var entries := load_entries()
	var san_entry: Variant = _sanitize_entry(entry)
	if not (san_entry is Dictionary):
		return
	entries.append(san_entry)
	entries.sort_custom(func(a: Variant, b: Variant) -> bool:
		var da: Dictionary = a if a is Dictionary else {}
		var db: Dictionary = b if b is Dictionary else {}
		var va := 1 if bool(da.get("victory", false)) else 0
		var vb := 1 if bool(db.get("victory", false)) else 0
		if va != vb:
			return va > vb
		var la := int(da.get("loop", 1))
		var lb := int(db.get("loop", 1))
		if la != lb:
			return la > lb
		var ka := int(da.get("kills", 0))
		var kb := int(db.get("kills", 0))
		if ka != kb:
			return ka > kb
		return float(da.get("time_sec", 9999.0)) < float(db.get("time_sec", 9999.0))
	)
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)
	SaveManager.write_text_safe(JSON.stringify(entries, "\t"), HISTORY_PATH, HISTORY_TMP, HISTORY_BAK)

static func format_time(sec: float) -> String:
	var total := maxi(0, int(sec))
	var mins := int(floor(float(total) / 60.0))
	var rem := total % 60
	return "%02d:%02d" % [mins, rem]
