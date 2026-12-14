class_name CodexData
extends RefCounted

const ACHIEVEMENTS := [
	{"id": "first_exec", "name": "初次斩魂", "name_en": "First Soul Execute", "desc": "成功发动 1 次斩魂处决", "desc_en": "Perform 1 Soul Execution", "category": "战斗", "category_en": "Combat"},
	{"id": "slayer_100", "name": "百人斩", "name_en": "Centurion Slayer", "desc": "累计击杀 100 名深渊敌怪", "desc_en": "Slay 100 abyssal foes in total", "category": "战斗", "category_en": "Combat"},
	{"id": "parry_master", "name": "御剑大师", "name_en": "Blade Deflector", "desc": "累计完成 15 次劈箭/魔弹弹反", "desc_en": "Deflect 15 arrows or spells in total", "category": "战斗", "category_en": "Combat"},
	{"id": "posture_king", "name": "破韧宗师", "name_en": "Posture Breaker", "desc": "击破任意 Boss 的魂韧条并触发阶段处决", "desc_en": "Break any Boss posture bar and trigger a phase execute", "category": "首领", "category_en": "Boss"},
	{"id": "debt_cleared", "name": "血债清偿者", "name_en": "Debt Settled", "desc": "在血债透支状态下成功清偿血债", "desc_en": "Repay a Blood Debt while in overdraft", "category": "血契", "category_en": "Pact"},
	{"id": "pawn_client", "name": "血契当铺常客", "name_en": "Pawnshop Regular", "desc": "在血契当铺签下 1 份恶魔契约", "desc_en": "Sign 1 demonic contract at the Blood Pawnshop", "category": "血契", "category_en": "Pact"},
	{"id": "abyss_victor", "name": "深渊征服者", "name_en": "Abyss Conqueror", "desc": "首次通关第三幕击败虚空审判者", "desc_en": "Clear Act 3 and defeat the Void Arbiter", "category": "首领", "category_en": "Boss"},
	{"id": "heat_walker", "name": "业火行者", "name_en": "Heat Walker", "desc": "在业火协议 Heat 3 及以上通关", "desc_en": "Clear a run at Heat 3 or higher", "category": "挑战", "category_en": "Challenge"},
	{"id": "endless_loop", "name": "无尽轮回者", "name_en": "Endless Looper", "desc": "踏入深渊无尽轮回 Loop 2", "desc_en": "Enter Endless Loop 2", "category": "挑战", "category_en": "Challenge"},
	{"id": "mirror_slayer", "name": "镜渊弑神者", "name_en": "Mirror Deicide", "desc": "击败隐藏第四幕真结局 Boss「镜渊自我」", "desc_en": "Defeat the secret Act 4 True Ending Boss, Mirror Self", "category": "首领", "category_en": "Boss"},
	{"id": "style_sss", "name": "苍穹绝响", "name_en": "Apex Style SSS", "desc": "在实战中将连击风格评级提升至最高阶 SSS", "desc_en": "Reach the maximum SSS Style Rank in combat", "category": "战斗", "category_en": "Combat"},
	{"id": "blood_trial", "name": "血契试炼者", "name_en": "Blood Challenger", "desc": "击打宿命血碑并在 14 秒内征服血试清场", "desc_en": "Strike the Blood Monolith and clear the trial within 14s", "category": "挑战", "category_en": "Challenge"},
	{"id": "twin_harmony", "name": "双生圆满", "name_en": "Twin Harmony", "desc": "单局同时拥有 2 个及以上金色双生共鸣", "desc_en": "Hold 2 or more Gold Duo Resonances in a single run", "category": "构筑", "category_en": "Build"},
	{"id": "symphony_clear", "name": "暗渊交响", "name_en": "Abyss Symphony", "desc": "在任意业火契约激活状态下击败任意 Boss", "desc_en": "Defeat any Boss with at least one Heat Pact active", "category": "挑战", "category_en": "Challenge"},
	{"id": "trial_conqueror", "name": "试炼征服者", "name_en": "Trial Conqueror", "desc": "在任意非标准挑战试炼下通关第三幕", "desc_en": "Clear Act 3 under any non-standard Challenge Trial", "category": "挑战", "category_en": "Challenge"},
	{"id": "void_gambler", "name": "虚空赌徒", "name_en": "Void Gambler", "desc": "踏入分支传送门【银门 · 虚空祭坛】完成血魂祭献", "desc_en": "Enter the Silver Portal (Void Altar) and complete an offering", "category": "探索", "category_en": "Explore"},
	{"id": "hunter_bane", "name": "暗渊猎手", "name_en": "Abyss Hunter", "desc": "拼刀破猎「影缚猎犬」或在空中打断「血钟司祭」咏唱", "desc_en": "Clash-break a Shadow Hound or air-interrupt a Blood Cantor", "category": "战斗", "category_en": "Combat"},
	{"id": "phase2_breaker", "name": "绝境破招", "name_en": "Phase-2 Breaker", "desc": "在任意 Boss 二阶段成功发动近战拼刀触发二阶破招", "desc_en": "Trigger a melee Clash Break during any Boss Phase 2", "category": "首领", "category_en": "Boss"},
	{"id": "grand_armory", "name": "神兵终觉", "name_en": "Grand Armory", "desc": "将任意一把神兵的精通等级提升至最高阶 Lv.4", "desc_en": "Reach max Mastery Lv.4 on any weapon", "category": "构筑", "category_en": "Build"},
	{"id": "shadow_finale", "name": "暗影终章", "name_en": "Shadow Finale", "desc": "在任意业火契约或挑战试炼下击败隐藏真结局「镜渊自我」", "desc_en": "Defeat Mirror Self with any Heat Pact or Challenge Trial active", "category": "挑战", "category_en": "Challenge"},
	{"id": "mirror_gambler", "name": "镜渊豪赌", "name_en": "Mirror High-Roller", "desc": "踏入分支传送门【紫门 · 镜渊赌约】并征服裂隙清场", "desc_en": "Enter the Violet Portal (Mirror Wager) and clear the rift", "category": "探索", "category_en": "Explore"},
	{"id": "abyss_ascendant", "name": "深渊登神", "name_en": "Abyss Ascendant", "desc": "携带至少 4 枚血月遗物通关第三幕，或踏入无尽轮回 Loop 3", "desc_en": "Clear Act 3 with 4+ Blood Relics, or reach Endless Loop 3", "category": "挑战", "category_en": "Challenge"},
	{"id": "seven_blades", "name": "七兵宗师", "name_en": "Seven-Blade Master", "desc": "将第七神兵「噬渊战斧」精通升至 Lv.3，或持斧击败任意 Boss", "desc_en": "Reach Mastery Lv.3 on Abyss Cleaver, or slay any Boss with it", "category": "构筑", "category_en": "Build"},
	{"id": "compound_liquidator", "name": "复利清算者", "name_en": "Compound Liquidator", "desc": "在 Lv.2 复利血契激活状态下成功清偿血债", "desc_en": "Repay Blood Debt while Compound Pact Lv.2 is active", "category": "血契", "category_en": "Pact"},
	{"id": "triple_crescendo", "name": "三连斩渊", "name_en": "Triple Crescendo", "desc": "在实战中触发一次「三连斩渊 · 镜渊刹那」三连拼刀终结", "desc_en": "Trigger a Triple Clash finisher in combat", "category": "战斗", "category_en": "Combat"},
	{"id": "blind_chronos", "name": "盲目时徒", "name_en": "Blind Chronos", "desc": "单局同时签订《典当视力》与《典当时间》并通关第三幕或第四幕", "desc_en": "Sign both Pawn Sight & Pawn Time and clear Act 3 or Act 4", "category": "血契", "category_en": "Pact"},
	{"id": "silent_bell", "name": "寂静霜铃", "name_en": "Silent Frost Bell", "desc": "在圣诞特别版中单局完成 8 次雪橇铃弹反或拼刀", "desc_en": "Land 8 sleigh-bell parries or melee clashes in a single Christmas run", "category": "圣夜", "category_en": "Xmas"},
	{"id": "naughty_list", "name": "顽皮名单之首", "name_en": "Top of Naughty List", "desc": "开启【顽皮清单】业火协议并击败任意圣诞 Boss", "desc_en": "Defeat any Christmas Boss with the Naughty List Heat Pact active", "category": "圣夜", "category_en": "Xmas"},
	{"id": "crimson_eve", "name": "猩红平安夜", "name_en": "Crimson Silent Eve", "desc": "开启【平安夜神秘礼盒】并完成一次圣诞通关", "desc_en": "Open a Silent Night Mystery Gift and clear a Christmas run", "category": "圣夜", "category_en": "Xmas"},
	{"id": "zero_thaw", "name": "永冻不化", "name_en": "Zero Thaw", "desc": "开启【严冬寒夜】业火协议通关第三幕或极夜雪橇连战", "desc_en": "Clear Act 3 or Sleigh Boss Rush with Bitter Winter Heat Pact active", "category": "圣夜", "category_en": "Xmas"}
]

