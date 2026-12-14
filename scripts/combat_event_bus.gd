extends Node

# Central Combat Event Bus & Data-Driven Boon Resolver
# Eliminates scattered `boons.has(...)` checks across player, projectiles, and Bosses.

signal attack_landed(player: Node, target: Node, damage: int, is_crit: bool, is_air: bool)
signal enemy_executed(player: Node, target: Node, pos: Vector2)
signal projectile_parried(player: Node, proj: Node)
signal blood_pact_activated(player: Node, blood_debt: int)
signal blood_debt_cleared(player: Node)
signal weapon_switched(player: Node, weapon_id: String)
signal boss_posture_broken(boss: Node, pos: Vector2)
signal melee_clashed(player: Node, target: Node, pos: Vector2)
signal boss_phase2_entered(boss_title: String, quote: String, accent_color: Color)

const HOOK_TO_BOON := {
	"dash_mark": "dash_mark",
	"crescent_finisher": "crescent_combo",
	"blade_parry_counter": "blade_parry",
	"crimson_judgement": "duo_crimson_judgement",
	"blood_frenzy": "blood_frenzy",
	"sky_reaper": "sky_reaper",
	"blood_legion": "duo_blood_legion",
	"chain_execute": "chain_execute",
	"reaper_tempest": "duo_reaper_tempest",
	"undying_soul": "undying_soul",
	"weapon_resonance": "weapon_resonance",
	"pact_echo": "pact_echo",
	"pact_overflow": "pact_overflow",
	"tether_echo": "tether_echo",
	"void_tether": "duo_void_tether",
	"clash_master": "clash_master",
	"switch_overdrive": "switch_overdrive",
	"debt_blades": "debt_blades",
	"shatter_execute": "shatter_execute",
	"blade_dancer": "duo_blade_dancer",
	"asura_clash": "duo_asura_clash",
	"inferno_alchemy": "duo_inferno_alchemy",
	"crimson_web": "duo_crimson_web",
	"absolution_cleave": "duo_absolution_cleave",
	"xmas_frost_echo": "xmas_frost_echo",
	"xmas_krampus_lash": "xmas_krampus_lash",
	"xmas_mistletoe_pact": "xmas_mistletoe_pact",
	"xmas_midnight_gift": "duo_xmas_midnight_gift",
	"immortal_eclipse": "duo_immortal_eclipse",
	"abyss_overflow": "duo_abyss_overflow",
	"phantom_razor": "duo_phantom_razor",
	"domino_judgement": "duo_domino_judgement",
}

func get_active_boons(player_node: Node = null) -> Dictionary:
	var p := player_node
	if not is_instance_valid(p):
		p = get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and p.get("boons") is Dictionary:
		return p.get("boons") as Dictionary
	return {}

func has_boon(boon_id: String, player_node: Node = null) -> bool:
	return get_active_boons(player_node).has(boon_id)

func can_trigger(hook_name: String, player_node: Node = null) -> bool:
	var boon_id: String = String(HOOK_TO_BOON.get(hook_name, hook_name))
	return has_boon(boon_id, player_node)

func get_posture_mult(player_node: Node = null) -> float:
	var mult := 1.60 if has_boon("posture_breaker", player_node) else 1.0
	var p := player_node if is_instance_valid(player_node) else get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and p.has_method("is_blood_overdrive") and bool(p.is_blood_overdrive()):
		mult *= 1.35
	if has_boon("duo_crimson_sovereign", p) and is_instance_valid(p) and p.has_method("get_devour_fury_remaining") and float(p.get_devour_fury_remaining()) > 0.0:
		mult *= 1.30
	if is_instance_valid(p) and p.has_method("has_relic"):
		if bool(p.has_relic("night_signet")):
			mult *= 1.22
		if bool(p.has_relic("scales_of_guilt")) and ("rally_hp" in p):
			var rally_steps := floorf(float(p.get("rally_hp")) / 10.0)
			mult *= (1.0 + minf(0.40, rally_steps * 0.02))
	if is_instance_valid(p) and p.has_method("get_obsidian_fang_remaining") and float(p.get_obsidian_fang_remaining()) > 0.0:
		mult *= 1.20
	if CombatJuice.has_endless_affix("shatter_resonance"):
		mult *= 1.25
	return mult if mult <= 2.60 else minf(3.80, 2.60 + (mult - 2.60) * 0.40)

