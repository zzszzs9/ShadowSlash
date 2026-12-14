extends Node2D

var velocity: Vector2 = Vector2(-180, 0)
var damage: int = 13
var lifetime: float = 3.2
var _destroyed: bool = false
var _sprite: Sprite2D

var _player_ref: Node2D = null

func _ready() -> void:
	add_to_group("enemy_projectiles")
	var proj_mult := 1.0
	if CombatJuice.has_endless_affix("temporal_rift"):
		proj_mult *= 1.22
	if CombatJuice.has_endless_affix("affix_blood_frenzy"):
		proj_mult *= 1.12
	if CombatJuice.pawn_time_active:
		proj_mult *= 1.18
	velocity *= proj_mult
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/blood_orb.png")
	_sprite.scale = Vector2(1.2, 1.2)
	_sprite.z_index = 23
	add_child(_sprite)

func _disable_and_free() -> void:
	_destroyed = true
	set_physics_process(false)
	visible = false
	if is_in_group("enemy_projectiles"):
		remove_from_group("enemy_projectiles")
	if is_in_group("hijacked_echo_proj"):
		remove_from_group("hijacked_echo_proj")
	queue_free()

func _physics_process(delta: float) -> void:
	if _destroyed:
		return
	position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0 or position.x < -24.0 or position.x > CombatJuice.arena_right_x + 24.0 or position.y < -24.0 or position.y > 368.0:
		_disable_and_free()
		return

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if is_instance_valid(player):
		if global_position.distance_to(player.global_position) <= 13.0:
			if player.has_method("take_damage"):
				player.take_damage(damage, Vector2(signf(velocity.x) * 115.0, -75.0))
			_disable_and_free()

func parry_destroy(effects_parent: Node) -> void:
	if _destroyed:
		return
	_destroyed = true
	set_physics_process(false)
	visible = false
	if is_in_group("enemy_projectiles"):
		remove_from_group("enemy_projectiles")
	if is_in_group("hijacked_echo_proj"):
		remove_from_group("hijacked_echo_proj")
	CombatJuice.play_sfx("parry_clang", 0.1, -2.0)
	CombatJuice.hitstop(0.032, 0.06)
	CombatJuice.shake(2.8, -velocity)
	CombatJuice.spawn_hit_sparks(global_position, -velocity, Color(1.0, 0.45, 0.65), 10, effects_parent)
	CombatJuice.spawn_callout(global_position, "劈碎魔弹!", Color(0.45, 0.98, 0.75), effects_parent)
	queue_free()
