class_name XmasEventData
extends RefCounted

# Silent Blood Night (永夜降诞祭) — Festive Events, Blind-Box Gifts, Sleigh Boss Rush & Dark-Fairytale Flavor

const MYSTERY_GIFTS := [
	{
		"id": "gift_crimson_box",
		"name": "猩红丝带礼盒",
		"tag": "高风险 × 暴利",
		"color": Color(0.96, 0.24, 0.36),
		"desc": "立即献祭 18 点当前生命（不致命，一血修罗改为消耗 20 魂焰），随机获得 1 件血月遗物与 +45 灵魂。",
		"asura_desc": "消耗 20 魂焰，立即获赐 1 件血月遗物与 +45 灵魂（一血修罗免扣血）。"
	},
	{
		"id": "gift_frost_box",
		"name": "霜蓝星辰礼盒",
		"tag": "稳健 × 祝福",
		"color": Color(0.42, 0.88, 1.0),
		"desc": "回复 35% 最大生命、填满 40% 魂焰，并立即开启一次免费【圣夜魂印三选一】。",
		"asura_desc": "护命魂珠 +1（上限 2）、填满 50% 魂焰，并立即开启一次免费【圣夜魂印三选一】。"
	},
	{
		"id": "gift_krampus_sack",
		"name": "坎卜斯黑炭麻袋",
		"tag": "诅咒 × 豪赌",
		"color": Color(1.0, 0.82, 0.30),
		"desc": "立即获赐 +90 灵魂与 +1 次圣夜魂印抉择，但下一场战斗敌人开场全员狂暴 +15% 攻速。",
		"asura_desc": "立即获赐 +90 灵魂与 +1 次圣夜魂印抉择，但下一场战斗敌人开场全员狂暴 +15% 攻速。"
	}
]

const SLEIGH_THRONE_GIFTS := [
	{
		"id": "sleigh_heal",
		"name": "姜饼雪橇补给",
		"desc": "回复 50% 生命与 45% 魂焰，重置全部技能冷却。",
		"asura_desc": "护命魂珠 +1（上限 2）并回复 50% 魂焰，重置全部技能冷却。",
		"color": Color(0.45, 0.94, 0.72)
	},
	{
		"id": "sleigh_power",
		"name": "霜钟弑王礼盒",
		"desc": "本轮雪橇连战全伤永久 +15%，并获赐 +35 灵魂。",
		"asura_desc": "本轮雪橇连战全伤永久 +15%，并获赐 +35 灵魂。",
		"color": Color(1.0, 0.78, 0.28)
	}
]

const FORGE_TITLE := "❄ 北极铁匠铺 · 圣夜神兵重铸"
const FORGE_SUBTITLE := "炉火融化不了永夜霜雪，但能让你的胡桃夹子刃更加嗜血。"
const PAWNSHOP_TITLE := "❄ 好坏孩子当铺 · 坎卜斯的黑账本"
const PAWNSHOP_SUBTITLE := "把你的体温与良知押在雪夜天平上，换取圣诞魔君的禁忌馈赠。"
const BOSS_RUSH_TITLE := "❄ 极夜雪橇连战 · 圣夜审讯庭"