func count_duo_boons(player_node: Node = null) -> int:
	var p := player_node if is_instance_valid(player_node) else get_tree().get_first_node_in_group("player")
	if not is_instance_valid(p) or not ("boons" in p):
		return 0
	var b_dict: Dictionary = p.get("boons")
	var cnt := 0
	for k in b_dict.keys():
		if String(k).begins_with("duo_"):
			cnt += 1
	return cnt

func on_hazard_triggered(pos: Vector2, effects: Node, from_gift: bool = false) -> void:
	CombatJuice.add_style_points("hazard", 24.0)
	var p := get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and p.has_method("on_hazard_triggered_relic"):
		p.on_hazard_triggered_relic()
	if not from_gift and is_instance_valid(p) and has_boon("duo_xmas_midnight_gift", p) and p.has_method("trigger_xmas_midnight_gift"):
		p.trigger_xmas_midnight_gift(pos)
	if not is_instance_valid(p) or not has_boon("hazard_alchemist", p):
		return
	var dmg_mult := float(p._get_damage_mult()) if p.has_method("_get_damage_mult") else 1.0
	var wave_dmg := int(round(48.0 * dmg_mult))
	if p.has_method("_gain_soul_flame"):
		p._gain_soul_flame(25.0)
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(pos, 10.0, 96.0, Color(0.76, 0.36, 1.0, 0.94), 0.28, effects, 4.2, 1.0)
		CombatJuice.spawn_callout(pos + Vector2(0.0, -30.0), "机关鬼才余波! +25魂焰", Color(0.84, 0.56, 1.0), effects)
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and (node as Node2D).global_position.distance_to(pos) <= 96.0:
			var push_x := 1.0 if (node as Node2D).global_position.x >= pos.x else -1.0
			if node.has_method("take_damage"):
				node.take_damage(wave_dmg, Vector2(push_x * 165.0, -120.0), true)
			if is_instance_valid(node) and not (bool(node.get("_is_dead")) if ("_is_dead" in node) else false) and node.has_method("take_posture_damage"):
				node.take_posture_damage(22.0 * get_posture_mult(p))
	if has_boon("duo_inferno_alchemy", p) and p.has_method("trigger_inferno_debt_nova"):
		p.trigger_inferno_debt_nova(pos)

func get_boss_phase_execute_pct(default_pct: float = 0.18, player_node: Node = null) -> float:
	var base := 0.28 if SettingsManager.has_heat_pact("boss_enrage") else default_pct
	return base + (0.06 if has_boon("posture_breaker", player_node) else 0.0)

func get_sword_wave_posture_shred(damage: int, player_node: Node = null) -> float:
	var p := player_node if is_instance_valid(player_node) else get_tree().get_first_node_in_group("player")
	var coeff := 0.28 if has_boon("duo_crimson_judgement", p) else 0.14
	if is_instance_valid(p) and p.has_method("has_relic") and bool(p.has_relic("eclipse_lantern")):
		coeff += 0.06
	if is_instance_valid(p) and p.has_method("has_relic") and bool(p.has_relic("xmas_polaris_badge")):
		coeff += 0.06
	return float(damage) * coeff

func get_harvest_crit_bonus(execute_count: int, player_node: Node = null) -> float:
	return minf(float(execute_count), 10.0) * 0.08 if has_boon("blood_harvest", player_node) else 0.0

func get_parry_soul_gain(player_node: Node = null) -> float:
	return 25.0 if has_boon("blade_parry", player_node) else 10.0

func get_air_damage_mult(player_node: Node = null) -> float:
	return 1.55 if has_boon("sky_reaper", player_node) else 1.15

func get_rally_heal_mult(pact_active: bool, player_node: Node = null) -> float:
	var mult := 2.0 if has_boon("blood_frenzy", player_node) else 1.0
	if pact_active and has_boon("pact_overflow", player_node):
		mult *= 1.5
	return mult

