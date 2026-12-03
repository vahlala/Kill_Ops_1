shader_type canvas_item;
// Onde de choc : anneau qui s'élargit et déforme l'image derrière lui.
#include "res://assets/shaders/bruit.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float force = 6.0;      // déformation en pixels

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ring_r = progress;
	float ring = smoothstep(0.18, 0.0, abs(r - ring_r)) * (1.0 - progress);
	vec2 dir = r > 0.001 ? p / r : vec2(0.0);
	vec2 offset = dir * ring * force * SCREEN_PIXEL_SIZE;
	vec3 col = texture(screen_tex, SCREEN_UV - offset).rgb;
	col += vec3(1.0, 0.85, 0.6) * ring * 0.25;
	COLOR = vec4(col, ring > 0.001 ? 1.0 : 0.0);
}
