extends Node

# 23 mechanism-mutating Base Soul Imprints (魂印抉择)
const BOONS := [
	{
		"id": "dash_mark",
		"name": "影步刻痕",
		"tag": "机动 × 处决",
		"desc": "翻滚穿过敌人造成 18 伤害：普通怪直接挂【魂印】可处决；精英怪施加 4 秒【破防】(+30% 易伤且 60% 血可处决)。",
		"color": Color(0.45, 0.88, 1.0)
	},
	{
		"id": "blood_frenzy",
		"name": "嗜血狂怒",
		"tag": "虚血反击",
		"desc": "身上存在【暗红虚血】时，所有普攻必定暴击，且虚血反击回复量翻倍。",
		"color": Color(0.96, 0.28, 0.36)
	},
	{
		"id": "chain_execute",
		"name": "连环处决",
		"tag": "斩魂爆发",
		"desc": "成功发动【斩魂处决】后，引爆暗影冲击波（基础伤害 55，吃全伤加成），并立刻重置翻滚与 I 技能冷却。",
		"color": Color(1.0, 0.78, 0.24)
	},
	{
		"id": "crescent_combo",
		"name": "剑气纵横",
		"tag": "连斩质变",
		"desc": "任意武器的终结一击，都会额外向前方斩出一道穿透全屏的猩红裂空剑气。",
		"color": Color(0.95, 0.38, 0.55)
	},
	{
		"id": "blade_parry",
		"name": "御剑弹反",
		"tag": "以攻代守",
		"desc": "挥刀劈碎敌方箭矢或血月魔弹时，立刻回复 25% 魂焰与 8 点生命，并向前反击一道裂空剑气。",
		"color": Color(0.42, 0.96, 0.65)
	},
	{
		"id": "undying_soul",
		"name": "不屈之魂",
		"tag": "手残兜底",
		"desc": "受到致命伤害时保留 1 滴血不死，触发 2 秒无敌并获得 45 点暗红虚血让你反砍回血（每局 1 次）。",
		"color": Color(0.76, 0.48, 1.0)
	},
	{
		"id": "weapon_resonance",
		"name": "神兵共鸣",
		"tag": "切刀爆发",
		"desc": "按 Q 切换武器后的 3 秒内，下一次挥砍必定触发 1.4 倍暴击并释放一道穿透裂空剑气（2 秒冷却）。",
		"color": Color(0.38, 0.95, 0.98)
	},
	{
		"id": "blood_harvest",
		"name": "血月收割",
		"tag": "成长增伤",
		"desc": "每成功发动一次【斩魂处决】，本局全部武器与技能伤害永久提升 +8%（上限 10 层，最高 +80%）。",
		"color": Color(0.98, 0.22, 0.48)
	},
	{
		"id": "echo_twin",
		"name": "双影协奏",
		"tag": "幽影回响",
		"desc": "同时可保留 2 个【幽影残像】，残像复刻伤害提升至 85%，且残像触发冷却缩短至 0.9 秒。",
		"color": Color(0.42, 0.88, 1.0)
	},
	{
		"id": "echo_detonate",
		"name": "影爆裂魂",
		"tag": "幽影 × 处决",
		"desc": "幽影残像完成复刻攻击后在原地引爆暗影裂隙（48 范围伤害），并直接给普通怪挂【魂印】可处决。",
		"color": Color(0.78, 0.40, 1.0)
	},
	{
		"id": "pact_overflow",
		"name": "血契汲魂",
		"tag": "血契抵押",
		"desc": "【血契狂暴】期间虚血反击回复 +50%；若在狂暴结束前吸满虚血，引爆血浪并永久额外获得 +5 灵魂。",
		"color": Color(1.0, 0.30, 0.42)
	},
	{
		"id": "pact_echo",
		"name": "血影同频",
		"tag": "血契 × 幽影",
		"desc": "按 O 发动【血契抵押】时，立刻在身侧召唤 2 个血色幽影残像，复刻你接下来打出的连斩或剑气。",
		"color": Color(1.0, 0.62, 0.26)
	},
	{
		"id": "posture_breaker",
		"name": "破韧重锤",
		"tag": "Boss 破防",
		"desc": "全部攻击、下砸与弹反造成的【Boss 魂韧削减】提升 +60%，破防后阶段处决伤害额外提升 +6% 最大生命。",
		"color": Color(1.0, 0.82, 0.28)
	},
	{
		"id": "sky_reaper",
		"name": "凌空斩翼",
		"tag": "对空特攻",
		"desc": "【上劈 (W+J)】与空中攻击伤害提升 +35%，命中浮空敌人时立刻刷新空中滞空与二段跳次数。",
		"color": Color(0.48, 0.96, 0.92)
	},
	{
		"id": "tether_echo",
		"name": "猩红魂线",
		"tag": "换位斩杀",
		"desc": "【噬影换位】魂焰门槛降至 40%，魂线伤害 +45%、回 15% 魂焰并返还 50% 翻滚冷却。",
		"color": Color(1.0, 0.32, 0.56)
	},
	{
		"id": "blood_tithe",
		"name": "血债宽恕",
		"tag": "血契续航",
		"desc": "【血契抵押】冷却缩短 2.5 秒；清偿血债后的增伤持续时间延长至 12 秒并额外回复 15 点实血。",
		"color": Color(0.95, 0.24, 0.38)
	},
	{
		"id": "clash_master",
		"name": "剑圣拼刀",
		"tag": "近战弹反",
		"desc": "在敌人或 Boss 抬手瞬间挥刀触发【近战拼刀】时，削韧 +75%、重置翻滚并反斩一道穿透剑气。",
		"color": Color(1.0, 0.90, 0.38)
	},
	{
		"id": "switch_overdrive",
		"name": "百兵连环",
		"tag": "切刀变招",
		"desc": "命中瞬间按 Q 触发【切刀变招技】时伤害提升 +55%，并立刻在身侧召唤 1 名幽影残像协战。",
		"color": Color(0.35, 0.96, 0.92)
	},
	{
		"id": "debt_blades",
		"name": "血债环刃",
		"tag": "高危改写",
		"desc": "身负【血债】透支状态期间，全部近战攻击迸发猩红环刃补刀，最终伤害额外提升 +28%。",
		"color": Color(1.0, 0.22, 0.38)
	},
	{
		"id": "shatter_execute",
		"name": "碎韧处决",
		"tag": "破防终结",
		"desc": "攻击处于【魂印】或【破韧硬直】的目标时，暴击伤害倍率额外 +45%，大幅强化破防爆发。",
		"color": Color(1.0, 0.72, 0.22)
	},
	{
		"id": "devour_sovereign",
		"name": "吞噬君主",
		"tag": "破韧 × 狂潮",
		"desc": "【破韧吞噬】或处决精英均触发吞噬狂潮（延长至 13 秒 / 精英 6 秒），期间普攻回 4 血且暴击率 +20%。",
		"color": Color(0.45, 0.96, 1.0)
	},
	{
		"id": "hazard_alchemist",
		"name": "机关鬼才",
		"tag": "地形 × 爆燃",
		"desc": "触发机关回 25 魂焰并迸发全伤加成破韧余波；下砸周围无机关时自动丢出 1 枚便携血油火罐（7秒CD）。",
		"color": Color(1.0, 0.56, 0.24)
	},
	{
		"id": "blood_bounty_hunter",
		"name": "血印裁决",
		"tag": "血债 × 清算",
		"desc": "【血债清算爆发】范围扩大 +45% 且伤害翻倍；处于【血债狂涌】时翻滚冷却缩短 35%。",
		"color": Color(1.0, 0.28, 0.44)
	},
	{
		"id": "xmas_frost_echo",
		"name": "霜雪回响",
		"tag": "圣夜 × 切刃残影",
		"desc": "切换武器时立即迸发 110px 霜雪涟漪，对范围内敌人造成 32 伤害（4 秒冷却）。",
		"color": Color(0.56, 0.94, 1.0)
	},
	{
		"id": "xmas_krampus_lash",
		"name": "坎卜斯鞭挞",
		"tag": "圣夜 × 弹反破韧",
		"desc": "弹反或近战拼刀成功时，抽出暗红棘鞭造成 45 伤害 + 18 固定削韧，并施加魂印（1.8 秒冷却）。",
		"color": Color(0.96, 0.24, 0.34)
	},
	{
		"id": "xmas_mistletoe_pact",
		"name": "槲寄生血契",
		"tag": "圣夜 × 血债清算",
		"desc": "血契或血债期间完成斩魂处决，立即清偿 35% 血债并延长血契 +2 秒（最多 2 次）；清偿血债时引爆 130px 42 霜血爆裂。",
		"color": Color(0.28, 0.86, 0.56)
	}
]

