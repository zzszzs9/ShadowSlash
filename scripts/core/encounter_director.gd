class_name EncounterDirector
extends RefCounted
## 房间池与预算刷怪生成器：为普通战斗房按确定性种子（RunRng.map()）动态抽取地形布局与敌群组合。
## 保护红线：绝不改动第 1 殿（木桩教学房）、所有 Boss 房、记忆裂隙与魂火宝库的手工编排。

const ACT_LAYOUT_POOLS := {
	1: ["classic", "scrolling_gauntlet", "crumbling_bridge"],
	2: ["scrolling_gauntlet", "mirror_hall", "crumbling_bridge", "scrolling_cathedral"],
	3: ["scrolling_cathedral", "mirror_hall", "scrolling_gauntlet"],
}

# 敌人单位目录：cost 为预算消耗，air 决定刷怪高度，min_act 决定最早登场幕数
const ENEMY_CATALOG := [
	{"type": "skeleton", "cost": 2, "air": false, "min_act": 1, "max_act": 3},
	{"type": "archer", "cost": 3, "air": false, "min_act": 1, "max_act": 3},
	{"type": "eyeball", "cost": 3, "air": true, "min_act": 1, "max_act": 3},
	{"type": "shield_knight", "cost": 4, "air": false, "min_act": 1, "max_act": 3},
	{"type": "wraith", "cost": 4, "air": true, "min_act": 2, "max_act": 3},
	{"type": "shadow_hound", "cost": 4, "air": false, "min_act": 2, "max_act": 3},
	{"type": "runemancer", "cost": 5, "air": false, "min_act": 2, "max_act": 3},
	{"type": "blood_cantor", "cost": 5, "air": true, "min_act": 3, "max_act": 3},
]

static func _get_act_pool(act_num: int, ground_only: bool = false) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for item in ENEMY_CATALOG:
		var min_a: int = int(item["min_act"])
		var max_a: int = int(item["max_act"])
		if act_num < min_a or act_num > max_a:
			continue
		if ground_only and bool(item["air"]):
			continue
		pool.append(item)
	return pool

static func _pick_spawn_pos(layout_id: String, is_air: bool, slot_idx: int, total_slots: int, rng: RandomNumberGenerator) -> Vector2:
	var is_scrolling: bool = layout_id in ["scrolling_gauntlet", "scrolling_cathedral"]
	var min_x: float = 340.0 if is_scrolling else 270.0
	var max_x: float = 1120.0 if is_scrolling else 570.0
	var frac: float = (float(slot_idx) + 0.5) / maxf(1.0, float(total_slots))
	var x: float = lerpf(min_x, max_x, frac) + rng.randf_range(-28.0, 28.0)
	x = clampf(x, min_x, max_x)
	if layout_id == "crumbling_bridge" and not is_air and x > 205.0 and x < 435.0:
		x = 525.0 + rng.randf_range(-32.0, 32.0)
	var y: float = rng.randf_range(134.0, 178.0) if is_air else 280.0
	return Vector2(x, y)