const LORE_ENTRIES := [
	"【七圣夜神兵】胡桃夹子重剑 / 霜晶双刃 / 糖果巨镰 / 圣诞彩带锁镰 / 礼炮铳刃 / 星光冰枪 / 冬伐霜斧（完美保留原版手感帧数据）。",
	"【永夜降诞四王】坎卜斯霜骨王 → 寒冬胡桃夹子祭司 → 凛冬圣诞魔君 → 隐藏真结局「霜镜暗影猎手」。全员保留精准拼刀窗与破韧处决！",
	"【典当狂徒 v40.2】七神兵 Lv.4 终极觉醒 × 15 对金色双生共鸣 × 复利血契 Lv.2 × 三连斩渊拼刀 × 残像剪影线 × 五契约当铺与焦黑当票 × 14 遗物 × 12 词缀 × 26 成就。"
]

const LORE_ENTRIES_EN := [
	"[Seven Silent Night Weapons] Nutcracker Greatsword / Frost Twinblades / Candy Scythe / Ribbon Kusarigama / Cracker Gunblade / Starlight Lance / Winter Cleaver (identical frame data).",
	"[Silent Night Bosses] Krampus Bone King -> Nutcracker Cantor -> Winter Krampus Lord -> Secret True Ending: Frost Mirror Hunter. Full clash windows & posture executes preserved!",
	"[Pawn Addict v40.2] 7 Lv.4 Awakened Weapons x 15 Gold Duo Resonances x Compound Pact Lv.2 x Triple Clash Finisher x Echo Silhouettes x 5 Pawn Contracts x 14 Relics x 12 Affixes x 26 Achievements."
]

static func _is_en() -> bool:
	return SettingsManager.get("language") == "en"

static func get_achievement_name(ach: Dictionary) -> String:
	if _is_en():
		return String(ach.get("name_en", ach.get("name", "")))
	return String(ach.get("name", ""))

static func get_achievement_desc(ach: Dictionary) -> String:
	if _is_en():
		return String(ach.get("desc_en", ach.get("desc", "")))
	return String(ach.get("desc", ""))

static func get_achievement_category(ach: Dictionary) -> String:
	if _is_en():
		return String(ach.get("category_en", ach.get("category", "")))
	return String(ach.get("category", ""))

static func get_lore_entries() -> Array:
	return LORE_ENTRIES_EN if _is_en() else LORE_ENTRIES