# 13 Golden Duo Resonance Boons (双生共鸣 — 23/23 Base Boons 100% Coverage!)
const DUO_BOONS := [
	{
		"id": "duo_blood_legion",
		"name": "★ 血影军团",
		"tag": "双生共鸣 · 嗜血×双影",
		"requires": ["blood_frenzy", "echo_twin"],
		"is_duo": true,
		"desc": "【血契狂暴】期间，每次普攻终结斩都会自动在敌人身后生成一个血色幽影残像，形成无尽围杀。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_crimson_judgement",
		"name": "★ 猩红天罚",
		"tag": "双生共鸣 · 剑气×弹反",
		"requires": ["crescent_combo", "blade_parry"],
		"is_duo": true,
		"desc": "所有裂空剑气附带双倍 Boss 魂韧削减；御剑弹反成功时改为向前连斩两道穿透猩红剑气。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_reaper_tempest",
		"name": "★ 斩魂永动",
		"tag": "双生共鸣 · 连环×收割",
		"requires": ["chain_execute", "blood_harvest"],
		"is_duo": true,
		"desc": "【斩魂处决】引爆的暗影冲击波范围 +50%，每次处决额外回复 35% 魂焰并立刻触发屏幕冲击波破韧。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_void_tether",
		"name": "★ 虚空魂索",
		"tag": "双生共鸣 · 影步×影爆",
		"requires": ["dash_mark", "echo_detonate"],
		"is_duo": true,
		"desc": "【噬影换位】无视魂焰门槛必定触发猩红魂线，且换位后在原位立刻引爆一次影爆裂魂。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_blade_dancer",
		"name": "★ 万剑归宗",
		"tag": "双生共鸣 · 百兵×双影",
		"requires": ["switch_overdrive", "echo_twin"],
		"is_duo": true,
		"desc": "【切刀变招技】伤害提升至 215%、必定暴击并赋予 1.2 秒霸体，同时召唤 2 名残像同步追击。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_asura_clash",
		"name": "★ 修罗拼刃",
		"tag": "双生共鸣 · 拼刀×破韧",
		"requires": ["clash_master", "posture_breaker"],
		"is_duo": true,
		"desc": "近战拼刀成功造成双倍魂韧粉碎，引爆猩红冲击波并立刻触发短暂血契狂暴增伤。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_crimson_sovereign",
		"name": "★ 血债君临",
		"tag": "双生共鸣 · 吞噬×血债",
		"requires": ["devour_sovereign", "debt_blades"],
		"is_duo": true,
		"desc": "【吞噬狂潮】期间自动视为同时处于【血债狂涌】与【血债透支】增伤状态，且全攻击额外 +30% 削韧。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_lance_tempest",
		"name": "★ 贯穿天穹",
		"tag": "双生共鸣 · 对空×共鸣",
		"requires": ["sky_reaper", "weapon_resonance"],
		"is_duo": true,
		"desc": "触发【神兵共鸣】切刀暴击时，强制击碎盾卫护盾并释放双倍削韧的交叉穿刺光枪。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_inferno_alchemy",
		"name": "★ 业火炼金",
		"tag": "双生共鸣 · 机关×血印",
		"requires": ["hazard_alchemist", "blood_bounty_hunter"],
		"is_duo": true,
		"desc": "触发机关同步引爆 100% 威力【血债清算爆发】；清算爆发在脚下残留 4.5 秒血油烈焰域，站立其内自动激活血债狂涌。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_crimson_web",
		"name": "★ 幽冥织网",
		"tag": "双生共鸣 · 血影×魂线",
		"requires": ["pact_echo", "tether_echo"],
		"is_duo": true,
		"desc": "发动【血契抵押】召唤双残像时自动拉出 2 道必暴猩红魂线切割路径；狂暴期间换位延长持续 +1 秒并回 20% 虚血。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_absolution_cleave",
		"name": "★ 断罪绝斩",
		"tag": "双生共鸣 · 碎韧×宽恕",
		"requires": ["shatter_execute", "blood_tithe"],
		"is_duo": true,
		"desc": "暴击破韧或魂印目标缩减血契冷却 1.2 秒并回虚血；透支下处决清偿升级为 +35% 增伤并迸发 4 道追踪碎刃。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_immortal_eclipse",
		"name": "★ 永夜不灭",
		"tag": "双生共鸣 · 不屈×收割",
		"requires": ["undying_soul", "blood_harvest"],
		"is_duo": true,
		"desc": "护命魂珠碎裂、触发不屈之魂或发动斩魂处决时，迸发 135px 暗金魂星爆裂（52 伤 + 22 削韧），并获 2.5 秒霸体与 +20% 移速（3 秒冷却）。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_abyss_overflow",
		"name": "★ 渊血溢流",
		"tag": "双生共鸣 · 汲魂×剑气",
		"requires": ["pact_overflow", "crescent_combo"],
		"is_duo": true,
		"desc": "【血契狂暴】期间每次释放裂空剑气或技能时，额外追射 1 道追踪血月剑气（38 伤并挂魂印）且回复 +10 魂焰（1.6 秒冷却）。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_phantom_razor",
		"name": "★ 幻丝断刃",
		"tag": "双生共鸣 · 剪影×弹反",
		"requires": ["tether_echo", "blade_parry"],
		"is_duo": true,
		"desc": "残像剪影线每斩断 1 发敌弹，回敬 1 道追踪猩红剑气（44 伤并挂魂印，单次至多 3 道）；拼刀或弹反立刻唤醒残像协同追斩。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_domino_judgement",
		"name": "★ 终焉多米诺",
		"tag": "双生共鸣 · 处决×拼刀",
		"requires": ["chain_execute", "clash_master"],
		"is_duo": true,
		"desc": "黑闪处决链每多连锁 1 名敌人全技能冷却 -1.0 秒并赋下次攻击必暴；触发三连斩渊时停时自动瞬斩周围 220px 内 1 名非 Boss 敌人。",
		"color": Color(1.0, 0.84, 0.28)
	},
	{
		"id": "duo_xmas_midnight_gift",
		"name": "★ 午夜血礼",
		"tag": "双生共鸣 · 霜雪×连环",
		"requires": ["xmas_frost_echo", "chain_execute"],
		"is_duo": true,
		"desc": "斩魂处决或触发场景机关时，在原地投下【午夜礼盒炸弹】（65 伤害 + 24 削韧），并随机赐予 +20 魂焰 / -20% 冷却 / 3 秒必暴（3.5 秒冷却）。",
		"color": Color(1.0, 0.86, 0.34)
	}
]

