shader_type canvas_item;
// Cascade : filets d'eau qui tombent, plus clairs au centre, écume en bas.
#include "res://assets/shaders/bruit.gdshaderinc"

uniform vec4 water_color : source_color = vec4(0.62, 0.86, 0.88, 0.55);
uniform vec4 light_color : source_color = vec4(0.92, 1.0, 1.0, 1.0);
uniform float speed = 1.4;

void fragment() {
	vec2 uv = UV;
	float edge = smoothstep(0.0, 0.18, uv.x) * smoothstep(1.0, 0.82, uv.x);
	// filets verticaux qui défilent vers le bas
	float streaks = fbm(vec2(uv.x * 9.0, uv.y * 2.5 - TIME * speed * 2.0));
	float fine = value_noise(vec2(uv.x * 28.0, uv.y * 6.0 - TIME * speed * 4.0));
	vec3 col = mix(water_color.rgb, light_color.rgb, smoothstep(0.45, 0.85, streaks * 0.7 + fine * 0.5));
	float alpha = water_color.a * edge * (0.75 + 0.25 * streaks) * smoothstep(0.0, 0.2, uv.y);
	// écume au pied de la chute
	float foam = smoothstep(0.82, 1.0, uv.y) * (0.6 + 0.4 * value_noise(vec2(uv.x * 12.0, TIME * 3.0)));
	col = mix(col, light_color.rgb, foam);
	alpha = max(alpha, foam * edge);
	COLOR = vec4(col, alpha);
}
