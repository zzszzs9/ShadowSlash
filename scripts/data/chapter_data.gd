class_name ChapterData
extends RefCounted

const SHARD_NAMES := {
	1: "记忆残片 I · 焦黑的当票",
	2: "记忆残片 II · 碎裂的镜片",
	3: "记忆残片 III · 褪色的婚戒",
}

const SHARD_WHISPERS := {
	1: "“以吾血肉与姓名，换她再睁一次眼。”",
	2: "“当铺收走了温度，镜里只剩提刀的影。”",
	3: "“别再为我签契了……忘了我，活下去。”",
}

const BOSS_NARRATIVE := {
	"boss": {
		"title": "骸骨领主 · 瓦尔戈斯",
		"title_p2": "骸骨领主 · 瓦尔戈斯 [狂暴]",
		"intro": "“当票的焦味……又一个抵押肉身的蠢货。”",
		"phase2": "“既签血契，便拿你的枯骨来填王座！”",
		"devour": "“这股噬魂的贪念……你比我更像债奴！”",
		"death": "“债未清前，谁都走不出这地牢……”",
	},
	"necromancer": {
		"title": "血月祭司 · 莫尔甘",
		"title_p2": "血月祭司 · 莫尔甘 [狂暴]",
		"intro": "“血月照见你的虚血——多甜美的债息。”",
		"phase2": "“血月既满，连你抵押的余温一并收走！”",
		"devour": "“住手……别把我的血也算进你的债里！”",
		"death": "“你以为在偿债？你只是在喂饱镜渊……”",
	},
	"abyss_lord": {
		"title": "虚空审判者 · 终焉领主",
		"title_p2": "虚空审判者 · 终焉领主 [狂暴]",
		"intro": "“违约的空壳，你的血债已逾期千年。”",
		"phase2": "“虚空裁决——连你的影子都将背叛你！”",
		"devour": "“竟敢反噬执刑者……你的执念何其丑陋。”",
		"death": "“我不过是收账人，去镜中见债主吧……”",
	},
	"mirror_self": {
		"title": "镜渊双生 · 暗影自我",
		"title_p2": "镜渊双生 · 暗影自我 [血契]",
		"intro": "“你典当了一切，却唯独忘不掉我。”",
		"phase2": "“你烧掉的当票与誓言，全在我的刃上！”",
		"devour": "“痛吗？斩在我身上的，都是你欠她的。”",
		"death": "“镜碎了……去吧，把名字还给自己。”",
	},
}

const ENDING_EPILOGUES := {
	"normal_main": "判官已陨，可你心底的当票仍未焚尽。",
	"normal_sub": "血债未清，深渊会在下一场轮回等你。",
	"true_main": "镜渊崩碎，所有典当的余温尽数归还。",
	"true_sub": "血契燃尽，这一次，你以自己的名字醒来。",
}