func get_echo_config(player_node: Node = null) -> Dictionary:
	var has_twin := has_boon("echo_twin", player_node)
	var has_pact_echo := has_boon("pact_echo", player_node)
	return {
		"cooldown": 0.90 if has_twin else 1.60,
		"max_echoes": 3 if has_boon("duo_blood_legion", player_node) else (2 if (has_twin or has_pact_echo) else 1),
		"damage_mult": 0.85 if has_twin else 0.65,
		"detonate_on_finish": has_boon("echo_detonate", player_node),
	}

func get_pact_cooldown(base_cd: float, cd_mult: float, player_node: Node = null) -> float:
	var reduction := 2.5 if has_boon("blood_tithe", player_node) else 0.0
	return maxf(2.5, (base_cd - reduction) * cd_mult)

func get_debt_clear_config(player_node: Node = null) -> Dictionary:
	var has_tithe := has_boon("blood_tithe", player_node)
	return {
		"bonus_dur": 12.0 if has_tithe else 8.0,
		"heal_amount": 15 if has_tithe else 0,
	}

func get_tether_config(player_node: Node = null) -> Dictionary:
	var has_void := has_boon("duo_void_tether", player_node)
	var has_tether := has_boon("tether_echo", player_node)
	return {
		"soul_req": 0.0 if has_void else (40.0 if has_tether else 80.0),
		"base_dmg": 66.0 if has_tether else 46.0,
		"soul_refund": 15.0 if has_tether else 0.0,
		"void_blast": has_void,
	}

func get_chain_execute_config(player_node: Node = null) -> Dictionary:
	var has_tempest := has_boon("duo_reaper_tempest", player_node)
	return {
		"enabled": has_boon("chain_execute", player_node) or has_tempest,
		"radius": (188.0 if has_tempest else 125.0) * (1.35 if CombatJuice.has_endless_affix("volatile_souls") else 1.0),
		"bonus_tempest": has_tempest,
	}

func get_dash_mark_config(player_node: Node = null) -> Dictionary:
	var enabled := has_boon("dash_mark", player_node)
	return {
		"enabled": enabled,
		"dash_col": Color(0.98, 0.35, 0.56, 0.88) if enabled else Color(0.45, 0.88, 1.0, 0.85),
		"trail_col": Color(0.95, 0.35, 0.55, 0.75) if enabled else Color(0.52, 0.86, 1.0, 0.7),
	}

func get_clash_config(player_node: Node = null) -> Dictionary:
	var master := has_boon("clash_master", player_node)
	var asura := has_boon("duo_asura_clash", player_node)
	return {
		"posture_dmg": 42.0 * (2.65 if asura else (1.75 if master else 1.0)) * get_posture_mult(player_node),
		"dmg_mult": (1.55 if asura else (1.45 if master else 1.35)) * (1.45 if (SettingsManager.challenge_trial == "parry_master" and not CombatJuice.in_dojo_mode) else 1.0),
		"fire_wave": master or asura,
		"reset_dash": master or asura,
		"asura_burst": asura,
	}

func get_switch_strike_config(player_node: Node = null) -> Dictionary:
	var od := has_boon("switch_overdrive", player_node)
	var dancer := has_boon("duo_blade_dancer", player_node)
	return {
		"dmg_mult": 2.15 if dancer else (1.55 if od else 1.0),
		"spawn_echoes": 2 if dancer else (1 if od else 0),
		"guaranteed_crit": dancer,
		"grant_poise": dancer,
	}

func get_debt_blades_mult(has_debt: bool, player_node: Node = null) -> float:
	return 1.28 if (has_debt and has_boon("debt_blades", player_node)) else 1.0

func get_shatter_crit_bonus(target: Node, player_node: Node = null) -> float:
	if not has_boon("shatter_execute", player_node):
		return 0.0
	if is_instance_valid(target):
		var marked := (bool(target.get("soul_marked")) if target.get("soul_marked") != null else false) or (bool(target.get("_soul_marked")) if target.get("_soul_marked") != null else false)
		var staggered := target.has_method("is_staggered") and bool(target.is_staggered())
		if marked or staggered:
			return 0.45
	return 0.0
