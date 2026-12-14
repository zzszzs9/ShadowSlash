class_name AtmosphereController
extends RefCounted

static func build_atmosphere_and_lighting(host: Node) -> void:
	var canvas_mod := CanvasModulate.new()
	canvas_mod.color = Color(0.62, 0.59, 0.74, 1.0)
	host.add_child(canvas_mod)
	host.set("_canvas_mod", canvas_mod)

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.45, Color(1.0, 1.0, 1.0, 0.42))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 0.0)
	gtex.width = 128
	gtex.height = 128

	var torch_lights: Array = host.get("_torch_lights")
	var all_torch_xs := [60.0, 190.0, 320.0, 450.0, 580.0, 700.0, 830.0, 960.0, 1090.0, 1220.0]
	for idx_t in range(all_torch_xs.size()):
		var light := PointLight2D.new()
		light.position = Vector2(all_torch_xs[idx_t], 160.0)
		light.texture = gtex
		light.texture_scale = 1.65
		light.color = Color(1.0, 0.62, 0.28)
		light.energy = 1.05
		light.visible = idx_t < 5
		host.add_child(light)
		torch_lights.append(light)

	var god_rays_root := Node2D.new()
	god_rays_root.z_index = -3
	god_rays_root.visible = false
	for rx in [120.0, 340.0, 560.0, 820.0, 1080.0]:
		var beam := Polygon2D.new()
		beam.polygon = PackedVector2Array([
			Vector2(rx - 22.0, 0.0), Vector2(rx + 26.0, 0.0),
			Vector2(rx + 96.0, 340.0), Vector2(rx + 28.0, 340.0)
		])
		beam.color = Color(1.0, 1.0, 1.0, 1.0)
		beam.vertex_colors = PackedColorArray([
			Color(0.42, 0.88, 1.0, 0.13),
			Color(0.42, 0.88, 1.0, 0.13),
			Color(0.42, 0.88, 1.0, 0.0),
			Color(0.42, 0.88, 1.0, 0.0)
		])
		beam.material = CombatJuice.get_additive_material()
		god_rays_root.add_child(beam)
	host.add_child(god_rays_root)
	host.set("_god_rays_root", god_rays_root)

	var fog_grad := Gradient.new()
	fog_grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	fog_grad.set_color(1, Color(1.0, 1.0, 1.0, 0.26))
	var fog_tex := GradientTexture2D.new()
	fog_tex.gradient = fog_grad
	fog_tex.fill = GradientTexture2D.FILL_LINEAR
	fog_tex.fill_from = Vector2(0.5, 0.0)
	fog_tex.fill_to = Vector2(0.5, 1.0)
	fog_tex.width = 1
	fog_tex.height = 64
	var ground_fog_rect := TextureRect.new()
	ground_fog_rect.texture = fog_tex
	ground_fog_rect.stretch_mode = TextureRect.STRETCH_SCALE
	ground_fog_rect.position = Vector2(0.0, 260.0)
	ground_fog_rect.size = Vector2(1280.0, 88.0)
	ground_fog_rect.z_index = -1
	ground_fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_fog_rect.modulate = Color(0.55, 0.42, 0.68, 0.75)
	host.add_child(ground_fog_rect)
	host.set("_ground_fog_rect", ground_fog_rect)

	var ember_particles := CPUParticles2D.new()
	ember_particles.position = Vector2(320, 340)
	ember_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ember_particles.emission_rect_extents = Vector2(320, 24)
	ember_particles.amount = 28
	ember_particles.lifetime = 4.2
	ember_particles.preprocess = 2.0
	ember_particles.direction = Vector2(0.25, -1.0)
	ember_particles.spread = 28.0
	ember_particles.initial_velocity_min = 18.0
	ember_particles.initial_velocity_max = 42.0
	ember_particles.gravity = Vector2(6.0, -8.0)
	ember_particles.scale_amount_min = 1.2
	ember_particles.scale_amount_max = 2.6
	ember_particles.material = CombatJuice.get_additive_material()
	ember_particles.z_index = -1
	var e_grad := Gradient.new()
	e_grad.set_color(0, Color(1.0, 0.72, 0.35, 0.0))
	e_grad.add_point(0.25, Color(1.0, 0.62, 0.28, 0.72))
	e_grad.set_color(e_grad.get_point_count() - 1, Color(1.0, 0.35, 0.20, 0.0))
	ember_particles.color_ramp = e_grad
	ember_particles.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(ember_particles)
	host.set("_ember_particles", ember_particles)

