shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.28;
uniform vec4 vignette_color : source_color = vec4(0.04, 0.02, 0.07, 1.0);
uniform float aberration_amount : hint_range(0.0, 0.02) = 0.0;
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float impact_frame : hint_range(0.0, 1.0) = 0.0;
uniform vec2 shockwave_center = vec2(0.5, 0.5);
uniform float shockwave_radius : hint_range(0.0, 1.5) = 0.0;
uniform float shockwave_strength : hint_range(0.0, 0.08) = 0.0;
uniform float shockwave_width : hint_range(0.01, 0.25) = 0.065;

void fragment() {
	vec2 uv = SCREEN_UV;
	float dyn_aspect = SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.0001);
	vec2 aspect = vec2(dyn_aspect, 1.0);

	if (shockwave_strength > 0.0005 && shockwave_radius > 0.001) {
		vec2 diff = (uv - shockwave_center) * aspect;
		float d = length(diff);
		float ring = smoothstep(shockwave_radius - shockwave_width, shockwave_radius, d)
			* (1.0 - smoothstep(shockwave_radius, shockwave_radius + shockwave_width, d));
		vec2 push_dir = d > 0.0001 ? (diff / d) : vec2(0.0);
		uv = clamp(uv - (push_dir / aspect) * ring * shockwave_strength, vec2(0.001), vec2(0.999));
	}

	vec2 centered = uv - vec2(0.5);
	float c_len = length(centered);
	float vig_dist = c_len * 1.42;

	vec3 col;
	if (aberration_amount > 0.0002) {
		vec2 dir = c_len > 0.0001 ? (centered / c_len) : vec2(0.0);
		vec2 uv_r = clamp(uv + dir * aberration_amount, vec2(0.001), vec2(0.999));
		vec2 uv_b = clamp(uv - dir * aberration_amount, vec2(0.001), vec2(0.999));
		float r = textureLod(screen_texture, uv_r, 0.0).r;
		float g = textureLod(screen_texture, uv, 0.0).g;
		float b = textureLod(screen_texture, uv_b, 0.0).b;
		col = vec3(r, g, b);
	} else {
		col = textureLod(screen_texture, uv, 0.0).rgb;
	}

	if (desaturate > 0.001) {
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(col, vec3(luma), desaturate);
	}

	if (impact_frame > 0.01) {
		float luma_if = dot(col, vec3(0.299, 0.587, 0.114));
		float bw = smoothstep(0.35, 0.41, luma_if);
		vec3 high_contrast = mix(vec3(0.04, 0.02, 0.06), vec3(0.96, 0.94, 0.98), bw);
		col = mix(col, high_contrast, impact_frame);
	}

	float vig = smoothstep(0.36, 0.95, vig_dist) * vignette_intensity;
	col = mix(col, vignette_color.rgb, clamp(vig, 0.0, 0.92));

	COLOR = vec4(col, 1.0);
}
