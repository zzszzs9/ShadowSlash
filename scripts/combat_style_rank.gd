class_name CombatStyleRank
extends RefCounted

# Dynamic DMC-style Combat Style Rank (Loop 9 v21.0):
# Rewards attack variety (melee, air, switch, parry, clash, execute, hazard, skill)
# Ranks: 0="" | 1=D | 2=C | 3=B | 4=A | 5=S | 6=SS | 7=SSS
const TIER_THRESHOLDS := [0.0, 22.0, 52.0, 90.0, 138.0, 195.0, 265.0, 345.0]
const TIER_LETTERS := ["", "D", "C", "B", "A", "S", "SS", "SSS"]
const TIER_TITLES := ["", "初影", "噬刃", "血舞", "斩魂", "暗影领主", "血月修罗", "终焉死神"]
const TIER_COLORS := [
	Color(0.70, 0.72, 0.78),
	Color(0.76, 0.80, 0.88),
	Color(0.46, 0.88, 1.0),
	Color(0.42, 0.96, 0.68),
	Color(1.0, 0.82, 0.30),
	Color(1.0, 0.54, 0.22),
	Color(1.0, 0.28, 0.42),
	Color(1.0, 0.92, 0.42),
]

var score: float = 0.0
var tier: int = 0
var peak_tier: int = 0
var _idle_timer: float = 0.0
var _recent_tags: Array[String] = []

func reset() -> void:
	score = 0.0
	tier = 0
	peak_tier = 0
	_idle_timer = 0.0
	_recent_tags.clear()

func add_action(tag: String, base_points: float) -> bool:
	if base_points <= 0.0:
		return false
	var mult := 1.0
	if not _recent_tags.is_empty() and _recent_tags[_recent_tags.size() - 1] == tag:
		mult = 0.55
	elif not _recent_tags.has(tag):
		mult = 1.25
	_recent_tags.append(tag)
	if _recent_tags.size() > 3:
		_recent_tags.remove_at(0)
	var old_tier := tier
	score = minf(420.0, score + base_points * mult)
	_idle_timer = 0.0
	tier = _compute_tier(score)
	if tier > peak_tier:
		peak_tier = tier
	return tier > old_tier

func on_hurt() -> bool:
	var old_tier := tier
	if tier <= 0:
		return false
	var target_tier := maxi(0, tier - 2)
	score = float(TIER_THRESHOLDS[target_tier])
	tier = target_tier
	_idle_timer = 0.0
	return tier != old_tier

func tick(delta: float) -> bool:
	if score <= 0.0:
		return false
	_idle_timer += delta
	if _idle_timer < 2.2:
		return false
	var old_tier := tier
	var decay_rate := 16.0 + float(tier) * 5.5
	score = maxf(0.0, score - decay_rate * delta)
	tier = _compute_tier(score)
	return tier != old_tier

func _compute_tier(s: float) -> int:
	for i in range(TIER_THRESHOLDS.size() - 1, -1, -1):
		if s >= float(TIER_THRESHOLDS[i]):
			return i
	return 0

func get_letter() -> String:
	return String(TIER_LETTERS[clampi(tier, 0, TIER_LETTERS.size() - 1)])

func get_peak_letter() -> String:
	return String(TIER_LETTERS[clampi(peak_tier, 0, TIER_LETTERS.size() - 1)])

func get_title() -> String:
	return String(TIER_TITLES[clampi(tier, 0, TIER_TITLES.size() - 1)])

func get_color() -> Color:
	return TIER_COLORS[clampi(tier, 0, TIER_COLORS.size() - 1)]

func get_tier_progress() -> float:
	if tier <= 0:
		return 0.0
	if tier >= TIER_THRESHOLDS.size() - 1:
		return clampf((score - float(TIER_THRESHOLDS[tier])) / 75.0, 0.15, 1.0)
	var lo := float(TIER_THRESHOLDS[tier])
	var hi := float(TIER_THRESHOLDS[tier + 1])
	return clampf((score - lo) / maxf(1.0, hi - lo), 0.0, 1.0)

func get_speed_mult() -> float:
	if tier >= 7:
		return 1.14
	if tier >= 6:
		return 1.10
	if tier >= 5:
		return 1.06
	return 1.0

func get_soul_mult() -> float:
	if peak_tier >= 7:
		return 1.25
	if peak_tier >= 6:
		return 1.15
	if peak_tier >= 5:
		return 1.10
	return 1.0