# Stackable fallback cards when fewer than 3 unique boons remain
const FALLBACK_BOONS := [
	{
		"id": "fallback_vitality",
		"name": "暗影淬体",
		"tag": "通用强化 · 可叠加",
		"desc": "本局最大生命值永久 +25，并立刻回复 35 点生命值。",
		"color": Color(0.45, 0.95, 0.55)
	},
	{
		"id": "fallback_haste",
		"name": "疾影秘印",
		"tag": "通用强化 · 可叠加",
		"desc": "翻滚、下砸与全部技能冷却时间缩短 15%（最高缩减至 45%）。",
		"color": Color(0.48, 0.85, 1.0)
	},
	{
		"id": "fallback_crit",
		"name": "弑神锐意",
		"tag": "通用强化 · 可叠加",
		"desc": "本局所有暴击伤害倍率额外提升 +20%（超 2.6× 后递减，上限 3.2×）。",
		"color": Color(1.0, 0.78, 0.28)
	}
]

static func is_duo_banned_in_trial(duo: Dictionary, trial_id: String) -> bool:
	var banned: Array = TRIAL_BANNED_BOONS.get(trial_id, [])
	if banned.is_empty():
		return false
	if banned.has(String(duo.get("id", ""))):
		return true
	for rq in duo.get("requires", []):
		if banned.has(String(rq)):
			return true
	return false

