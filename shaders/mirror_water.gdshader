shader_type canvas_item;

uniform float wave_speed : hint_range(0.5, 8.0) = 2.8;
uniform float wave_amp : hint_range(0.0, 0.05) = 0.014;
uniform float wave_freq : hint_range(4.0, 40.0) = 18.0;
uniform vec4 tint_color : source_color = vec4(0.58, 0.88, 1.0, 0.42);
varying vec4 v_mod_color;

void vertex() {
	v_mod_color = COLOR;
}

void fragment() {
	vec2 uv = UV;
	uv.x += sin(uv.y * wave_freq + TIME * wave_speed) * wave_amp;
	if (uv.x < 0.0 || uv.x > 1.0) {
		discard;
	}
	vec4 tex = texture(TEXTURE, uv);
	float fade = smoothstep(0.05, 0.95, uv.y);
	COLOR = vec4(tex.rgb * tint_color.rgb * v_mod_color.rgb, tex.a * tint_color.a * v_mod_color.a * fade);
}
