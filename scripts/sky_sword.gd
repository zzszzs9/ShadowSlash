extends Node2D

const SWORD_TEX := preload("res://assets/sprites/sky_sword.png")

var target_x: float = 320.0
var floor_y: float = 312.0
var damage: int = 16
var _timer: float = 0.0
var _falling: bool = false
var _hit_done: bool = false
var _player_hit: bool = false

var _beam: ColorRect
var _sword: Sprite2D

var _player_ref: Node2D = null

func _ready() -> void:
	add_to_group("enemy_projectiles")
	position = Vector2(target_x, 0.0)
	_beam = ColorRect.new()
	_beam.position = Vector2(-9, 0)
	_beam.size = Vector2(18, floor_y + 16.0)
	_beam.color = Color(0.95, 0.18, 0.25, 0.28)
	_beam.z_index = 5
	add_child(_beam)

	_sword = Sprite2D.new()
	_sword.texture = SWORD_TEX
	_sword.position = Vector2(0, -32)
	_sword.scale = Vector2(1.25, 1.25)
	_sword.z_index = 24
	add_child(_sword)

func _physics_process(delta: float) -> void:
	_timer += delta
	if not _falling:
		# Telegraph pulse before drop
		_beam.color.a = 0.48 if int(Time.get_ticks_msec() / 65) % 2 == 0 else 0.18
		if _timer >= 0.72:
			_falling = true
			_beam.visible = false
	else:
		if not _hit_done:
			_sword.position.y += 980.0 * delta
			# Check mid-air vertical collision so standing on high platforms cannot cheese sky swords!
			if not _player_hit:
				if not is_instance_valid(_player_ref):
					_player_ref = get_tree().get_first_node_in_group("player") as Node2D
				var player := _player_ref
				if is_instance_valid(player):
					if absf(player.global_position.x - target_x) <= 20.0 and absf(player.global_position.y - _sword.position.y) <= 26.0:
						_player_hit = true
						if player.has_method("take_damage"):
							var push := 110.0 if player.global_position.x >= target_x else -110.0
							player.take_damage(damage, Vector2(push, -110.0))

			if _sword.position.y >= floor_y - 8.0:
				_sword.position.y = floor_y - 8.0
				_hit_done = true
				_on_impact()
		else:
			_sword.modulate.a -= delta * 2.2
			if _sword.modulate.a <= 0.0:
				queue_free()

func _on_impact() -> void:
	CombatJuice.shake(3.8, Vector2.DOWN)
	CombatJuice.play_sfx("hit_impact", 0.15, -4.0)
	CombatJuice.spawn_hit_sparks(Vector2(target_x, floor_y + 12), Vector2.UP, Color(1.0, 0.35, 0.42), 10, get_parent())
	if _player_hit:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player):
		if absf(player.global_position.x - target_x) <= 22.0 and player.global_position.y >= floor_y - 45.0:
			_player_hit = true
			if player.has_method("take_damage"):
				var push := 110.0 if player.global_position.x >= target_x else -110.0
				player.take_damage(damage, Vector2(push, -110.0))