static func get_unlocked_duo_hint(boon_id: String, owned: Dictionary, trial_id: String = "") -> String:
	for d in DUO_BOONS:
		if owned.has(d["id"]) or is_duo_banned_in_trial(d, trial_id):
			continue
		var reqs: Array = d["requires"]
		if boon_id == String(reqs[0]) and owned.has(reqs[1]):
			return "✦ 凑齐双生：" + String(d["name"])
		if boon_id == String(reqs[1]) and owned.has(reqs[0]):
			return "✦ 凑齐双生：" + String(d["name"])
	return ""

const ARCHETYPES := {
	"blood_frenzy": ["blood"], "pact_overflow": ["blood"], "pact_echo": ["blood", "echo"],
	"blood_tithe": ["blood"], "debt_blades": ["blood"], "blood_bounty_hunter": ["blood", "hazard"],
	"echo_twin": ["echo"], "echo_detonate": ["echo"], "tether_echo": ["echo"], "dash_mark": ["echo", "exec"],
	"posture_breaker": ["clash"], "clash_master": ["clash"], "shatter_execute": ["clash", "exec"], "devour_sovereign": ["clash", "blood"],
	"weapon_resonance": ["switch"], "switch_overdrive": ["switch", "echo"], "sky_reaper": ["switch"],
	"crescent_combo": ["wave"], "blade_parry": ["wave"],
	"hazard_alchemist": ["hazard"],
	"chain_execute": ["exec"], "blood_harvest": ["exec"], "undying_soul": ["defense"],
	"xmas_frost_echo": ["switch", "echo"], "xmas_krampus_lash": ["clash"], "xmas_mistletoe_pact": ["blood", "exec"]
}