const CAMPAIGN_ROOMS := [
	# ================= ACT 1: 幽暗地牢 (3 Normal + 1 Boss) =================
	{
		"act": 1,
		"is_boss": false,
		"name": "第一章 · 幽暗入口",
		"layout": "classic",
		"hint": "提示：跳起可劈落头顶魂火吊灯砸晕敌人（注意躲避内圈余波）！",
		"spawns": [
			{"type": "skeleton", "x": 420, "y": 290, "elite": false},
			{"type": "skeleton", "x": 510, "y": 290, "elite": false},
			{"type": "archer", "x": 490, "y": 170, "elite": false},
			{"type": "eyeball", "x": 450, "y": 120, "elite": false},
		]
	},
	{
		"act": 1,
		"is_boss": false,
		"name": "第一章 · 血油长廊",
		"layout": "scrolling_gauntlet",
		"hint": "双屏横版长廊：斩碎血油火盆、劈倒石柱、断索落闸，一路横推！",
		"spawns": [
			{"type": "skeleton", "x": 390, "y": 290, "elite": false},
			{"type": "archer", "x": 540, "y": 180, "elite": false},
			{"type": "skeleton", "x": 710, "y": 290, "elite": true},
			{"type": "eyeball", "x": 860, "y": 135, "elite": false},
			{"type": "skeleton", "x": 960, "y": 290, "elite": false},
			{"type": "archer", "x": 1110, "y": 170, "elite": false},
		]
	},
	{
		"act": 1,
		"is_boss": false,
		"name": "第一章 · 符文镜廊",
		"layout": "mirror_hall",
		"hint": "机关：两侧符文镜墙可反弹裂空剑气并增伤 +35%！",
		"spawns": [
			{"type": "skeleton", "x": 410, "y": 290, "elite": true},
			{"type": "archer", "x": 510, "y": 210, "elite": true},
			{"type": "eyeball", "x": 320, "y": 115, "elite": false},
		],
		"spawns_wave2": [
			{"type": "skeleton", "x": 540, "y": 290, "elite": true},
			{"type": "eyeball", "x": 220, "y": 120, "elite": true},
		]
	},
	{
		"act": 1,
		"is_boss": true,
		"name": "第一章 Boss · 王座废墟",
		"layout": "boss_arena",
		"hint": "Boss 战：两侧吊灯可劈落削韧打爆发！",
		"spawns": [
			{"type": "boss", "x": 490, "y": 270, "elite": false}
		]
	},
	# ================= ACT 2: 血月古堡 (3 Normal + 1 Boss) =================
	{
		"act": 2,
		"is_boss": false,
		"name": "第二章 · 血月镜渊",
		"layout": "mirror_hall",
		"hint": "血月古堡：镜墙剑气折射 + 幽影双波伏击！",
		"spawns": [
			{"type": "wraith", "x": 430, "y": 180, "elite": false},
			{"type": "archer", "x": 520, "y": 210, "elite": true},
			{"type": "skeleton", "x": 420, "y": 290, "elite": true},
		],
		"spawns_wave2": [
			{"type": "shadow_hound", "x": 540, "y": 290, "elite": true},
			{"type": "eyeball", "x": 280, "y": 115, "elite": true},
		]
	},
	{
		"act": 2,
		"is_boss": false,
		"name": "第二章 · 猩红悬桥",
		"layout": "crumbling_bridge",
		"hint": "立体战场：击落悬桥上的血月幽影与重甲骷髅！",
		"spawns": [
			{"type": "skeleton", "x": 96, "y": 224, "elite": true},
			{"type": "wraith", "x": 480, "y": 145, "elite": false},
			{"type": "archer", "x": 540, "y": 210, "elite": true},
		],
		"spawns_wave2": [
			{"type": "shield_knight", "x": 544, "y": 225, "elite": false},
			{"type": "wraith", "x": 250, "y": 140, "elite": true},
		]
	},
	{
		"act": 2,
		"is_boss": false,
		"name": "第二章 · 猩红大圣堂",
		"layout": "scrolling_cathedral",
		"hint": "双屏大圣堂：劈倒石柱可瞬间击碎盾卫护盾，断索铁闸斩首精英！",
		"spawns": [
			{"type": "skeleton", "x": 350, "y": 290, "elite": true},
			{"type": "wraith", "x": 520, "y": 165, "elite": false},
			{"type": "shield_knight", "x": 660, "y": 290, "elite": false},
			{"type": "archer", "x": 1120, "y": 214, "elite": true},
			{"type": "shield_knight", "x": 1060, "y": 290, "elite": true},
		],
		"spawns_wave2": [
			{"type": "blood_cantor", "x": 680, "y": 135, "elite": false},
			{"type": "shadow_hound", "x": 960, "y": 290, "elite": true},
		]
	},
	{
		"act": 2,
		"is_boss": true,
		"name": "第二章 Boss · 血月祭坛",
		"layout": "boss_arena",
		"hint": "第二幕 Boss：善用高台追击与两侧魂火吊灯！",
		"spawns": [
			{"type": "necromancer", "x": 480, "y": 170, "elite": false}
		]
	},
	# ================= ACT 3: 虚空深渊 (3 Normal + 1 Boss) =================
	{
		"act": 3,
		"is_boss": false,
		"name": "第三章 · 深渊长廊",
		"layout": "scrolling_gauntlet",
		"hint": "双屏深渊回廊：利用石柱破盾、血油火盆清杂、铁闸重创符文师！",
		"spawns": [
			{"type": "shield_knight", "x": 410, "y": 290, "elite": false},
			{"type": "runemancer", "x": 580, "y": 135, "elite": false},
			{"type": "wraith", "x": 760, "y": 170, "elite": false},
			{"type": "shield_knight", "x": 960, "y": 290, "elite": true},
			{"type": "runemancer", "x": 1100, "y": 135, "elite": true},
		],
		"spawns_wave2": [
			{"type": "shield_knight", "x": 700, "y": 290, "elite": true},
			{"type": "runemancer", "x": 920, "y": 125, "elite": true},
		]
	},
	{
		"act": 3,
		"is_boss": false,
		"name": "第三章 · 虚空断层",
		"layout": "mirror_hall",
		"hint": "虚空镜渊：弹反符文弹幕与镜墙剑气共振！",
		"spawns": [
			{"type": "runemancer", "x": 480, "y": 130, "elite": true},
			{"type": "shield_knight", "x": 450, "y": 290, "elite": true},
			{"type": "eyeball", "x": 300, "y": 115, "elite": true},
		],
		"spawns_wave2": [
			{"type": "blood_cantor", "x": 240, "y": 130, "elite": true},
			{"type": "shadow_hound", "x": 540, "y": 290, "elite": true},
		]
	},
	{
		"act": 3,
		"is_boss": false,
		"name": "第三章 · 终焉圣殿",
		"layout": "scrolling_cathedral",
		"hint": "终极双屏圣殿：借地刺、石柱与铁闸粉碎精锐防线，直面虚空审判者！",
		"spawns": [
			{"type": "shield_knight", "x": 380, "y": 290, "elite": true},
			{"type": "runemancer", "x": 560, "y": 140, "elite": true},
			{"type": "wraith", "x": 740, "y": 165, "elite": true},
			{"type": "shield_knight", "x": 980, "y": 290, "elite": true},
			{"type": "archer", "x": 1120, "y": 185, "elite": true},
		],
		"spawns_wave2": [
			{"type": "blood_cantor", "x": 660, "y": 130, "elite": true},
			{"type": "shield_knight", "x": 860, "y": 290, "elite": true},
			{"type": "shadow_hound", "x": 1040, "y": 290, "elite": true},
		]
	},
	{
		"act": 3,
		"is_boss": true,
		"name": "第三章 终极 Boss · 虚空王座",
		"layout": "abyss_throne",
		"hint": "终极 Boss：审判者会斩碎场地平台，注意闪避落雷与残像夹击！",
		"spawns": [
			{"type": "abyss_lord", "x": 480, "y": 160, "elite": false}
		]
	}
]

