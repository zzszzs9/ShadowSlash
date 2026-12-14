extends Node2D

var direction: int = 1
var speed: float = 230.0
var damage: int = 14
var lifetime: float = 2.0
var _destroyed: bool = false
var _rect: ColorRect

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
	speed *= proj_mult
	_rect = ColorRect.new()
	_rect.position = Vector2(-8, -16)
	_rect.size = Vector2(16, 18)
	_rect.color = Color(0.75, 0.22, 0.95, 0.92)
	_rect.z_index = 23
	add_child(_rect)

func _disable_and_free() -> void:
	_destroyed = true
	set_physics_process(false)
	visible = false
	if is_in_group("enemy_projectiles"):
		remove_from_group("enemy_projectiles")
	queue_free()

func _physics_process(delta: float) -> void:
	if _destroyed:
		return
	position.x += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0 or position.x < -20.0 or position.x > CombatJuice.arena_right_x + 20.0:
		_disable_and_free()
		return
	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if is_instance_valid(player):
		if absf(player.global_position.x - global_position.x) <= 16.0 and absf(player.global_position.y - global_position.y) <= 20.0:
			var p_invuln := player.get("_invuln_timer") != null and float(player.get("_invuln_timer")) > 0.0
			var p_dead := player.get("hp") != null and int(player.get("hp")) <= 0
			if p_invuln or p_dead:
				return
			if player.has_method("take_damage"):
				player.take_damage(damage, Vector2(direction * 140.0, -120.0))
			_disable_and_free()

func parry_destroy(effects_parent: Node) -> void:
	if _destroyed:
		return
	_destroyed = true
	set_physics_process(false)
	visible = false
	if is_in_group("enemy_projectiles"):
		remove_from_group("enemy_projectiles")
	CombatJuice.play_sfx("parry_clang", 0.1, -2.0)
	CombatJuice.hitstop(0.032, 0.06)
	CombatJuice.shake(2.6, Vector2(-float(direction), 0.0))
	CombatJuice.spawn_hit_sparks(global_position, Vector2(-float(direction), -0.4), Color(0.85, 0.45, 1.0), 10, effects_parent)
	CombatJuice.spawn_callout(global_position, "斩碎震波!", Color(0.45, 0.98, 0.75), effects_parent)
	queue_free()
