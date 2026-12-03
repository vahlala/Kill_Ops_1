shader_type canvas_item;
// Boule de plasma (projectiles ennemis) : cœur blanc, tourbillon orange, halo.
render_mode blend_add;
#include "res://assets/shaders/bruit.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform float seed = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float swirl = value_noise(vec2(a * 2.0 + TIME * 6.0 + seed, r * 6.0 - TIME * 8.0));
	float core = smoothstep(0.35, 0.0, r);
	float body = smoothstep(0.7, 0.2, r + (swirl - 0.5) * 0.3);
	float halo = pow(clamp(1.0 - r, 0.0, 1.0), 3.0) * 0.6;
	vec3 col = color.rgb * (body * 1.2 + halo) + vec3(1.0, 0.95, 0.8) * core * 1.5;
	COLOR = vec4(col, 1.0);
}