static func _weighted_pop(candidates: Array, weights: Array) -> Dictionary:
	var total := 0.0
	for w in weights:
		total += float(w)
	var r := RunRng.loot().randf() * maxf(0.001, total)
	var acc := 0.0
	for i in range(candidates.size()):
		acc += float(weights[i])
		if r <= acc:
			var picked: Dictionary = candidates[i]
			candidates.remove_at(i)
			weights.remove_at(i)
			return picked
	var last: Dictionary = candidates.pop_back()
	weights.pop_back()
	return last

const TRIAL_BANNED_BOONS: Dictionary = {
	"one_hp_asura": ["blood_frenzy", "pact_overflow", "blood_tithe", "debt_blades", "blood_bounty_hunter", "duo_absolution_cleave", "duo_abyss_overflow"],
	"iron_discipline": ["blood_frenzy", "pact_overflow", "pact_echo", "blood_tithe", "debt_blades", "blood_bounty_hunter", "duo_absolution_cleave", "duo_abyss_overflow"],
}
const TRIAL_FAVORED_TAGS: Dictionary = {
	"one_hp_asura": ["exec", "clash", "echo"],
	"parry_master": ["clash", "wave", "exec"],
	"echo_puppeteer": ["echo", "switch"],
	"blade_tempest": ["switch", "echo", "wave"],
	"iron_discipline": ["exec", "clash", "wave"],
	"pawn_addict": ["clash", "exec", "hazard"],
}

const BOON_RARITY := {
	"dash_mark": "common",
	"blood_frenzy": "rare",
	"chain_execute": "epic",
	"crescent_combo": "rare",
	"blade_parry": "common",
	"phantom_echo": "epic",
	"aerial_executioner": "rare",
	"crimson_pact": "rare",
	"soul_siphon": "common",
	"execution_frenzy": "rare",
	"parry_shockwave": "rare",
	"blood_ledger": "epic",
	"quickdraw_mastery": "common",
	"soul_aegis": "rare",
	"void_step": "rare",
	"shatter_blow": "common",
	"crimson_nova": "epic",
	"shadow_clone": "epic",
	"reaper_harvest": "rare",
	"ember_trail": "common",
	"abyssal_surge": "epic",
	"blood_chalice_boost": "rare",
	"mirror_counter": "epic",
	"xmas_frost_echo": "rare",
	"xmas_krampus_lash": "rare",
	"xmas_mistletoe_pact": "epic"
}

static func get_boon_tags(boon_id: String) -> Array:
	return ARCHETYPES.get(boon_id, [])

