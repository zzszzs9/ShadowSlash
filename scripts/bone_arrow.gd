extends Node2D

var velocity: Vector2 = Vector2(-220, 0)
var damage: int = 12
var lifetime: float = 3.0
var is_tutorial_arrow: bool = false
var _tut_slowmo_fired: bool = false
var _tut_resolved: bool = false
var _mirror_bounced: bool = false
var _destroyed: bool = false
var _sprite: Sprite2D

var _player_ref: Node2D = null

func _ready() -> void:
	add_to_group("enemy_projectiles")
	if not is_tutorial_arrow:
		var proj_mult := 1.0
		if CombatJuice.has_endless_affix("temporal_rift"):
			proj_mult *= 1.22
		if CombatJuice.has_endless_affix("affix_blood_frenzy"):
			proj_mult *= 1.12
		if CombatJuice.pawn_time_active:
			proj_mult *= 1.18
		velocity *= proj_mult
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/bone_arrow.png")
	_sprite.rotation = velocity.angle() + PI
	_sprite.z_index = 22
	add_child(_sprite)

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
	position += velocity * delta
	if CombatJuice.mirror_walls_active and not _mirror_bounced and not is_tutorial_arrow:
		if (velocity.x > 0.0 and position.x >= CombatJuice.arena_right_x - 20.0) or (velocity.x < 0.0 and position.x <= 20.0):
			_mirror_bounced = true
			velocity.x = -velocity.x
			position.x = clampf(position.x, 22.0, CombatJuice.arena_right_x - 22.0)
			lifetime = maxf(lifetime, 1.4)
			if is_instance_valid(_sprite):
				_sprite.rotation = velocity.angle() + PI
				_sprite.modulate = Color(0.45, 0.96, 1.0)
			CombatJuice.play_sfx("parry_clang", 0.12, -8.0)
	lifetime -= delta
	if lifetime <= 0.0 or position.x < -20.0 or position.x > CombatJuice.arena_right_x + 20.0 or position.y < -20.0 or position.y > 360.0:
		_disable_and_free()
		return

	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if is_instance_valid(player):
		var dist := global_position.distance_to(player.global_position)
		if is_tutorial_arrow and not _tut_slowmo_fired and dist <= 82.0:
			_tut_slowmo_fired = true
			Engine.time_scale = 0.30
			var ef := get_tree().get_first_node_in_group("effects_layer")
			if is_instance_valid(ef):
				CombatJuice.spawn_callout(player.global_position + Vector2(-42, -38), "⚡ 慢动作！按 [J] 弹反 或 [Shift] 冲刺闪避！", Color(0.45, 0.98, 1.0), ef)
			get_tree().create_timer(0.68, true, false, true).timeout.connect(func():
				if not is_instance_valid(self) or _tut_resolved:
					return
				if not CombatJuice.is_in_hitstop() and Engine.time_scale < 0.99:
					Engine.time_scale = 1.0
			)
		if is_tutorial_arrow and _tut_slowmo_fired and not _tut_resolved and dist <= 28.0 and player.get("_invuln_timer") != null and float(player.get("_invuln_timer")) > 0.0:
			_tut_resolved = true
			Engine.time_scale = 1.0
			var dummy := get_tree().get_first_node_in_group("training_dummy")
			if is_instance_valid(dummy) and dummy.has_method("notify_tutorial_arrow_cleared"):
				dummy.notify_tutorial_arrow_cleared("冲刺闪避")
		if dist <= 13.0:
			if player.has_method("take_damage"):
				player.take_damage(damage, Vector2(signf(velocity.x) * 120.0, -70.0))
			_disable_and_free()

func _exit_tree() -> void:
	if _tut_slowmo_fired and not _tut_resolved:
		_tut_resolved = true
		if not CombatJuice.is_in_hitstop() and Engine.time_scale < 0.99:
			Engine.time_scale = 1.0

func parry_destroy(effects_parent: Node) -> void:
	if _destroyed:
		return
	_destroyed = true
	set_physics_process(false)
	visible = false
	if is_in_group("enemy_projectiles"):
		remove_from_group("enemy_projectiles")
	if is_tutorial_arrow and not _tut_resolved:
		_tut_resolved = true
		if not CombatJuice.is_in_hitstop() and Engine.time_scale < 0.99:
			Engine.time_scale = 1.0
		var dummy := get_tree().get_first_node_in_group("training_dummy")
		if is_instance_valid(dummy) and dummy.has_method("notify_tutorial_arrow_cleared"):
			dummy.notify_tutorial_arrow_cleared("完美弹反")
	CombatJuice.play_sfx("parry_clang", 0.08, -2.0)
	CombatJuice.hitstop(0.035, 0.06)
	CombatJuice.shake(3.0, -velocity)
	CombatJuice.spawn_hit_sparks(global_position, -velocity, Color(0.45, 0.96, 0.72), 10, effects_parent)
	CombatJuice.spawn_callout(global_position, "弹反!", Color(0.45, 0.98, 0.75), effects_parent)
	queue_free()