static func _spend_wave_budget(
	budget: int,
	act_num: int,
	layout_id: String,
	max_units: int,
	max_elites: int,
	elite_chance: float,
	require_ground: bool,
	rng: RandomNumberGenerator
) -> Array:
	var spawns: Array = []
	var rem: int = maxi(2, budget)
	var elites_used: int = 0
	var all_pool: Array[Dictionary] = _get_act_pool(act_num, false)
	var ground_pool: Array[Dictionary] = _get_act_pool(act_num, true)
	if all_pool.is_empty():
		return spawns

	# 保证每波至少有 1 名地面近战/远程单位，防止全空战拖节奏
	if require_ground and not ground_pool.is_empty():
		var g_idx: int = RunRng.pick_index(rng, ground_pool.size())
		var g_pick: Dictionary = ground_pool[g_idx]
		var g_cost: int = int(g_pick["cost"])
		spawns.append({"type": String(g_pick["type"]), "air": false, "elite": false})
		rem = maxi(0, rem - g_cost)

	var safety: int = 0
	while rem >= 2 and spawns.size() < max_units and safety < 24:
		safety += 1
		var affordable: Array[Dictionary] = []
		for item in all_pool:
			if int(item["cost"]) <= rem:
				affordable.append(item)
		if affordable.is_empty():
			break
		var pick: Dictionary = affordable[RunRng.pick_index(rng, affordable.size())]
		var cost: int = int(pick["cost"])
		var make_elite: bool = false
		var elite_extra: int = maxi(2, int(ceil(float(cost) * 0.65)))
		if elites_used < max_elites and rem >= cost + elite_extra and rng.randf() < elite_chance:
			make_elite = true
			cost += elite_extra
			elites_used += 1
		spawns.append({"type": String(pick["type"]), "air": bool(pick["air"]), "elite": make_elite})
		rem -= cost

	var result: Array = []
	var total: int = spawns.size()
	for i in range(total):
		var s: Dictionary = spawns[i]
		var pos: Vector2 = _pick_spawn_pos(layout_id, bool(s["air"]), i, total, rng)
		result.append({
			"type": String(s["type"]),
			"x": pos.x,
			"y": pos.y,
			"elite": bool(s["elite"]),
		})
	return result

static func compose_room_encounter(
	base_room: Dictionary,
	idx: int,
	act_num: int,
	active_route_mod: String,
	endless_loop: int,
	heat_level: int,
	prev_layout_id: String = ""
) -> Dictionary:
	# 保留教学房（idx == 0）、所有 Boss 房、记忆裂隙与魂火宝库的手工编排
	if idx <= 0 or bool(base_room.get("is_boss", false)) or active_route_mod in ["memory_rift", "soul_vault"]:
		return base_room

	var rng: RandomNumberGenerator = RunRng.map()
	var pool: Array = ACT_LAYOUT_POOLS.get(act_num, ["classic", "scrolling_gauntlet"])
	var candidates: Array[String] = []
	for lid in pool:
		var s_lid: String = String(lid)
		if s_lid != prev_layout_id or pool.size() <= 1:
			candidates.append(s_lid)
	var chosen_layout: String = candidates[RunRng.pick_index(rng, candidates.size())] if not candidates.is_empty() else String(base_room.get("layout", "classic"))

	var total_budget: int = 6 + idx * 2 + (act_num - 1) * 2 + maxi(0, endless_loop - 1) * 3 + mini(heat_level, 8)
	var has_wave2: bool = (idx >= 2) or (endless_loop > 1)
	var w1_budget: int = int(round(float(total_budget) * (0.65 if has_wave2 else 1.0)))
	var w2_budget: int = maxi(0, total_budget - w1_budget)
	var elite_chance: float = clampf(0.14 + float(act_num - 1) * 0.12 + float(maxi(0, endless_loop - 1)) * 0.10, 0.14, 0.55)
	var max_elites: int = 1 if act_num == 1 and endless_loop == 1 else 2

	var wave1: Array = _spend_wave_budget(w1_budget, act_num, chosen_layout, 5, max_elites, elite_chance, true, rng)
	var wave2: Array = []
	if has_wave2 and w2_budget >= 4:
		wave2 = _spend_wave_budget(w2_budget, act_num, chosen_layout, 3, 1, elite_chance, false, rng)

	var out: Dictionary = base_room.duplicate(true)
	out["layout"] = chosen_layout
	out["spawns"] = wave1
	if not wave2.is_empty():
		out["spawns_wave2"] = wave2
	else:
		out.erase("spawns_wave2")
	var base_hint: String = String(base_room.get("hint", ""))
	var wave_tag: String = "双波 %d+%d 敌" % [wave1.size(), wave2.size()] if not wave2.is_empty() else "%d 敌" % wave1.size()
	out["hint"] = ("%s · %s" % [base_hint, wave_tag]) if not base_hint.is_empty() else ("动态房池 · " + wave_tag)
	return out
