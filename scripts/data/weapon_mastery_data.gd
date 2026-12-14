class_name WeaponMasteryData
extends RefCounted

# Persistent Weapon Mastery Tree (Loop 6 v18.0)
# Lv.1 (0-99 XP) -> Lv.2 (100-299 XP: +8% dmg) -> Lv.3 (300+ XP: +12% dmg + Awakened Signature Passive)
const XP_LV2 := 200
const XP_LV3 := 600
const XP_LV4 := 1200
const TEMPER_COST := 50
const TEMPER_XP := 60

static func get_level(xp: int) -> int:
	if xp >= XP_LV4:
		return 4
	if xp >= XP_LV3:
		return 3
	if xp >= XP_LV2:
		return 2
	return 1

static func get_next_threshold(xp: int) -> int:
	if xp < XP_LV2:
		return XP_LV2
	if xp < XP_LV3:
		return XP_LV3
	if xp < XP_LV4:
		return XP_LV4
	return XP_LV4

static func get_damage_mult(level: int) -> float:
	if level >= 4:
		return 1.18
	if level >= 3:
		return 1.12
	if level >= 2:
		return 1.08
	return 1.0

static func get_passive_info(weapon_id: String) -> Dictionary:
	match weapon_id:
		"greatsword":
			return {"title": "断岳霸斩", "desc": "终结技额外造成 +25% 削韧伤害"}
		"dual_blades":
			return {"title": "影刃连星", "desc": "每次近战命中额外回复 +2 魂焰"}
		"reaper_scythe":
			return {"title": "收割印记", "desc": "暴击命中额外回复 +4 虚血"}
		"kusarigama":
			return {"title": "锁魂牵引", "desc": "终结技命中自动附加「魂印」"}
		"gunblade":
			return {"title": "余烬装填", "desc": "终结技魂焰炮返还 10 魂焰"}
		"shadow_lance":
			return {"title": "穿影疾突", "desc": "冲刺/换位后 1.2s 内首击必暴"}
		"abyssal_axe":
			return {"title": "血怒斩渊", "desc": "低血(<60%)或持虚血时命中 +5 虚血与 +12% 削韧"}
	return {"title": "神兵觉醒", "desc": "基础伤害提升"}

static func get_lv4_info(weapon_id: String) -> Dictionary:
	match weapon_id:
		"greatsword":
			return {"title": "碎界余震", "desc": "终结技暴击迸发 115px 暗金震波（含主目标 28 伤 + 16 削韧）"}
		"dual_blades":
			return {"title": "极影流转", "desc": "近战暴击命中缩减翻滚与切刀冷却 0.15s"}
		"reaper_scythe":
			return {"title": "收割虹吸", "desc": "终结技命中魂印/破韧目标额外回复 +6 实血"}
		"kusarigama":
			return {"title": "影链追猎", "desc": "终结技钩锁追击后 1.5s 移速 +15% 且空战伤 +20%"}
		"gunblade":
			return {"title": "过载装填", "desc": "终结技魂焰炮释放后缩减技能一与技能二冷却 0.8s"}
		"shadow_lance":
			return {"title": "贯星突刺", "desc": "冲刺/换位必暴窗口命中额外 +18 削韧与 +8 魂焰"}
		"abyssal_axe":
			return {"title": "渊劫震裂", "desc": "终结技缩减血契冷却 1.0s、+10 魂焰且斧震扩至 145px"}
	return {"title": "终极觉醒", "desc": "全武器伤害提升至 +18%"}
