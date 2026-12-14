class_name RelicData
extends RefCounted

# 14 Gothic Abyssal Relics (v39.1 Build Depth)
# Earned after defeating Act Bosses (3-choose-1 Relic Altar)
const RELICS := [
	{
		"id": "crimson_watch",
		"name": "猩红怀表",
		"tag": "疾行",
		"color": Color(1.0, 0.38, 0.48),
		"desc": "暗影翻滚冷却 -20%，闪避后 1.5s 内暴击率 +20%"
	},
	{
		"id": "scales_of_guilt",
		"name": "断罪天平",
		"tag": "背水",
		"color": Color(1.0, 0.78, 0.28),
		"desc": "实血低于 55% 时全伤 +22%，且每 10 点虚血额外 +2% 削韧"
	},
	{
		"id": "mirror_brooch",
		"name": "镜渊怀镜",
		"tag": "弹反",
		"color": Color(0.45, 0.96, 1.0),
		"desc": "劈箭弹反或拼刀成功时，额外恢复 +12 魂焰与 +8 实血"
	},
	{
		"id": "bone_rosary",
		"name": "蚀骨念珠",
		"tag": "处决",
		"color": Color(0.86, 0.48, 1.0),
		"desc": "斩魂处决额外回复 +14 魂焰，并立即缩减当前技能剩余冷却 25%"
	},
	{
		"id": "blood_hourglass",
		"name": "血契沙漏",
		"tag": "虚血",
		"color": Color(1.0, 0.30, 0.40),
		"desc": "虚血保留时间延长 +2.5s，受击反吸虚血效率 +25%"
	},
	{
		"id": "bell_shard",
		"name": "古钟碎片",
		"tag": "机关",
		"color": Color(1.0, 0.88, 0.42),
		"desc": "触发任何场景机关（吊灯/火盆/古钟/血晶）时，回复 +8 实血与 +15 魂焰"
	},
	{
		"id": "shifting_mask",
		"name": "无常面具",
		"tag": "切刃",
		"color": Color(0.55, 0.94, 0.76),
		"desc": "命中取消切刀时自动回复 +8 虚血并延长双刃同调 1.2s"
	},
	{
		"id": "night_signet",
		"name": "永夜指环",
		"tag": "残影",
		"color": Color(0.68, 0.56, 1.0),
		"desc": "全武器基础削韧 +22%，且护命魂珠碎裂震波范围扩大至 210px"
	},
	{
		"id": "eclipse_lantern",
		"name": "蚀月提灯",
		"tag": "追猎",
		"color": Color(1.0, 0.72, 0.34),
		"desc": "空中近战攻击处于魂印/破韧/可处决状态的目标时暴击率 +18%，且裂空剑气削韧系数 +0.06"
	},
	{
		"id": "ashen_metronome",
		"name": "灰烬节拍器",
		"tag": "节拍",
		"color": Color(0.90, 0.76, 0.58),
		"desc": "翻滚或切换武器后 2.0s 内移速 +12%，且下次近战命中附加 +24 灰烬震击与 +6 魂焰（2.5s 冷却）"
	},
	{
		"id": "obsidian_fang",
		"name": "黑曜魔牙",
		"tag": "破韧",
		"color": Color(0.84, 0.42, 1.0),
		"desc": "斩魂处决或破韧吞噬后 5.0s 内，全伤 +22% 且削韧 +20%"
	},
	{
		"id": "covenant_seal",
		"name": "渊契烙印",
		"tag": "共鸣",
		"color": Color(1.0, 0.82, 0.36),
		"desc": "每拥有 1 枚金色双生共鸣，全伤 +8% 且受击减伤 5%（最高叠加 3 层）"
	},
	{
		"id": "taunt_ticket",
		"name": "挑衅当票",
		"tag": "拼刀",
		"color": Color(1.0, 0.88, 0.34),
		"desc": "施放血契或残像换位时甩出挑衅当票震出 28 破韧，并使下次拼刀伤 +35%、额外 +12 魂焰"
	},
	{
		"id": "pocket_belfry",
		"name": "随身钟楼",
		"tag": "机关",
		"color": Color(0.78, 0.62, 1.0),
		"desc": "战斗中每 8.0s 自动在最近敌人头顶召落幽魂古钟（68 范围伤 + 34 破韧，并触发机关联动）"
	},
	{
		"id": "xmas_sleigh_bell",
		"name": "雪橇铜铃",
		"tag": "圣夜 × 疾行",
		"color": Color(1.0, 0.86, 0.36),
		"desc": "翻滚或切刀后 2s 内移速 +12%，下次命中额外附带 +22 霜铃伤害并回复 +6 魂焰（2.5s 冷却）。"
	},
	{
		"id": "xmas_frost_gingerbread",
		"name": "冰霜姜饼",
		"tag": "圣夜 × 韧性",
		"color": Color(0.92, 0.62, 0.36),
		"desc": "每完成 4 次处决或 1 次 Boss 破韧，回复 +12 实血/+12 虚血并获得 4s 霸体（一血修罗改为 Boss 破韧获 +1 魂珠与 4s 暴伤 +25%）。"
	},
	{
		"id": "xmas_polaris_badge",
		"name": "北极星徽章",
		"tag": "圣夜 × 星芒",
		"color": Color(0.56, 0.94, 1.0),
		"desc": "空中攻击命中【魂印/破防】目标时暴击率 +18%，且剑气削韧系数额外 +0.06。"
	},
	{
		"id": "xmas_nutcracker_key",
		"name": "胡桃夹子发条",
		"tag": "圣夜 × 机关",
		"color": Color(0.96, 0.30, 0.40),
		"desc": "触发任何场景机关（含圣诞礼盒）时，立即缩减当前技能冷却 18% 并召唤 1 名幽影残像（4s 冷却）。"
	}
]

static func get_relic(relic_id: String) -> Dictionary:
	for r in RELICS:
		if String(r["id"]) == relic_id:
			return r
	return {}

static func pick_three(owned: Dictionary, trial_id: String = "") -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for r in RELICS:
		var rid := String(r["id"])
		if (trial_id == "one_hp_asura" or trial_id == "iron_discipline") and rid == "blood_hourglass":
			continue
		if not owned.has(rid):
			pool.append(r)
	RunRng.shuffle_array(RunRng.loot(), pool)
	var out: Array[Dictionary] = []
	var xmas_picked := 0
	for r in pool:
		if out.size() >= 3:
			break
		var is_x := String(r["id"]).begins_with("xmas_")
		if is_x and xmas_picked >= 1:
			continue
		if is_x:
			xmas_picked += 1
		out.append(r)
	if out.size() < 3:
		for r in pool:
			if out.size() >= 3:
				break
			if not out.has(r):
				out.append(r)
	return out
