extends Node
## 无头冒烟测试：用真实引擎驱动开局、通关、Boss、各弹窗、结算与确定性种子复现，暴露运行期脚本错误。
## 运行：godot --headless --path . --fixed-fps 60 res://tools/smoke_test.tscn
## 然后使用 bash tools/ci_check_logs.sh import.log smoke.log 校验输出。

const MAIN_SCENE := "res://scenes/main.tscn"
var main: Node = null
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 20261211
	await _run_all()
	print("[SMOKE] ALL DONE")
	get_tree().quit(0)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _fresh_main() -> void:
	if is_instance_valid(main):
		main.queue_free()
		await _frames(3)
	get_tree().paused = false
	Engine.time_scale = 1.0
	main = load(MAIN_SCENE).instantiate()
	add_child(main)
	await _frames(8)

func _verify_run_rng_determinism() -> void:
	RunRng.seed_run(133742)
	var seq_a: Array[int] = [RunRng.loot().randi(), RunRng.map().randi(), RunRng.combat().randi()]
	for i in 12:
		RunRng.fx().randf()
	var next_a: int = RunRng.loot().randi()
	RunRng.seed_run(133742)
	var seq_b: Array[int] = [RunRng.loot().randi(), RunRng.map().randi(), RunRng.combat().randi()]
	var next_b: int = RunRng.loot().randi()
	if seq_a != seq_b or next_a != next_b:
		push_error("[SMOKE] RunRng determinism check failed!")
	else:
		print("[SMOKE] RunRng determinism OK")

func _verify_route_resolver() -> void:
	var px: Dictionary = RouteResolver.compute_portal_x_positions("crumbling_bridge", 640.0, true, 320.0)
	var specs: Array[Dictionary] = RouteResolver.build_portal_specs(1, {"act": 1, "is_boss": false}, {}, 0, false, false, px)
	var has_rift: bool = false
	for s in specs:
		if String(s.get("route", "")) == "memory_rift":
			has_rift = true
	if specs.size() < 2 or not has_rift:
		push_error("[SMOKE] RouteResolver portal specs check failed!")
	else:
		print("[SMOKE] RouteResolver pure-logic OK (%d portals)" % specs.size())

func _verify_encounter_director() -> void:
	var sample_room: Dictionary = {"name": "测试殿", "act": 2, "is_boss": false, "layout": "classic", "hint": "测试", "spawns": []}
	RunRng.seed_run(998877)
	var r1: Dictionary = EncounterDirector.compose_room_encounter(sample_room, 5, 2, "normal", 1, 2, "classic")
	RunRng.seed_run(998877)
	var r2: Dictionary = EncounterDirector.compose_room_encounter(sample_room, 5, 2, "normal", 1, 2, "classic")
	var s1: Array = r1.get("spawns", [])
	var s2: Array = r2.get("spawns", [])
	if String(r1.get("layout", "")) != String(r2.get("layout", "")) or s1.size() != s2.size() or s1.size() < 2:
		push_error("[SMOKE] EncounterDirector determinism/budget check failed!")
	else:
		print("[SMOKE] EncounterDirector OK (layout=%s, wave1=%d)" % [String(r1["layout"]), s1.size()])

func _verify_i18n_pipeline() -> void:
	var prev_lang: String = SettingsManager.language
	SettingsManager.language = "en"
	TranslationServer.set_locale("en")
	var en_txt: String = LocData.t("start_run")
	SettingsManager.language = "zh"
	TranslationServer.set_locale("zh")
	var zh_txt: String = LocData.t("start_run")
	SettingsManager.language = prev_lang
	TranslationServer.set_locale(prev_lang)
	if en_txt == zh_txt or en_txt.is_empty() or zh_txt.is_empty():
		push_error("[SMOKE] i18n TranslationServer / LocData check failed!")
	else:
		print("[SMOKE] i18n pipeline OK (zh=%s | en=%s)" % [zh_txt, en_txt])

func _mash(n: int) -> void:
	var acts: Array[String] = ["attack", "jump", "dash", "skill_1", "skill_2", "move_left", "move_right", "switch_weapon", "blood_pact", "chalice"]
	for i in n:
		var ph: int = i % 60
		Input.action_release("move_left")
		Input.action_release("move_right")
		if ph < 30:
			Input.action_press("move_right")
		else:
			Input.action_press("move_left")
		if i % 4 == 0:
			Input.action_press("attack")
		else:
			Input.action_release("attack")
		if ph == 10 or ph == 40:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		if ph == 24:
			Input.action_press("dash")
		else:
			Input.action_release("dash")
		if ph == 33:
			Input.action_press("skill_2")
		else:
			Input.action_release("skill_2")
		if ph == 45:
			Input.action_press("skill_1")
		else:
			Input.action_release("skill_1")
		if ph == 52:
			Input.action_press("switch_weapon")
		else:
			Input.action_release("switch_weapon")
		if ph == 55:
			Input.action_press("blood_pact")
		else:
			Input.action_release("blood_pact")
		if ph == 57:
			Input.action_press("chalice")
		else:
			Input.action_release("chalice")
		if is_instance_valid(main) and is_instance_valid(main.player) and i % 20 == 0:
			main.player.hp = main.player.max_hp
		await get_tree().process_frame
	for a in acts:
		Input.action_release(a)

