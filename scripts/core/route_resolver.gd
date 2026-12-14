class_name RouteResolver
extends RefCounted
## 路线与传送门决策模块：负责房间通关后的分支传送门坐标计算、路线列表生成、
## 传送门情报标题解析与进入下一房间的路线效果结算（从 main.gd 抽离，便于单测与后续房间池扩展）。

static func compute_portal_x_positions(layout_id: String, arena_right_x: float, has_player: bool, player_x: float) -> Dictionary:
	var px_left: float = 190.0
	var px_mid: float = 365.0
	var px_right: float = 540.0
	if layout_id == "crumbling_bridge":
		px_left = 112.0
		px_mid = 500.0
		px_right = 584.0
	elif arena_right_x > 660.0 and has_player:
		px_mid = clampf(player_x, 340.0, arena_right_x - 200.0)
		if layout_id == "scrolling_cathedral" and px_mid >= 320.0 and px_mid <= 580.0:
			px_mid = 740.0
		px_left = px_mid - 140.0
		px_right = px_mid + 140.0
	return {"left": px_left, "mid": px_mid, "right": px_right}

static func build_portal_specs(
	current_room: int,
	next_room: Dictionary,
	shard_collected_acts: Dictionary,
	memory_shards: int,
	pawnshop_heist_used: bool,
	in_dojo_mode: bool,
	px: Dictionary
) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	var next_is_boss: bool = bool(next_room.get("is_boss", false))
	var next_act: int = int(next_room.get("act", 1))
	var px_left: float = float(px.get("left", 190.0))
	var px_mid: float = float(px.get("mid", 365.0))
	var px_right: float = float(px.get("right", 540.0))

	if next_is_boss:
		if SettingsManager.has_heat_pact("no_sanctuary"):
			specs.append({
				"x": px_mid,
				"route": "no_sanctuary_boss",
				"title": "【金门】孤勇血战",
				"sub": "绝迹神殿生效 · 无补给直面Boss+30魂",
				"tint": Color(1.0, 0.84, 0.30),
			})
		else:
			var sanc_desc: String = "恢复护命魂珠+满魂焰" if (SettingsManager.challenge_trial == "one_hp_asura" and not in_dojo_mode) else "回复40%血 稳妥战Boss"
			specs.append({
				"x": px_mid,
				"route": "sanctuary",
				"title": "【蓝门】静谧神殿",
				"sub": sanc_desc,
				"tint": Color(0.42, 0.92, 1.0),
			})
		specs.append({
			"x": px_right,
			"route": "blood_trial",
			"title": "【红门】血祭试炼",
			"sub": "25%血转虚血 +1魂印满魂焰",
			"tint": Color(1.0, 0.36, 0.48),
		})
	else:
		if current_room in [0, 4, 8]:
			specs.append({
				"x": px_mid,
				"route": "soul_vault",
				"title": "【金门】魂火宝库",
				"sub": "双波金库房 · +30额外灵魂",
				"tint": Color(1.0, 0.84, 0.30),
			})
		else:
			specs.append({
				"x": px_mid,
				"route": "normal",
				"title": "【蓝门】稳健秘径",
				"sub": "常规战局 · 1次魂印",
				"tint": Color(0.42, 0.92, 1.0),
			})
		specs.append({
			"x": px_right,
			"route": "blood_surge",
			"title": "【红门】血契狂潮",
			"sub": "双波精英 · 双倍魂印+20魂",
			"tint": Color(1.0, 0.36, 0.48),
		})

	# 每幕 Boss 前若尚未收集该幕记忆残片，保底提供一次青门【记忆裂隙】
	if not next_is_boss and not shard_collected_acts.has(next_act) and current_room in [1, 5, 9]:
		specs.append({
			"x": px_left,
			"route": "memory_rift",
			"title": "【青门】记忆裂隙",
			"sub": "夺取记忆残片 (%d/3)" % memory_shards,
			"tint": Color(0.32, 0.96, 0.86),
		})
	elif current_room in [3, 7]:
		specs.append({
			"x": px_left,
			"route": "soul_forge",
			"title": "【橙门】北极铁匠铺",
			"sub": "重铸圣诞神兵词缀或熔铸双神魂印",
			"tint": Color(1.0, 0.62, 0.22),
		})
	elif current_room in [2, 6, 10] and not pawnshop_heist_used:
		specs.append({
			"x": px_left,
			"route": "pawnshop",
			"title": "【紫门】好坏孩子当铺",
			"sub": "典当体温/灵魂换取圣诞魔君神契",
			"tint": Color(0.82, 0.36, 1.0),
		})
	elif not next_is_boss and current_room in [4, 8]:
		specs.append({
			"x": px_left,
			"route": "mirror_gambit",
			"title": "【裂隙紫门】镜渊赌约",
			"sub": "强敌裂隙不掉评 · 通关赠遗物+50魂",
			"tint": Color(0.76, 0.44, 1.0),
		})
	elif not next_is_boss:
		specs.append({
			"x": px_left,
			"route": "void_altar",
			"title": "【银门】虚空祭坛",
			"sub": "献祭15%血 · 赠遗物+满魂焰(敌+15%血)",
			"tint": Color(0.82, 0.88, 1.0),
		})
	return specs

