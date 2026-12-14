extends Node2D

static var _pickup_streak: int = 0
static var _last_pickup_ms: int = 0
var _vel: Vector2
var _age: float = 0.0

var _player_ref: Node2D = null

func _ready() -> void:
	var sp := Sprite2D.new()
	sp.texture = preload("res://assets/sprites/soul_orb.png")
	sp.z_index = 18
	add_child(sp)
	_vel = Vector2(randf_range(-90.0, 90.0), randf_range(-170.0, -110.0))

func _physics_process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	var player := _player_ref
	if not is_instance_valid(player):
		queue_free()
		return

	if _age < 0.22:
		_vel.y += 420.0 * delta
		position += _vel * delta
	else:
		# Magnetic homing toward player!
		var to_player: Vector2 = player.global_position - global_position
		var dist := to_player.length()
		if dist < 16.0:
			if player.has_method("heal"):
				player.heal(6)
			var now_ms := Time.get_ticks_msec()
			_pickup_streak = (_pickup_streak + 1) if (now_ms - _last_pickup_ms <= 350) else 0
			_last_pickup_ms = now_ms
			CombatJuice.play_sfx("soul_pickup", 0.03, -8.0, false, 1.0 + float(mini(_pickup_streak, 8)) * 0.045)
			queue_free()
			return
		var pull_speed := 320.0 + _age * 240.0
		position += to_player.normalized() * pull_speed * delta
