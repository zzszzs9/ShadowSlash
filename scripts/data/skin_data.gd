class_name SkinData
extends RefCounted

const SKIN_ORDER := ["shadow_knight", "bloodmoon_ronin", "abyss_assassin", "pale_executioner", "eclipse_sovereign", "void_seraph", "krampus_reaper", "frost_eve"]

const SKINS := {
	"shadow_knight": {
		"id": "shadow_knight",
		"name": "暗影骑士",
		"subtitle": "初始幽影 · 冷青披风",
		"enabled": false,
		"primary": Color(0.55, 0.72, 0.92),
		"accent": Color(0.38, 0.92, 1.0),
		"trail": Color(0.45, 0.88, 1.0, 0.80)
	},
	"bloodmoon_ronin": {
		"id": "bloodmoon_ronin",
		"name": "血月剑士",
		"subtitle": "黑曜猩甲 · 炽金血刃",
		"enabled": true,
		"primary": Color(0.42, 0.18, 0.24),
		"accent": Color(1.0, 0.30, 0.36),
		"trail": Color(1.0, 0.34, 0.42, 0.84)
	},
	"abyss_assassin": {
		"id": "abyss_assassin",
		"name": "深渊刺客",
		"subtitle": "虚空紫影 · 幽冥电弧",
		"enabled": true,
		"primary": Color(0.28, 0.22, 0.48),
		"accent": Color(0.82, 0.42, 1.0),
		"trail": Color(0.78, 0.44, 1.0, 0.84)
	},
	"pale_executioner": {
		"id": "pale_executioner",
		"name": "苍白行刑官",
		"subtitle": "骨白圣甲 · 裁决圣金",
		"enabled": true,
		"primary": Color(0.86, 0.84, 0.78),
		"accent": Color(1.0, 0.82, 0.30),
		"trail": Color(1.0, 0.86, 0.36, 0.84)
	},
	"eclipse_sovereign": {
		"id": "eclipse_sovereign",
		"name": "蚀月君主",
		"subtitle": "暗金王冕 · 猩蚀日轮",
		"enabled": true,
		"primary": Color(0.22, 0.16, 0.24),
		"accent": Color(1.0, 0.78, 0.24),
		"trail": Color(1.0, 0.72, 0.26, 0.86)
	},
	"void_seraph": {
		"id": "void_seraph",
		"name": "虚空炽翼",
		"subtitle": "星穹银甲 · 镜渊青辉",
		"enabled": true,
		"primary": Color(0.76, 0.88, 0.96),
		"accent": Color(0.38, 0.96, 1.0),
		"trail": Color(0.46, 0.98, 1.0, 0.86)
	},
	"krampus_reaper": {
		"id": "krampus_reaper",
		"name": "坎卜斯死神",
		"subtitle": "猩红圣诞大衣 · 霜金铃焰",
		"enabled": true,
		"primary": Color(0.68, 0.14, 0.22),
		"accent": Color(1.0, 0.84, 0.36),
		"trail": Color(0.98, 0.28, 0.36, 0.86)
	},
	"frost_eve": {
		"id": "frost_eve",
		"name": "霜夜圣女",
		"subtitle": "冰晶斗篷 · 极光星辉",
		"enabled": true,
		"primary": Color(0.54, 0.84, 0.98),
		"accent": Color(0.76, 0.98, 1.0),
		"trail": Color(0.52, 0.94, 1.0, 0.88)
	}
}

static func get_skin(skin_id: String) -> Dictionary:
	return SKINS.get(skin_id, SKINS["shadow_knight"])

static func get_next_skin_id(current_id: String) -> String:
	var idx := SKIN_ORDER.find(current_id)
	return SKIN_ORDER[(idx + 1) % SKIN_ORDER.size()]
