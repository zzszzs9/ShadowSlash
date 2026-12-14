extends StaticBody2D

# Crumbling Stone Bridge segment: shakes when stood upon, collapses after 1.15s, regenerates after 2.8s
enum State { SOLID, SHAKING, BROKEN }

var width_tiles: int = 3
var boss_destructible: bool = false
var _state: State = State.SOLID
var _timer: float = 0.0
var _visual_root: Node2D
var _col: CollisionShape2D
var _ghost_outline: Line2D
var _base_pos: Vector2
var _half_w: float = 48.0
var _player_ref: CharacterBody2D = null

const TILE_PLAT := preload("res://assets/sprites/tile_platform.png")

func _ready() -> void:
	_base_pos = position
	_half_w = float(width_tiles) * 16.0

	_col = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(float(width_tiles) * 32.0, 10.0)
	_col.shape = rect
	_col.one_way_collision = true
	add_child(_col)

	_visual_root = Node2D.new()
	add_child(_visual_root)
	var start_x := -_half_w
	for i in range(width_tiles):
		var s := Sprite2D.new()
		s.texture = TILE_PLAT
		s.centered = false
		s.position = Vector2(start_x + float(i) * 32.0, -5.0)
		s.modulate = Color(0.95, 0.84, 0.72, 1.0)
		s.z_index = -2
		_visual_root.add_child(s)

	# Glowing amber crack line so player immediately recognizes crumbling slabs
	var crack := Line2D.new()
	crack.points = PackedVector2Array([
		Vector2(-_half_w + 6.0, 0.0),
		Vector2(-_half_w * 0.3, -2.0),
		Vector2(0.0, 2.0),
		Vector2(_half_w * 0.4, -1.0),
		Vector2(_half_w - 6.0, 0.0),
	])
	crack.width = 1.6
	crack.default_color = Color(1.0, 0.65, 0.25, 0.75)
	crack.material = CombatJuice.get_additive_material()
	crack.z_index = -1
	_visual_root.add_child(crack)

	# Ghost outline shown while collapsed so player knows where it will regenerate
	_ghost_outline = Line2D.new()
	_ghost_outline.closed = true
	_ghost_outline.width = 1.2
	_ghost_outline.default_color = Color(0.45, 0.85, 1.0, 0.32)
	_ghost_outline.points = PackedVector2Array([
		Vector2(-_half_w, -5.0),
		Vector2(_half_w, -5.0),
		Vector2(_half_w, 5.0),
		Vector2(-_half_w, 5.0),
	])
	_ghost_outline.visible = false
	_ghost_outline.z_index = -2
	add_child(_ghost_outline)

func _physics_process(delta: float) -> void:
	match _state:
		State.SOLID:
			if boss_destructible:
				return
			var triggered := false
			if not is_instance_valid(_player_ref):
				_player_ref = get_tree().get_first_node_in_group("player") as CharacterBody2D
			var p := _player_ref
			if is_instance_valid(p) and p.is_on_floor():
				var dx := absf(p.global_position.x - global_position.x)
				var dy := global_position.y - p.global_position.y
				if dx <= _half_w + 6.0 and dy >= 12.0 and dy <= 28.0:
					triggered = true
			if not triggered:
				for node in get_tree().get_nodes_in_group("enemies"):
					if node is CharacterBody2D and (node as CharacterBody2D).is_on_floor():
						var e := node as CharacterBody2D
						var edx := absf(e.global_position.x - global_position.x)
						var edy := global_position.y - e.global_position.y
						if edx <= _half_w + 8.0 and edy >= 10.0 and edy <= 34.0:
							triggered = true
							break
			if triggered:
				_state = State.SHAKING
				_timer = 1.05
				CombatJuice.play_sfx("hit_impact", 0.22, -9.0)
		State.SHAKING:
			_timer -= delta
			_visual_root.position = Vector2(randf_range(-2.2, 2.2), randf_range(-1.0, 1.0))
			var pulse := 0.5 + 0.5 * sin(_timer * 32.0)
			_visual_root.modulate = Color(1.0, 0.65 + 0.35 * pulse, 0.45 + 0.35 * pulse, 1.0)
			if _timer <= 0.0:
				_collapse()
		State.BROKEN:
			_timer -= delta
			if _timer <= 0.45:
				_ghost_outline.default_color = Color(0.55, 0.95, 1.0, 0.72)
			if _timer <= 0.0:
				_regenerate()

func _collapse() -> void:
	_state = State.BROKEN
	_timer = 2.8
	_col.set_deferred("disabled", true)
	_visual_root.visible = false
	_visual_root.position = Vector2.ZERO
	_visual_root.modulate = Color.WHITE
	_ghost_outline.visible = true
	_ghost_outline.default_color = Color(0.45, 0.85, 1.0, 0.32)
	var effects := get_tree().get_first_node_in_group("effects_layer")
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is CharacterBody2D:
			var e := node as CharacterBody2D
			if e.collision_mask == 0 or (e.get("use_gravity") != null and not bool(e.get("use_gravity"))):
				continue
			var edx := absf(e.global_position.x - global_position.x)
			var edy := global_position.y - e.global_position.y
			if edx <= _half_w + 10.0 and edy >= 6.0 and edy <= 40.0:
				e.velocity.y = maxf(e.velocity.y, 160.0)
				if e.has_method("take_posture_damage"):
					e.take_posture_damage(18.0)
				if is_instance_valid(effects):
					CombatJuice.spawn_callout(e.global_position + Vector2(0, -18), "失足坠落!", Color(1.0, 0.78, 0.35), effects)
	if is_instance_valid(effects):
		CombatJuice.spawn_hit_sparks(global_position, Vector2.DOWN, Color(0.85, 0.68, 0.48, 0.9), 14, effects)
	CombatJuice.play_sfx("slash_heavy", 0.18, -7.0)

func _regenerate() -> void:
	_state = State.SOLID
	_col.set_deferred("disabled", false)
	_visual_root.visible = true
	_ghost_outline.visible = false
	var effects := get_tree().get_first_node_in_group("effects_layer")
	if is_instance_valid(effects):
		CombatJuice.spawn_ring_wave(global_position, 6.0, _half_w * 0.9, Color(0.45, 0.88, 1.0, 0.75), 0.24, effects, 2.2, 0.28)

func is_intact() -> bool:
	return _state == State.SOLID

func force_shatter(regen_sec: float = 6.0) -> void:
	if _state == State.BROKEN:
		return
	_collapse()
	_timer = regen_sec