static func build_screen_post_fx(host: Node, shader: Shader) -> void:
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 5
	fx_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(fx_layer)

	var fx_rect := ColorRect.new()
	fx_rect.size = Vector2(640, 360)
	fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var screen_fx_mat := ShaderMaterial.new()
	screen_fx_mat.shader = shader
	screen_fx_mat.set_shader_parameter("vignette_intensity", 0.28)
	screen_fx_mat.set_shader_parameter("vignette_color", Color(0.04, 0.02, 0.07, 1.0))
	fx_rect.material = screen_fx_mat
	fx_layer.add_child(fx_rect)
	host.set("_screen_fx_mat", screen_fx_mat)
	CombatJuice.screen_fx_mat = screen_fx_mat

static func apply_act_atmosphere(host: Node, act_num: int) -> void:
	var env_tween: Variant = host.get("_env_mod_tween")
	if is_instance_valid(env_tween):
		(env_tween as Tween).kill()
	host.set("_current_act", act_num)
	var ground_fog_rect: Variant = host.get("_ground_fog_rect")
	if is_instance_valid(ground_fog_rect):
		match act_num:
			4: (ground_fog_rect as TextureRect).modulate = Color(0.76, 0.84, 0.98, 0.82)
			3: (ground_fog_rect as TextureRect).modulate = Color(0.32, 0.72, 0.92, 0.80)
			2: (ground_fog_rect as TextureRect).modulate = Color(0.72, 0.24, 0.48, 0.82)
			_: (ground_fog_rect as TextureRect).modulate = Color(0.55, 0.42, 0.68, 0.75)
	var god_rays_root: Variant = host.get("_god_rays_root")
	if is_instance_valid(god_rays_root):
		(god_rays_root as Node2D).visible = (act_num == 3)
	var blood_rain: Variant = host.get("_blood_rain_particles")
	if is_instance_valid(blood_rain):
		var br_particles := blood_rain as CPUParticles2D
		var is_act2 := (act_num == 2)
		br_particles.visible = is_act2
		br_particles.emitting = is_act2
		br_particles.modulate.a = 0.45 if SettingsManager.reduced_screen_fx else 1.0
	var canvas_mod: CanvasModulate = host.get("_canvas_mod")
	var torch_lights: Array = host.get("_torch_lights")
	var ember_particles: CPUParticles2D = host.get("_ember_particles")
	if act_num == 4:
		canvas_mod.color = Color(0.56, 0.58, 0.72, 1.0)
		for l in torch_lights:
			l.color = Color(0.86, 0.92, 1.0)
		var g4 := Gradient.new()
		g4.set_color(0, Color(0.88, 0.94, 1.0, 0.0))
		g4.add_point(0.25, Color(1.0, 0.34, 0.56, 0.78))
		g4.set_color(g4.get_point_count() - 1, Color(0.45, 0.92, 1.0, 0.0))
		ember_particles.color_ramp = g4
	elif act_num == 3:
		canvas_mod.color = Color(0.54, 0.62, 0.78, 1.0)
		for l in torch_lights:
			l.color = Color(0.42, 0.88, 1.0)
		var g3 := Gradient.new()
		g3.set_color(0, Color(0.45, 0.92, 1.0, 0.0))
		g3.add_point(0.25, Color(0.42, 0.86, 1.0, 0.78))
		g3.set_color(g3.get_point_count() - 1, Color(1.0, 0.82, 0.32, 0.0))
		ember_particles.color_ramp = g3
	elif act_num == 2:
		canvas_mod.color = Color(0.48, 0.44, 0.62, 1.0)
		for l in torch_lights:
			l.color = Color(0.88, 0.56, 0.96)
		var g2 := Gradient.new()
		g2.set_color(0, Color(0.92, 0.56, 1.0, 0.0))
		g2.add_point(0.25, Color(1.0, 0.36, 0.52, 0.74))
		g2.set_color(g2.get_point_count() - 1, Color(0.65, 0.18, 0.45, 0.0))
		ember_particles.color_ramp = g2
	else:
		canvas_mod.color = Color(0.62, 0.59, 0.74, 1.0)
		for l in torch_lights:
			l.color = Color(1.0, 0.62, 0.28)
		var g1 := Gradient.new()
		g1.set_color(0, Color(1.0, 0.72, 0.35, 0.0))
		g1.add_point(0.25, Color(1.0, 0.62, 0.28, 0.72))
		g1.set_color(g1.get_point_count() - 1, Color(1.0, 0.35, 0.20, 0.0))
		ember_particles.color_ramp = g1