# True Branch Variant Pool: Memory Rift (awards 1 Memory Shard per Act!)
const MEMORY_RIFT_ROOMS := {
	1: {
		"act": 1,
		"is_boss": false,
		"name": "【秘境分支】记忆裂隙 · 焦黑当铺残影",
		"layout": "mirror_hall",
		"hint": "击败裂隙守卫，夺回【记忆残片 I · 焦黑的当票】！",
		"spawns": [
			{"type": "skeleton", "x": 430, "y": 290, "elite": true},
			{"type": "wraith", "x": 510, "y": 160, "elite": false},
		],
		"spawns_wave2": [
			{"type": "archer", "x": 520, "y": 210, "elite": true},
			{"type": "eyeball", "x": 280, "y": 115, "elite": true},
		]
	},
	2: {
		"act": 2,
		"is_boss": false,
		"name": "【秘境分支】记忆裂隙 · 破碎镜廊",
		"layout": "crumbling_bridge",
		"hint": "击败裂隙守卫，夺回【记忆残片 II · 碎裂的镜片】！",
		"spawns": [
			{"type": "wraith", "x": 440, "y": 150, "elite": true},
			{"type": "shield_knight", "x": 544, "y": 225, "elite": false},
		],
		"spawns_wave2": [
			{"type": "wraith", "x": 260, "y": 145, "elite": true},
			{"type": "runemancer", "x": 490, "y": 135, "elite": false},
		]
	},
	3: {
		"act": 3,
		"is_boss": false,
		"name": "【秘境分支】记忆裂隙 · 褪色誓约",
		"layout": "classic",
		"hint": "击败裂隙守卫，夺回【记忆残片 III · 褪色的婚戒】！",
		"spawns": [
			{"type": "shield_knight", "x": 420, "y": 290, "elite": true},
			{"type": "runemancer", "x": 510, "y": 135, "elite": true},
		],
		"spawns_wave2": [
			{"type": "wraith", "x": 310, "y": 150, "elite": true},
			{"type": "shield_knight", "x": 540, "y": 290, "elite": true},
		]
	}
}

