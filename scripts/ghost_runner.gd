class_name GhostRunner
extends Node2D

# Local JSON Ghost Run (user://ghost_best.json)
# Records player trajectory every 0.12s during standard runs and replays translucent gold ghost
# along with live split delta against personal best time.
const GHOST_SAVE_PATH := "user://ghost_best_xmas.json"
const GHOST_SAVE_BAK := "user://ghost_best_xmas.json.bak"
const SAMPLE_INTERVAL := 0.12
const MAX_RECORDED_FRAMES := 4500
const GHOST_TEX := preload("res://assets/sprites/player_idle.png")

var best_time: float = -1.0
var best_frames: Array = []
var best_room_splits: Dictionary = {}

var _recording: Array = []
var _current_room_splits: Dictionary = {}
var _sample_accum: float = 0.0
var _active: bool = false
var _playback_idx: int = 0
var _current_room_idx: int = 0
var _ghost_sprite: Sprite2D
var _ghost_tag: Label

func _ready() -> void:
	z_index = 9
	_ghost_sprite = Sprite2D.new()
	_ghost_sprite.texture = GHOST_TEX
	_ghost_sprite.offset = Vector2(0.0, -22.0)
	_ghost_sprite.position = Vector2(0.0, 16.0)
	_ghost_sprite.modulate = Color(1.0, 0.86, 0.36, 0.42)
	_ghost_sprite.material = CombatJuice.get_additive_material()
	_ghost_sprite.visible = false
	add_child(_ghost_sprite)

	_ghost_tag = Label.new()
	_ghost_tag.text = "幽灵纪录"
	_ghost_tag.position = Vector2(-20.0, -34.0)
	_ghost_tag.add_theme_font_size_override("font_size", 7)
	_ghost_tag.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40, 0.78))
	_ghost_tag.visible = false
	add_child(_ghost_tag)

	load_best()

