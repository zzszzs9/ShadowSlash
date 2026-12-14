shader_type canvas_item;

uniform float speed : hint_range(0.1, 3.0) = 0.75;
uniform float intensity : hint_range(0.0, 1.0) = 0.42;
uniform vec4 color_a : source_color = vec4(0.24, 0.91, 0.85, 1.0);
uniform vec4 color_b : source_color = vec4(0.45, 0.18, 0.56, 1.0);

void fragment() {
	vec2 px_uv = floor(UV * vec2(160.0, 48.0)) / vec2(160.0, 48.0);
	float t = TIME * speed;
	float w1 = sin(px_uv.x * 9.0 + t * 1.1) * 0.5 + 0.5;
	float w2 = sin(px_uv.x * 17.0 - t * 0.7 + px_uv.y * 3.2) * 0.5 + 0.5;
	float rib = sin(px_uv.x * 41.0 + t * 1.45) * 0.5 + 0.5;
	float curtain = w1 * 0.54 + w2 * 0.34 + rib * 0.12;
	float v_fade = smoothstep(0.0, 0.20, px_uv.y) * (1.0 - smoothstep(0.42, 1.0, px_uv.y));
	float band = floor(clamp(curtain * v_fade * 1.38, 0.0, 1.0) * 4.0) / 4.0;
	vec3 col = mix(color_a.rgb, color_b.rgb, clamp(w2 * 0.72 + px_uv.y * 0.35, 0.0, 1.0));
	float shimmer = step(0.86, fract(sin(dot(px_uv, vec2(127.1, 311.7))) * 43758.5453)) * (0.45 + 0.55 * sin(t * 2.6 + px_uv.x * 23.0)) * v_fade * 0.32;
	COLOR = vec4(col + vec3(shimmer), clamp(band * intensity + shimmer * intensity, 0.0, 0.92));
}
