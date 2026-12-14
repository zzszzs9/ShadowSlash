shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float telegraph_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 telegraph_color : source_color = vec4(1.0, 0.18, 0.26, 1.0);
uniform float outline_width : hint_range(0.0, 2.5) = 0.0;
uniform vec4 outline_color : source_color = vec4(1.0, 0.25, 0.35, 1.0);
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dissolve_edge_color : source_color = vec4(1.0, 0.42, 0.18, 1.0);
uniform float skin_enabled : hint_range(0.0, 1.0) = 0.0;
uniform vec4 skin_primary : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 skin_accent : source_color = vec4(1.0, 0.35, 0.45, 1.0);
uniform float sheen_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 sheen_color : source_color = vec4(1.0, 0.92, 0.65, 1.0);
uniform float aura_pulse : hint_range(0.0, 1.0) = 0.0;

varying vec4 v_mod_color;

void vertex() {
	v_mod_color = COLOR;
}

float hash21(vec2 p) {
	p = mod(p, 256.0);
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	float alpha = tex_color.a;

	bool handled = false;
	if (dissolve_amount > 0.001 && alpha > 0.1) {
		vec2 cell = floor(UV / max(TEXTURE_PIXEL_SIZE, vec2(0.001)));
		float n = value_noise(mod(cell * 0.26, 256.0)) * 0.68 + (1.0 - UV.y) * 0.32;
		if (n < dissolve_amount) {
			discard;
		}
		if (n < dissolve_amount + 0.13) {
			float edge_fade = clamp((1.0 - dissolve_amount) * 5.0, 0.0, 1.0);
			COLOR = vec4(dissolve_edge_color.rgb, alpha * v_mod_color.a * edge_fade);
			handled = true;
		}
	}

	if (!handled && outline_width > 0.01 && alpha < 0.1 && dissolve_amount <= 0.001) {
		vec2 px = TEXTURE_PIXEL_SIZE * min(outline_width, 2.2);
		vec2 diag = px * 0.7071;
		float neighbor_a = 0.0;
		neighbor_a = max(neighbor_a, texture(TEXTURE, clamp(UV + vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).a);
		neighbor_a = max(neighbor_a, texture(TEXTURE, clamp(UV + vec2(-px.x, 0.0), vec2(0.0), vec2(1.0))).a);
		neighbor_a = max(neighbor_a, texture(TEXTURE, clamp(UV + vec2(0.0, px.y), vec2(0.0), vec2(1.0))).a);
		neighbor_a = max(neighbor_a, texture(TEXTURE, clamp(UV + vec2(0.0, -px.y), vec2(0.0), vec2(1.0))).a);
		neighbor_a = max(neighbor_a, texture(TEXTURE, clamp(UV + vec2(diag.x, diag.y), vec2(0.0), vec2(1.0))).a);
		neighbor_a = max(neighbor_a, texture(TEXTURE, clamp(UV + vec2(-diag.x, diag.y), vec2(0.0), vec2(1.0))).a);
		neighbor_a = max(neighbor_a, texture(TEXTURE, clamp(UV + vec2(diag.x, -diag.y), vec2(0.0), vec2(1.0))).a);
		neighbor_a = max(neighbor_a, texture(TEXTURE, clamp(UV + vec2(-diag.x, -diag.y), vec2(0.0), vec2(1.0))).a);
		if (neighbor_a > 0.2) {
			COLOR = vec4(outline_color.rgb, outline_color.a * v_mod_color.a);
		} else {
			COLOR = vec4(0.0);
		}
	} else if (!handled) {
		vec3 base_rgb = tex_color.rgb * v_mod_color.rgb;
		if (skin_enabled > 0.5 && alpha > 0.1) {
			float luma = dot(tex_color.rgb, vec3(0.299, 0.587, 0.114));
			float sat = max(max(tex_color.r, tex_color.g), tex_color.b) - min(min(tex_color.r, tex_color.g), tex_color.b);
			vec3 recolored = mix(skin_primary.rgb * clamp(0.42 + luma * 0.78, 0.0, 1.0), skin_accent.rgb * clamp(0.55 + luma * 0.65, 0.0, 1.0), smoothstep(0.16, 0.45, sat));
			base_rgb = mix(base_rgb, recolored * v_mod_color.rgb, 0.88);
		}
		if (sheen_strength > 0.01 && alpha > 0.1) {
			float sweep = fract(mod(TIME, 1.9230769) * 0.52);
			float diag_pos = UV.x * 0.72 + UV.y * 0.48;
			float band = smoothstep(0.14, 0.0, abs(diag_pos - (sweep * 1.45 - 0.12)));
			base_rgb += sheen_color.rgb * band * sheen_strength * 0.52;
		}
		if (aura_pulse > 0.01 && alpha > 0.1) {
			float rim = clamp(1.0 - UV.y * 1.15, 0.0, 1.0);
			float t_aura = mod(TIME, 1.9634954);
			float wave = 0.65 + 0.35 * sin(t_aura * 3.2 - UV.y * 6.0);
			base_rgb += outline_color.rgb * rim * wave * aura_pulse * 0.42;
		}
		vec3 mixed = mix(base_rgb, flash_color.rgb, flash_amount);
		if (telegraph_amount > 0.01) {
			mixed = mix(mixed, telegraph_color.rgb, telegraph_amount);
		}
		COLOR = vec4(mixed, alpha * v_mod_color.a);
	}
}