func _read_json_dict(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		return null
	var txt := fa.get_as_text()
	fa.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return null

func load_best() -> void:
	best_time = -1.0
	best_frames.clear()
	best_room_splits.clear()
	var parsed: Variant = _read_json_dict(GHOST_SAVE_PATH)
	if typeof(parsed) != TYPE_DICTIONARY:
		if FileAccess.file_exists(GHOST_SAVE_PATH):
			SaveManager.backup_corrupt_file(GHOST_SAVE_PATH)
		parsed = _read_json_dict(GHOST_SAVE_BAK)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	best_time = float(d.get("best_time", -1.0))
	var raw_frames: Variant = d.get("frames", [])
	if typeof(raw_frames) == TYPE_ARRAY:
		for fr in raw_frames:
			if typeof(fr) == TYPE_ARRAY and (fr as Array).size() >= 5:
				best_frames.append(fr)
	var raw_splits: Variant = d.get("room_splits", {})
	if typeof(raw_splits) == TYPE_DICTIONARY:
		best_room_splits = raw_splits

func start_run(enabled: bool) -> void:
	_active = enabled
	_recording.clear()
	_current_room_splits.clear()
	_sample_accum = 0.0
	_playback_idx = 0
	_current_room_idx = 0
	_set_ghost_visible(false)

func set_room(room_idx: int, elapsed: float) -> void:
	_current_room_idx = room_idx
	if _active and not _current_room_splits.has(str(room_idx)):
		_current_room_splits[str(room_idx)] = snappedf(elapsed, 0.01)

func update_tick(delta: float, elapsed: float, player_node: Node2D, player_facing: int, in_sanctuary: bool) -> void:
	if not _active or not is_instance_valid(player_node) or in_sanctuary:
		_set_ghost_visible(false)
		return

	_sample_accum += delta
	if _sample_accum >= SAMPLE_INTERVAL and _recording.size() < MAX_RECORDED_FRAMES:
		_sample_accum -= SAMPLE_INTERVAL
		_recording.append([
			snappedf(elapsed, 0.02),
			_current_room_idx,
			snappedf(player_node.global_position.x, 0.5),
			snappedf(player_node.global_position.y, 0.5),
			1 if player_facing < 0 else 0
		])

	if best_frames.is_empty():
		_set_ghost_visible(false)
		return

	while _playback_idx + 1 < best_frames.size() and float(best_frames[_playback_idx + 1][0]) <= elapsed:
		_playback_idx += 1

	var cur: Array = best_frames[_playback_idx]
	var ghost_room := int(cur[1])
	if ghost_room != _current_room_idx:
		_set_ghost_visible(false)
		return

	var gx := float(cur[2])
	var gy := float(cur[3])
	var gflip := int(cur[4]) == 1
	if _playback_idx + 1 < best_frames.size():
		var nxt: Array = best_frames[_playback_idx + 1]
		if int(nxt[1]) == _current_room_idx:
			var t0 := float(cur[0])
			var t1 := float(nxt[0])
			if t1 > t0:
				var alpha := clampf((elapsed - t0) / (t1 - t0), 0.0, 1.0)
				gx = lerpf(gx, float(nxt[2]), alpha)
				gy = lerpf(gy, float(nxt[3]), alpha)

	global_position = Vector2(gx, gy)
	if is_instance_valid(_ghost_sprite):
		_ghost_sprite.flip_h = gflip
	_set_ghost_visible(true)

func _compute_live_delta(elapsed: float) -> float:
	var room_key := str(_current_room_idx)
	if best_room_splits.has(room_key) and _current_room_splits.has(room_key):
		var entry_delta := float(_current_room_splits[room_key]) - float(best_room_splits[room_key])
		var next_key := str(_current_room_idx + 1)
		var best_exit := float(best_room_splits[next_key]) if best_room_splits.has(next_key) else best_time
		var best_enter := float(best_room_splits[room_key])
		var cur_enter := float(_current_room_splits[room_key])
		var room_elapsed := maxf(0.0, elapsed - cur_enter)
		var best_room_dur := maxf(0.1, best_exit - best_enter)
		if room_elapsed > best_room_dur:
			return entry_delta + (room_elapsed - best_room_dur)
		return entry_delta
	return elapsed - best_time

func get_live_split_text(elapsed: float) -> String:
	if not _active:
		return ""
	if best_time <= 0.0:
		return "⏱ %.1fs (首录幽灵)" % elapsed
	var delta_val := _compute_live_delta(elapsed)
	var sign_str := "+" if delta_val >= 0.0 else ""
	return "⏱ %.1fs | 幽灵 %s%.1fs" % [elapsed, sign_str, delta_val]

func get_live_split_color(elapsed: float) -> Color:
	if best_time <= 0.0:
		return Color(0.86, 0.88, 0.94)
	var delta_val := _compute_live_delta(elapsed)
	return Color(0.42, 0.98, 0.62) if delta_val <= 0.0 else Color(1.0, 0.44, 0.48)

func finish_run(victory: bool, elapsed: float) -> Dictionary:
	var prev_best := best_time
	var is_pb := false
	var delta_val := 0.0
	if _active and victory and elapsed > 0.5:
		if best_time <= 0.0 or elapsed < best_time:
			is_pb = true
			delta_val = (elapsed - prev_best) if prev_best > 0.0 else 0.0
			best_time = snappedf(elapsed, 0.01)
			best_frames = _recording.duplicate(true)
			best_room_splits = _current_room_splits.duplicate(true)
			_save_best()
		else:
			delta_val = elapsed - best_time
	_active = false
	_set_ghost_visible(false)
	return {"has_best": prev_best > 0.0, "is_pb": is_pb, "delta": delta_val, "best_time": best_time}

func _save_best() -> void:
	var payload := {
		"best_time": best_time,
		"room_splits": best_room_splits,
		"frames": best_frames
	}
	SaveManager.write_text_safe(JSON.stringify(payload), GHOST_SAVE_PATH, GHOST_SAVE_PATH + ".tmp", GHOST_SAVE_BAK)

func _set_ghost_visible(vis: bool) -> void:
	if is_instance_valid(_ghost_sprite):
		_ghost_sprite.visible = vis
	if is_instance_valid(_ghost_tag):
		_ghost_tag.visible = vis