static func resolve_portal_next_name(p_route: String, in_boss_rush: bool, in_secret_act4: bool, current_room: int, rooms: Array) -> String:
	if p_route == "soul_forge":
		return " → 北极铁匠铺"
	if p_route == "pawnshop":
		return " → 好坏孩子当铺"
	if p_route == "secret_act4_rift":
		return " → " + String(ChapterData.SECRET_ACT4_ROOM.get("name", "隐藏第四幕"))
	if p_route in ["forge_talk", "pawnshop_talk", "finish_act3"]:
		return ""
	if not in_boss_rush and not in_secret_act4 and current_room + 1 < rooms.size():
		var nr: Dictionary = rooms[current_room + 1]
		var nr_act: int = int(nr.get("act", 1))
		var nr_boss: bool = bool(nr.get("is_boss", false))
		if not nr_boss and p_route == "memory_rift" and ChapterData.MEMORY_RIFT_ROOMS.has(nr_act):
			return " → " + String(ChapterData.MEMORY_RIFT_ROOMS[nr_act].get("name", ""))
		if not nr_boss and p_route == "soul_vault" and ChapterData.SOUL_VAULT_ROOMS.has(nr_act):
			return " → " + String(ChapterData.SOUL_VAULT_ROOMS[nr_act].get("name", ""))
		return " → " + String(nr.get("name", ""))
	return ""

