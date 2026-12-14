class_name WeaponData
extends RefCounted

const WEAPON_ORDER := ["greatsword", "dual_blades", "reaper_scythe", "kusarigama", "gunblade", "shadow_lance", "abyssal_axe"]

static func get_weapon(weapon_id: String) -> Dictionary:
	match weapon_id:
		"greatsword":
			# 重型高爆发 / 强削韧 / 虚血反击回复 +50% / 终结技霸体
			return {
				"id": "greatsword",
				"name": "胡桃夹子重剑",
				"color": Color(0.96, 0.24, 0.32),
				"crit_chance": 0.25,
				"lifesteal": 0,
				"finisher_lifesteal": 0,
				"lifesteal_cap": 0,
				"rally_mult": 1.5,
				"posture_mult": 1.35,
				"finisher_poise": true,
				"hitstop_light": 0.028,
				"hitstop_heavy": 0.078,
				"slash_style": "sword",
				"combo_reset": 0.62,
				"steps": [
					{"duration": 0.18, "damage": 28, "crit": false, "lunge": 125.0, "reach": Vector2(62, 44), "kb": 130.0, "sfx": "slash_light"},
					{"duration": 0.20, "damage": 38, "crit": false, "lunge": 150.0, "reach": Vector2(66, 46), "kb": 150.0, "sfx": "slash_light"},
					{"duration": 0.30, "damage": 74, "crit": true,  "lunge": 215.0, "reach": Vector2(78, 52), "kb": 230.0, "sfx": "slash_heavy"},
				]
			}
		"dual_blades":
			# 高频连击 / 魂焰发动机 / 仅终结技吸血 / 轻顿帧不卡手
			return {
				"id": "dual_blades",
				"name": "霜晶双刃",
				"color": Color(0.56, 0.94, 1.0),
				"crit_chance": 0.44,
				"lifesteal": 0,
				"finisher_lifesteal": 3,
				"lifesteal_cap": 3,
				"rally_mult": 1.0,
				"posture_mult": 0.65,
				"finisher_poise": false,
				"hitstop_light": 0.018,
				"hitstop_heavy": 0.034,
				"slash_style": "dual",
				"combo_reset": 0.48,
				"steps": [
					{"duration": 0.09, "damage": 13, "crit": false, "lunge": 85.0,  "reach": Vector2(44, 34), "kb": 60.0,  "sfx": "slash_light"},
					{"duration": 0.09, "damage": 14, "crit": false, "lunge": 95.0,  "reach": Vector2(44, 34), "kb": 60.0,  "sfx": "slash_light"},
					{"duration": 0.09, "damage": 16, "crit": false, "lunge": 105.0, "reach": Vector2(46, 36), "kb": 70.0,  "sfx": "slash_light"},
					{"duration": 0.10, "damage": 18, "crit": false, "lunge": 120.0, "reach": Vector2(48, 36), "kb": 80.0,  "sfx": "slash_light"},
					{"duration": 0.16, "damage": 34, "crit": true,  "lunge": 185.0, "reach": Vector2(56, 42), "kb": 165.0, "sfx": "slash_heavy"},
				]
			}
		"reaper_scythe":
			# 中远距清场 / 稳健续航副手（回调攻速并限制单挥吸血上限为 4）
			return {
				"id": "reaper_scythe",
				"name": "糖果巨镰",
				"color": Color(1.0, 0.36, 0.48),
				"crit_chance": 0.30,
				"lifesteal": 3,
				"finisher_lifesteal": 0,
				"lifesteal_cap": 6,
				"rally_mult": 1.0,
				"finisher_poise": false,
				"hitstop_light": 0.032,
				"hitstop_heavy": 0.080,
				"slash_style": "scythe",
				"combo_reset": 0.72,
				"steps": [
					{"duration": 0.24, "damage": 38, "crit": false, "lunge": 120.0, "reach": Vector2(82, 52), "kb": 150.0, "sfx": "slash_heavy"},
					{"duration": 0.32, "damage": 66, "crit": true,  "lunge": 165.0, "reach": Vector2(92, 56), "kb": 225.0, "sfx": "slash_heavy"},
				]
			}
		"kusarigama":
			# 锁链飞钩 / 拖拽地形杀 / 飞索追空追击 Boss
			return {
				"id": "kusarigama",
				"name": "圣诞彩带锁镰",
				"color": Color(0.28, 0.88, 0.56),
				"crit_chance": 0.34,
				"lifesteal": 0,
				"finisher_lifesteal": 4,
				"lifesteal_cap": 4,
				"rally_mult": 1.15,
				"finisher_poise": false,
				"hook_pull": true,
				"hitstop_light": 0.026,
				"hitstop_heavy": 0.048,
				"slash_style": "scythe",
				"combo_reset": 0.56,
				"steps": [
					{"duration": 0.14, "damage": 20, "crit": false, "lunge": 100.0, "reach": Vector2(74, 48), "kb": 80.0,  "sfx": "slash_light"},
					{"duration": 0.15, "damage": 24, "crit": false, "lunge": 115.0, "reach": Vector2(78, 52), "kb": 95.0,  "sfx": "slash_light"},
					{"duration": 0.24, "damage": 48, "crit": true,  "lunge": 150.0, "reach": Vector2(124, 58), "kb": 120.0, "sfx": "slash_heavy"},
				]
			}
		"gunblade":
			# 魂焰消耗型重火力 / 终结技轰出魂焰穿甲炮并引爆虚血造成核爆真伤
			return {
				"id": "gunblade",
				"name": "礼炮铳刃",
				"color": Color(1.0, 0.82, 0.32),
				"crit_chance": 0.32,
				"lifesteal": 0,
				"finisher_lifesteal": 0,
				"lifesteal_cap": 0,
				"rally_mult": 1.0,
				"finisher_poise": true,
				"cinder_cannon": true,
				"hitstop_light": 0.026,
				"hitstop_heavy": 0.064,
				"slash_style": "gunblade",
				"combo_reset": 0.60,
				"steps": [
					{"duration": 0.16, "damage": 24, "crit": false, "lunge": 105.0,  "reach": Vector2(58, 42), "kb": 110.0, "sfx": "slash_light"},
					{"duration": 0.18, "damage": 30, "crit": false, "lunge": 120.0,  "reach": Vector2(62, 44), "kb": 125.0, "sfx": "slash_light"},
					{"duration": 0.28, "damage": 52, "crit": true,  "lunge": -175.0, "reach": Vector2(72, 48), "kb": 210.0, "sfx": "slash_heavy"},
				]
			}
		"shadow_lance":
			# 超远距穿刺骑枪 / 终结突刺无视盾卫正面格挡并造成 1.45x Boss 削韧
			return {
				"id": "shadow_lance",
				"name": "星光冰枪",
				"color": Color(0.74, 0.90, 1.0),
				"crit_chance": 0.36,
				"lifesteal": 0,
				"finisher_lifesteal": 0,
				"lifesteal_cap": 0,
				"rally_mult": 1.25,
				"finisher_poise": true,
				"pierce_armor": true,
				"posture_mult": 1.45,
				"hitstop_light": 0.032,
				"hitstop_heavy": 0.058,
				"slash_style": "lance",
				"combo_reset": 0.58,
				"steps": [
					{"duration": 0.14, "damage": 22, "crit": false, "lunge": 175.0, "reach": Vector2(98, 34),  "kb": 115.0, "sfx": "slash_light"},
					{"duration": 0.16, "damage": 28, "crit": false, "lunge": 205.0, "reach": Vector2(106, 36), "kb": 135.0, "sfx": "slash_light"},
					{"duration": 0.25, "damage": 50, "crit": true,  "lunge": 300.0, "reach": Vector2(130, 42), "kb": 220.0, "sfx": "slash_heavy"},
				]
			}
		"abyssal_axe":
			# 超重型血怒战斧 / 1.55x 极致削韧 / 终结裂地斧震 + 霸体换血反杀
			return {
				"id": "abyssal_axe",
				"name": "冬伐霜斧",
				"color": Color(0.92, 0.30, 0.38),
				"crit_chance": 0.28,
				"lifesteal": 0,
				"finisher_lifesteal": 5,
				"lifesteal_cap": 5,
				"rally_mult": 1.65,
				"posture_mult": 1.55,
				"finisher_poise": true,
				"axe_quake": true,
				"hitstop_light": 0.036,
				"hitstop_heavy": 0.086,
				"slash_style": "sword",
				"combo_reset": 0.68,
				"steps": [
					{"duration": 0.22, "damage": 42, "crit": false, "lunge": 135.0, "reach": Vector2(68, 48), "kb": 165.0, "sfx": "slash_heavy"},
					{"duration": 0.34, "damage": 86, "crit": true,  "lunge": 220.0, "reach": Vector2(86, 56), "kb": 260.0, "sfx": "slash_heavy"},
				]
			}
	return get_weapon("greatsword")
