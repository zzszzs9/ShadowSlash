extends Camera2D

var active_boss: Node2D = null
var _owner_player: Node2D = null
var _trauma: float = 0.0
var _recoil: Vector2 = Vector2.ZERO
var _zoom_punch: float = 0.0
var _frame_bias: Vector2 = Vector2.ZERO
var _last_usec: int = 0
const MAX_OFFSET := 8.0

func _ready() -> void:
	CombatJuice.camera_shake_node = self
	_owner_player = get_parent() as Node2D
	_last_usec = Time.get_ticks_usec()

func _exit_tree() -> void:
	if CombatJuice.camera_shake_node == self:
		CombatJuice.camera_shake_node = null

func add_shake(strength: float, direction: Vector2 = Vector2.ZERO) -> void:
	var scale_mult := 0.35 if SettingsManager.reduced_screen_fx else 1.0
	var adj := strength * scale_mult
	_trauma = minf(1.0, maxf(_trauma, adj / 8.0))
	if direction.length() > 0.01:
		_recoil = direction.normalized() * minf(adj, MAX_OFFSET)

func add_zoom_punch(amount: float = 0.075) -> void:
	var scale_mult := 0.30 if SettingsManager.reduced_screen_fx else 1.0
	_zoom_punch = maxf(_zoom_punch, amount * scale_mult)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_dt := clampf((now - _last_usec) / 1_000_000.0, 0.0, 0.05)
	_last_usec = now

	var target_bias := Vector2.ZERO
	if not is_instance_valid(_owner_player):
		_owner_player = get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(_owner_player):
		if not is_instance_valid(active_boss):
			active_boss = null
		if is_instance_valid(active_boss):
			var view_cx := clampf(_owner_player.global_position.x, 320.0, maxf(320.0, CombatJuice.arena_right_x - 320.0))
			var mid := (_owner_player.global_position + active_boss.global_position) * 0.5 - Vector2(view_cx, 180.0)
			target_bias = Vector2(clampf(mid.x * 0.06, -12.0, 12.0), clampf(mid.y * 0.04, -6.0, 6.0))
		else:
			var dx := float(_owner_player.get("facing")) * 6.0 if CombatJuice.arena_right_x > 660.0 else (_owner_player.global_position.x - 320.0) * 0.03
			target_bias = Vector2(clampf(dx, -8.0, 8.0), 0.0)
	_frame_bias = _frame_bias.lerp(target_bias, minf(1.0, real_dt * 4.5))

	var shake_vec := Vector2.ZERO
	if _trauma > 0.001 or _recoil.length() > 0.05:
		var jitter_scale := 0.45 if Engine.time_scale < 0.2 else 1.0
		var mag := (_trauma * _trauma) * MAX_OFFSET * jitter_scale
		var jitter := Vector2(RunRng.fx().randf_range(-mag, mag), RunRng.fx().randf_range(-mag, mag))
		shake_vec = (_recoil + jitter).limit_length(MAX_OFFSET)
		_trauma = maxf(0.0, _trauma - real_dt * 4.5)
		_recoil = _recoil.lerp(Vector2.ZERO, minf(1.0, real_dt * 18.0))
	offset = _frame_bias + shake_vec

	if _zoom_punch > 0.001:
		var z := 1.0 + _zoom_punch
		zoom = Vector2(z, z)
		_zoom_punch = lerpf(_zoom_punch, 0.0, minf(1.0, real_dt * 9.5))
	else:
		zoom = Vector2.ONE