static func enter_next_room(m: Node, route_id: String) -> void:
	var p: Player = m.player
	if not is_instance_valid(p) or p.hp <= 0 or is_instance_valid(m._end_modal) or bool(m._reloading_scene):
		return
	var fx_layer: Node2D = m.effects_layer
	if route_id == "forge_talk":
		if not bool(m._forge_used):
			m._show_forge_modal()
		else:
			CombatJuice.spawn_callout(p.global_position + Vector2(0, -24), "本次锻造已完成，请从右侧传送门启程！", Color(1.0, 0.68, 0.28), fx_layer)
		return
	if route_id == "pawnshop_talk":
		if not bool(m._pawnshop_traded):
			m._show_pawnshop_modal()
		else:
			CombatJuice.spawn_callout(p.global_position + Vector2(0, -24), "本次契约已签，请从右侧传送门启程！", Color(0.85, 0.52, 1.0), fx_layer)
		return
	m._clear_portals()
	if route_id == "finish_act3":
		m._show_end_modal(true)
		return
	if route_id == "boss_rush_next":
		m._start_boss_rush_stage(int(m._boss_rush_idx) + 1)
		return
	if route_id == "secret_act4_rift":
		m._start_secret_act4()
		return
	m._next_route_mod = route_id
	var next_idx: int = int(m._current_room) + 1
	var in_dojo: bool = bool(m._in_dojo_mode)
	if route_id == "no_sanctuary_boss":
		CombatJuice.bonus_souls += 30
		CombatJuice.play_sfx("boon_chime", 0.05, -2.0)
		m._start_room(next_idx)
		CombatJuice.spawn_callout(p.global_position + Vector2(-48.0, -34.0), "✦ 绝迹神殿 · 孤勇直面 Boss！+30 额外灵魂", Color(1.0, 0.86, 0.32), fx_layer)
	elif route_id == "sanctuary":
		if SettingsManager.challenge_trial == "one_hp_asura" and not in_dojo:
			p.soul_aegis_charges = maxi(p.soul_aegis_charges, 1)
			p.soul_flame = 100.0
			p._flame_decay_delay = 3.5
			p._emit_stats()
			CombatJuice.spawn_callout(p.global_position, "神殿赐福：护命魂珠恢复 · 满魂焰", Color(0.42, 0.96, 0.85), fx_layer)
		else:
			var heal_amt: int = int(round(float(p.max_hp) * 0.40))
			p.heal(heal_amt)
			CombatJuice.spawn_callout(p.global_position, "神殿治愈 +%d HP" % heal_amt, Color(0.42, 0.96, 0.65), fx_layer)
		m._start_room(next_idx)
	elif route_id == "blood_trial":
		if SettingsManager.challenge_trial == "one_hp_asura" and not in_dojo:
			p.soul_aegis_charges = 0
			p._blood_debt = maxi(p._blood_debt, 30)
			p._pact_active_timer = maxf(p._pact_active_timer, 12.0)
			CombatJuice.spawn_callout(p.global_position + Vector2(-42, -34), "血门试炼：护命魂珠归零 · 背负 30 血债！", Color(1.0, 0.26, 0.38), fx_layer)
		elif SettingsManager.challenge_trial == "iron_discipline" and not in_dojo:
			var sac_iron: int = maxi(1, int(round(float(p.hp) * 0.15)))
			p.hp = maxi(1, p.hp - sac_iron)
		else:
			var sacrifice: int = maxi(1, int(round(float(p.hp) * 0.25)))
			if p.hp - sacrifice < 1:
				sacrifice = maxi(0, p.hp - 1)
			p.hp -= sacrifice
			p.rally_hp = minf(float(p.max_hp - p.hp), p.rally_hp + float(sacrifice))
			p._rally_hold_timer = 4.5
		p.soul_flame = 100.0
		p._flame_decay_delay = 3.5
		p._emit_stats()
		m._start_room(next_idx)
		m._pending_boon_picks = 1
		m._show_boon_modal()
	elif route_id == "void_altar":
		CombatJuice.unlock_achievement("void_gambler")
		CombatJuice.bonus_souls += 35
		m._next_void_altar_asura_boost = false
		if SettingsManager.challenge_trial == "one_hp_asura" and not in_dojo:
			if p.soul_aegis_charges > 0:
				p.soul_aegis_charges -= 1
			else:
				m._next_void_altar_asura_boost = true
		else:
			var sac: int = maxi(1, int(round(float(p.hp) * 0.15)))
			p.hp = maxi(1, p.hp - sac)
		p.soul_flame = 100.0
		p._flame_decay_delay = 3.5
		var active_t: String = "" if in_dojo else SettingsManager.challenge_trial
		var r_picks: Array = RelicData.pick_three(p.relics, active_t)
		var altar_msg: String = ""
		if r_picks.size() > 0:
			var r_gain: Dictionary = r_picks[0]
			p.grant_relic(String(r_gain["id"]))
			altar_msg = "✦ 虚空祭坛赐予遗物【%s】+35魂！" % String(r_gain["name"])
		else:
			m._pending_boon_picks = int(m._pending_boon_picks) + 1
			altar_msg = "✦ 虚空祭坛赐福：额外魂印 +35魂！"
		p._emit_stats()
		CombatJuice.play_sfx("boon_chime", 0.04, -1.5)
		m._start_room(next_idx)
		CombatJuice.spawn_callout(p.global_position + Vector2(-52.0, -34.0), altar_msg, Color(0.84, 0.90, 1.0), fx_layer)
		if r_picks.is_empty():
			m._show_boon_modal()
	elif route_id == "soul_forge":
		CombatJuice.in_safe_room = true
		m._enter_forge_room()
	elif route_id == "forge_leave":
		m._in_forge_room = false
		CombatJuice.in_safe_room = false
		m._start_room(next_idx)
	elif route_id == "pawnshop":
		CombatJuice.in_safe_room = true
		m._enter_pawnshop_room()
	elif route_id == "pawnshop_leave":
		m._in_pawnshop_room = false
		CombatJuice.in_safe_room = false
		m._start_room(next_idx)
	else:
		m._start_room(next_idx)
