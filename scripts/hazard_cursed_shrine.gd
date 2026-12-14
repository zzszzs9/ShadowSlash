extends Node2D

# Interactive Cursed Challenge Shrine (Loop 10 v22.0):
# Strike once during combat to trigger a 14s Blood Trial (spawns 2 elite foes;
# clearing all room enemies before the timer expires awards +45 Souls & +24 HP heal!).
signal cursed_trial_activated(origin: Vector2)

const SHRINE_TEX := preload("res://assets/sprites/prop_cursed_shrine.png")

var _triggered: bool = false
var _pulse_t: float = 0.0
var _sprite: Sprite2D
var _hint: Label

func _ready() -> void:
	add_to_group("damageable")
	add_to_group("cursed_shrines")
	z_index = 12

	_sprite = Sprite2D.new()
	_sprite.texture = SHRINE_TEX
	_sprite.position = Vector2(0.0, -22.0)
	add_child(_sprite)

	_hint = Label.new()
	_hint.text = "宿命血碑[击打开启血试]"
	_hint.position = Vector2(-46.0, -54.0)
	_hint.add_theme_font_size_override("font_size", 8)
	_hint.add_theme_color_override("font_color", Color(1.0, 0.38, 0.48, 0.94))
	add_child(_hint)

func get_hit_center() -> Vector2:
	return global_position + Vector2(0.0, -22.0)

func _process(delta: float) -> void:
	_pulse_t += delta
	if is_instance_valid(_sprite):
		if _triggered:
			_sprite.modulate = Color(0.50, 0.42, 0.54, 0.65)
		else:
			var g := 0.88 + sin(_pulse_t * 3.6) * 0.12
			_sprite.modulate = Color(1.0, g, g, 1.0)

func disarm_silent() -> void:
	if _triggered:
		return
	_triggered = true
	if is_in_group("damageable"):
		remove_from_group("damageable")
	if is_instance_valid(_hint):
		_hint.visible = false

func take_damage(_amount: int, _knockback: Vector2, _is_crit: bool = false) -> void:
	var tree := get_tree()
	if _triggered or tree == null or tree.get_nodes_in_group("enemies").is_empty():
		return
	_triggered = true
	if is_in_group("damageable"):
		remove_from_group("damageable")
	if is_instance_valid(_hint):
		_hint.visible = false

	var origin := get_hit_center()
	CombatJuice.play_sfx("bell_toll", 0.04, -1.5, false)
	CombatJuice.shake(5.5, Vector2(0.0, 1.0))
	CombatJuice.trigger_shockwave(origin, 0.045, 0.42)
	var ef := get_tree().get_first_node_in_group("effects_layer")
	CombatEventBus.on_hazard_triggered(origin, ef)
	if is_instance_valid(ef):
		CombatJuice.spawn_ring_wave(origin, 12.0, 130.0, Color(1.0, 0.22, 0.36, 0.94), 0.38, ef, 4.2, 1.0)
		CombatJuice.spawn_flash_light(origin, Color(1.0, 0.28, 0.42), 2.4, 2.4, 0.38, ef)
	cursed_trial_activated.emit(origin)
