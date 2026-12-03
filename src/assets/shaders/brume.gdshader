shader_type canvas_item;
// Brume qui roule au ras de l'eau ou du sol : bruit fractal qui défile.
#include "res://assets/shaders/bruit.gdshaderinc"

uniform vec4 color : source_color = vec4(0.85, 0.95, 0.95, 0.45);
uniform float speed = 0.06;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = world_pos * 0.02;
	float n = fbm(p + vec2(TIME * speed, 0.0));
	n += 0.5 * fbm(p * 2.0 - vec2(TIME * speed * 1.6, TIME * 0.02));
	float fade = smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.6, UV.y);
	fade *= smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
	COLOR = vec4(color.rgb, color.a * smoothstep(0.35, 0.95, n) * fade);
}