static func get_boon_rarity(boon_id: String) -> String:
	for d in DUO_BOONS:
		if String(d["id"]) == boon_id:
			return "duo"
	return String(BOON_RARITY.get(boon_id, "common"))

static func get_rarity_badge(rarity: String) -> String:
	match rarity:
		"duo":
			return "双神"
		"epic":
			return "史诗"
		"rare":
			return "稀有"
		_:
			return "普通"

static func pick_three(owned: Dictionary, exclude_ids: Array = [], miss_streak: int = 0, trial_id: String = "") -> Array:
	var banned: Array = TRIAL_BANNED_BOONS.get(trial_id, [])
	var favored_tags: Array = TRIAL_FAVORED_TAGS.get(trial_id, [])
	var owned_tag_counts: Dictionary = {}
	for oid in owned.keys():
		for t in ARCHETYPES.get(String(oid), []):
			owned_tag_counts[t] = int(owned_tag_counts.get(t, 0)) + 1

	var duo_pool: Array = []
	for d in DUO_BOONS:
		if owned.has(d["id"]) or exclude_ids.has(d["id"]) or is_duo_banned_in_trial(d, trial_id):
			continue
		var reqs: Array = d["requires"]
		if owned.has(reqs[0]) and owned.has(reqs[1]):
			duo_pool.append(d)
	RunRng.shuffle_array(RunRng.loot(), duo_pool)

	var pool: Array = []
	var weights: Array = []
	var key_pool: Array = []
	for b in BOONS:
		var bid := String(b["id"])
		if owned.has(bid) or exclude_ids.has(bid) or banned.has(bid):
			continue
		var is_key := get_unlocked_duo_hint(bid, owned, trial_id) != ""
		var w := 1.0
		if is_key:
			w = 3.2
			key_pool.append(b)
		else:
			var best_depth := 0
			for t in ARCHETYPES.get(bid, []):
				best_depth = maxi(best_depth, int(owned_tag_counts.get(t, 0)))
			if best_depth > 0:
				w = 1.0 + minf(float(best_depth) * 0.55, 1.80)
		var rar: String = get_boon_rarity(bid)
		if rar == "common":
			w *= 1.05
		elif rar == "epic":
			var epic_synergy: int = 0
			for t in ARCHETYPES.get(bid, []):
				epic_synergy = maxi(epic_synergy, int(owned_tag_counts.get(t, 0)))
			w *= (1.15 if epic_synergy >= 2 else 0.85)
		for ft in favored_tags:
			if ARCHETYPES.get(bid, []).has(ft):
				w *= 1.45
				break
		pool.append(b)
		weights.append(w)

	# Partial fallback: keep non-excluded cards first, only backfill from excluded if <3
	if duo_pool.size() + pool.size() < 3 and exclude_ids.size() > 0:
		for b_ex in BOONS:
			var ex_id := String(b_ex["id"])
			if not owned.has(ex_id) and exclude_ids.has(ex_id) and not banned.has(ex_id):
				pool.append(b_ex)
				weights.append(0.35)

	var result: Array = []
	if duo_pool.size() > 0:
		result.append(duo_pool[0])
	elif miss_streak >= 2 and key_pool.size() > 0:
		RunRng.shuffle_array(RunRng.loot(), key_pool)
		var pity_pick: Dictionary = key_pool[0]
		result.append(pity_pick)
		var idx := pool.find(pity_pick)
		if idx >= 0:
			pool.remove_at(idx)
			weights.remove_at(idx)

	while result.size() < 3 and pool.size() > 0:
		result.append(_weighted_pop(pool, weights))

	if result.size() < 3:
		var fb: Array = FALLBACK_BOONS.duplicate()
		RunRng.shuffle_array(RunRng.loot(), fb)
		for item in fb:
			if result.size() >= 3:
				break
			if trial_id == "one_hp_asura" and String(item.get("id", "")) == "fallback_vitality":
				var asura_item: Dictionary = item.duplicate()
				asura_item["desc"] = "【一血修罗转化】立刻获得 +1 护命魂珠（上限 2），且本局暴击伤害倍率额外 +20%。"
				result.append(asura_item)
			else:
				result.append(item)
	return result