func _resolve_modals() -> void:
	if not is_instance_valid(main):
		return
	if is_instance_valid(main._boon_modal) and main._boon_modal.visible:
		main._boon_input_guard = 0.0
		main._select_boon(0)
		await _frames(6)
	if is_instance_valid(main._relic_modal) and main._relic_modal.visible:
		main._relic_input_guard = 0.0
		if main._relic_choices.size() > 0:
			main._pick_relic(String(main._relic_choices[0]["id"]))
		await _frames(6)
	if is_instance_valid(main._pawnshop_modal) and main._pawnshop_modal.visible:
		main._close_pawnshop(false, false)
		await _frames(6)
	if is_instance_valid(main._forge_modal) and main._forge_modal.visible:
		main._close_forge(false)
		await _frames(6)

func _clear_enemies() -> void:
	for e in main.enemy_container.get_children():
		if is_instance_valid(e):
			e.queue_free()
	await _frames(4)

func _play_campaign(run_idx: int) -> void:
	print("[SMOKE] === 战役流程 run %d ===" % run_idx)
	await _fresh_main()
	main._begin_run(true)
	await _frames(10)
	var seen_rooms: Dictionary = {}
	for step in 70:
		if not is_instance_valid(main):
			break
		if is_instance_valid(main._end_modal):
			print("[SMOKE] 结算弹窗出现，step=%d room=%d" % [step, main._current_room])
			break
		var rname: String = ""
		if main._current_room < main.ROOMS.size():
			rname = String(main.ROOMS[main._current_room].get("name", "?"))
		if not seen_rooms.has(main._current_room):
			seen_rooms[main._current_room] = true
			print("[SMOKE] step %d -> room %d %s (safe=%s)" % [step, main._current_room, rname, str(CombatJuice.in_safe_room)])
		await _mash(90 + rng.randi() % 60)
		await _clear_enemies()
		await _frames(30)
		await _clear_enemies()
		await _frames(40)
		await _resolve_modals()
		await _frames(10)
		if is_instance_valid(main._end_modal):
			continue
		if main._portal_choices.size() > 0:
			var pick: Dictionary = main._portal_choices[rng.randi() % main._portal_choices.size()]
			print("[SMOKE]   portal -> %s" % String(pick.get("route", "?")))
			main._enter_next_room(String(pick["route"]))
			await _frames(20)
			await _resolve_modals()
		else:
			print("[SMOKE]   无传送门（可能是 Boss/第四幕/等待）")
	print("[SMOKE] 战役 run %d 结束，到达房间 %d，共见过 %d 个房间" % [run_idx, main._current_room, seen_rooms.size()])

func _try(label: String, f: Callable, wait_frames: int = 30) -> void:
	print("[SMOKE] --- %s ---" % label)
	f.call()
	await _frames(wait_frames)

func _modals_from_title() -> void:
	await _fresh_main()
	await _try("altar", func(): main._open_altar_modal())
	await _try("mastery", func(): main._open_mastery_modal(""))
	await _try("settings(title)", func(): main._open_settings_modal("title", true))
	await _try("rebind", func(): main._open_rebind_modal("title"))
	await _try("codex", func(): main._open_codex_modal())
	await _try("history", func(): main._open_history_modal())
	await _try("heat", func(): main._open_heat_modal())

func _special_modes() -> void:
	await _fresh_main()
	await _try("dojo", func(): main._begin_dojo_mode(), 20)
	await _mash(120)
	await _fresh_main()
	await _try("boss rush", func(): main._begin_boss_rush(), 20)
	for s in 4:
		await _mash(100)
		await _clear_enemies()
		await _frames(40)
		await _resolve_modals()
		if main._portal_choices.size() > 0:
			main._enter_next_room(String(main._portal_choices[0]["route"]))
			await _frames(20)
	await _fresh_main()
	main._begin_run(true)
	await _frames(10)
	await _try("secret act4", func(): main._start_secret_act4(), 20)
	await _mash(200)

func _end_screens() -> void:
	await _fresh_main()
	main._begin_run(true)
	await _frames(10)
	await _try("end modal victory", func(): main._show_end_modal(true), 30)
	await _fresh_main()
	main._begin_run(true)
	await _frames(10)
	await _mash(40)
	await _try("player death -> end modal", func():
		main.player.hp = 0
		main._on_player_died()
	, 40)
	await _try("pause toggle", func(): main._toggle_pause(), 20)

func _run_all() -> void:
	_verify_run_rng_determinism()
	_verify_route_resolver()
	_verify_encounter_director()
	_verify_i18n_pipeline()
	await _modals_from_title()
	for i in 2:
		await _play_campaign(i)
	await _special_modes()
	await _end_screens()