# True Branch Variant Pool: Soul Vault (rapid treasure wave -> +30 Bonus Souls!)
const SOUL_VAULT_ROOMS := {
	1: {
		"act": 1,
		"is_boss": false,
		"name": "【金库分支】魂火宝库 · 贪婪地窖",
		"layout": "classic",
		"hint": "魂火宝库：清剿双波守财奴，斩获 +30 额外灵魂！",
		"spawns": [
			{"type": "skeleton", "x": 380, "y": 290, "elite": false},
			{"type": "skeleton", "x": 480, "y": 290, "elite": false},
			{"type": "eyeball", "x": 440, "y": 120, "elite": false},
		],
		"spawns_wave2": [
			{"type": "skeleton", "x": 530, "y": 290, "elite": true},
			{"type": "archer", "x": 490, "y": 170, "elite": true},
		]
	},
	2: {
		"act": 2,
		"is_boss": false,
		"name": "【金库分支】魂火宝库 · 血月藏室",
		"layout": "mirror_hall",
		"hint": "魂火宝库：清剿双波血月守卫，斩获 +30 额外灵魂！",
		"spawns": [
			{"type": "wraith", "x": 420, "y": 165, "elite": false},
			{"type": "archer", "x": 510, "y": 210, "elite": true},
			{"type": "eyeball", "x": 300, "y": 115, "elite": false},
		],
		"spawns_wave2": [
			{"type": "wraith", "x": 530, "y": 150, "elite": true},
			{"type": "skeleton", "x": 440, "y": 290, "elite": true},
		]
	},
	3: {
		"act": 3,
		"is_boss": false,
		"name": "【金库分支】魂火宝库 · 虚空秘藏",
		"layout": "crumbling_bridge",
		"hint": "魂火宝库：清剿双波虚空守卫，斩获 +30 额外灵魂！",
		"spawns": [
			{"type": "runemancer", "x": 460, "y": 135, "elite": false},
			{"type": "wraith", "x": 380, "y": 160, "elite": true},
		],
		"spawns_wave2": [
			{"type": "shield_knight", "x": 544, "y": 225, "elite": true},
			{"type": "runemancer", "x": 270, "y": 130, "elite": true},
		]
	}
}

const SECRET_ACT4_ROOM := {
	"act": 4,
	"is_boss": true,
	"name": "隐藏第四幕 · 镜渊自我战",
	"layout": "mirror_hall",
	"hint": "真结局 Boss：暗影自我会复刻你的剑气、残像与血契！弹反其血月剑气可重创魂韧！",
	"spawns": [
		{"type": "mirror_self", "x": 490, "y": 280, "elite": true}
	]
}

const ENDLESS_LAWS := {
	2: {"name": "血月潮汐", "desc": "敌攻速 +15% · 灵魂产出 +20%", "soul_mult": 1.20},
	3: {"name": "镜渊碎界", "desc": "全房间常驻镜壁折射 · 灵魂产出 +40%", "soul_mult": 1.40},
	4: {"name": "永夜深渊", "desc": "法则全叠层 · 灵魂产出 +65%", "soul_mult": 1.65},
	5: {"name": "终焉回响", "desc": "全法则极致共振 · 灵魂产出 +95%", "soul_mult": 1.95},
}

const BOSS_RUSH_ROOMS := [
	{
		"act": 1, "is_boss": true, "name": "【四王连战 1/4】骸骨领主 · 瓦尔戈斯",
		"layout": "boss_arena", "hint": "连战第一关：击败骸骨领主 · 瓦尔戈斯！",
		"spawns": [{"type": "boss", "x": 490, "y": 280, "elite": true}]
	},
	{
		"act": 2, "is_boss": true, "name": "【四王连战 2/4】血月祭司 · 莫尔甘",
		"layout": "boss_arena", "hint": "连战第二关：击碎血月祭司的骸骨法阵！",
		"spawns": [{"type": "necromancer", "x": 490, "y": 270, "elite": true}]
	},
	{
		"act": 3, "is_boss": true, "name": "【四王连战 3/4】虚空审判者 · 终焉领主",
		"layout": "boss_arena", "hint": "连战第三关：斩断虚空审判者的深渊王座！",
		"spawns": [{"type": "abyss_lord", "x": 490, "y": 270, "elite": true}]
	},
	{
		"act": 4, "is_boss": true, "name": "【四王连战 4/4】镜渊双生 · 暗影自我",
		"layout": "mirror_hall", "hint": "终极连战：在镜渊之中战胜与你同源的暗影！",
		"spawns": [{"type": "mirror_self", "x": 490, "y": 280, "elite": true}]
	},
	{
		"act": 2, "is_boss": true, "name": "【终极加演 · 双王协奏】血月审讯庭",
		"layout": "boss_arena", "hint": "骸骨领主与黑渊讨债人双王夹击！击败双王赢取终极桂冠！",
		"spawns": [{"type": "boss", "x": 500, "y": 280, "elite": true}, {"type": "wraith", "x": 410, "y": 185, "elite": true}]
	}
]
