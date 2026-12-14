class_name AffixData
extends RefCounted

# Endless Loop 2+ Abyssal World Affixes (Loop 7 v19.0)
const AFFIX_IDS := [
	"affix_blood_frenzy",
	"shatter_resonance",
	"volatile_souls",
	"abyssal_gravity",
	"crimson_echo",
	"temporal_rift",
	"soul_overcharge",
	"glass_covenant",
	"mirror_frenzy",
	"soul_tithe",
	"compound_greed",
	"domino_reaper",
]

static func get_affix(affix_id: String) -> Dictionary:
	match affix_id:
		"affix_blood_frenzy":
			return {
				"id": "affix_blood_frenzy",
				"name": "血月狂潮",
				"desc": "击杀额外回复 +8 魂焰，敌人移速 +12%",
				"color": Color(1.0, 0.34, 0.44),
			}
		"shatter_resonance":
			return {
				"id": "shatter_resonance",
				"name": "碎韧共鸣",
				"desc": "玩家削韧伤害 +25%，敌人韧性上限 +20%",
				"color": Color(0.45, 0.94, 1.0),
			}
		"volatile_souls":
			return {
				"id": "volatile_souls",
				"name": "易爆魂火",
				"desc": "处决连锁范围 +35%，魂点掉落 +25%",
				"color": Color(1.0, 0.84, 0.30),
			}
		"abyssal_gravity":
			return {
				"id": "abyssal_gravity",
				"name": "深渊重力",
				"desc": "场景机关伤害 +35%，玩家受到伤害 +10%",
				"color": Color(0.74, 0.46, 1.0),
			}
		"crimson_echo":
			return {
				"id": "crimson_echo",
				"name": "猩红残影",
				"desc": "玩家最终伤害 +18%，受到伤害 +15%",
				"color": Color(1.0, 0.48, 0.28),
			}
		"temporal_rift":
			return {
				"id": "temporal_rift",
				"name": "时隙裂变",
				"desc": "玩家全技能冷却 -20%，敌方弹幕飞行速度 +22%",
				"color": Color(0.38, 0.92, 0.96),
			}
		"soul_overcharge":
			return {
				"id": "soul_overcharge",
				"name": "魂焰过载",
				"desc": "魂焰获取效率 +40%，脱战魂焰衰减速率 +50%",
				"color": Color(0.96, 0.56, 1.0),
			}
		"glass_covenant":
			return {
				"id": "glass_covenant",
				"name": "琉璃血约",
				"desc": "暴击伤害倍率 +35%，受到伤害 +18%",
				"color": Color(1.0, 0.78, 0.42),
			}
		"mirror_frenzy":
			return {
				"id": "mirror_frenzy",
				"name": "镜刃狂潮",
				"desc": "敌方韧性上限 +20%，近战拼刀立刻刷新翻滚并 +15 魂焰",
				"color": Color(0.56, 0.96, 1.0),
			}
		"soul_tithe":
			return {
				"id": "soul_tithe",
				"name": "血魂什一税",
				"desc": "入房献祭 10% 当前实血，换取 +50% 魂焰与 +25 额外灵魂",
				"color": Color(0.92, 0.44, 0.74),
			}
		"compound_greed":
			return {
				"id": "compound_greed",
				"name": "复利贪渊",
				"desc": "复利血契 Lv.2 额外 +25% 伤且清偿灵魂 ×2，但血债反噬保留血量减半",
				"color": Color(1.0, 0.24, 0.42),
			}
		"domino_reaper":
			return {
				"id": "domino_reaper",
				"name": "多米诺死神",
				"desc": "黑闪处决链上限提升至 6 连且续链窗延至 0.70s，敌人生命 +15%",
				"color": Color(1.0, 0.88, 0.34),
			}
	return {"id": affix_id, "name": affix_id, "desc": "", "color": Color.WHITE}

static func roll_affixes(count: int, trial_id: String = "") -> Array[String]:
	var pool: Array[String] = []
	for aid in AFFIX_IDS:
		if trial_id == "iron_discipline" and aid == "compound_greed":
			continue
		if trial_id == "one_hp_asura" and aid == "soul_tithe":
			continue
		pool.append(aid)
	RunRng.shuffle_array(RunRng.loot(), pool)
	var picked: Array[String] = []
	for i in range(mini(count, pool.size())):
		picked.append(pool[i])
	return picked
