extends Node2D

# Blood-Debt Bounty Target (血债讨伐者 · 血印猎物):
# Pulsing crimson-gold halo above a marked enemy; slaying or executing it immediately heals +18 HP,
# clears 100% pending Blood Debt & Rally HP into real HP, and awards +8 bonus souls!
var _claimed: bool = false
var _diamond: Polygon2D
var _ring: Line2D
var _tag: Label

func _ready() -> void:
	z_index = 18
	position = Vector2(0.0, -46.0)

	_diamond = Polygon2D.new()
	_diamond.polygon = PackedVector2Array([
		Vector2(0.0, -7.0),
		Vector2(5.5, 0.0),
		Vector2(0.0, 7.0),
		Vector2(-5.5, 0.0),
	])
	_diamond.color = Color(1.0, 0.22, 0.34, 0.95)
	_diamond.material = CombatJuice.get_additive_material()
	add_child(_diamond)

	_ring = Line2D.new()
	_ring.width = 1.6
	_ring.default_color = Color(1.0, 0.80, 0.28, 0.85)
	_ring.material = CombatJuice.get_additive_material()
	var pts := PackedVector2Array()
	for i in range(13):
		var a := float(i) * TAU / 12.0
		pts.append(Vector2(cos(a) * 9.0, sin(a) * 9.0))
	_ring.points = pts
	add_child(_ring)

	_tag = Label.new()
	_tag.text = "血印猎物"
	_tag.position = Vector2(-22.0, -22.0)
	_tag.add_theme_font_size_override("font_size", 9)
	_tag.add_theme_color_override("font_color", Color(1.0, 0.42, 0.48))
	_tag.add_theme_color_override("font_outline_color", Color(0.10, 0.02, 0.04))
	_tag.add_theme_constant_override("outline_size", 2)
	add_child(_tag)

func _physics_process(_delta: float) -> void:
	if _claimed:
		return
	var parent := get_parent()
	if not is_instance_valid(parent):
		return
	var t := Time.get_ticks_msec() * 0.001
	position.y = -34.0 + sin(t * 5.2) * 3.0
	_diamond.rotation = sin(t * 3.5) * 0.25
	_ring.scale = Vector2.ONE * (0.92 + sin(t * 6.0) * 0.12)

	var is_dead := bool(parent.get("_is_dead")) if ("_is_dead" in parent) else false
	if is_dead:
		on_host_killed((parent as Node2D).global_position)

func on_host_killed(pos: Vector2) -> void:
	if _claimed:
		return
	_claimed = true
	_reward_bounty(pos)

func _reward_bounty(pos: Vector2) -> void:
	var effects := get_tree().get_first_node_in_group("effects_layer")
	var p := get_tree().get_first_node_in_group("player")
	CombatJuice.bonus_souls += 8
	CombatJuice.play_sfx("debt_clear", 0.06, -1.0)
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(pos, 10.0, 96.0, Color(1.0, 0.28, 0.40, 0.96), 0.30, effects, 4.2, 1.0)
		CombatJuice.spawn_hit_sparks(pos, Vector2.UP, Color(1.0, 0.84, 0.32), 20, effects)
		CombatJuice.spawn_callout(pos + Vector2(0.0, -24.0), "✦ 血印猎杀! +18血 偿清血债 +8魂", Color(1.0, 0.82, 0.30), effects)
	if is_instance_valid(p):
		if p.has_method("claim_blood_bounty_reward"):
			p.claim_blood_bounty_reward(effects)
	visible = false
