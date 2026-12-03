shader_type canvas_item;
// Rayons de soleil (god rays) qui traversent le feuillage : bandes obliques
// qui ondulent lentement, s'estompent vers le bas et sur les côtés.
render_mode blend_add;
#include "res://assets/shaders/bruit.gdshaderinc"

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

uniform vec4 color : source_color = vec4(1.0, 0.95, 0.75, 1.0);
uniform float strength = 0.38;
uniform float slant = 0.35;          // inclinaison des rayons
uniform float speed = 0.15;
uniform float seed = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = uv.x + uv.y * slant;
	float rays = value_noise(vec2(x * 7.0 + seed, TIME * speed));
	rays = pow(rays, 3.0) + 0.6 * pow(value_noise(vec2(x * 15.0 - seed, TIME * speed * 1.7)), 4.0);
	float fade = smoothstep(0.0, 0.25, uv.y) * smoothstep(1.0, 0.35, uv.y);
	fade *= smoothstep(0.0, 0.3, uv.x) * smoothstep(1.0, 0.7, uv.x);
	// poussière qui flotte dans la lumière
	float dust = step(0.993, hash21(floor(world_pos / 2.0) + floor(TIME * 2.0)));
	COLOR = vec4(color.rgb * (rays * strength + dust * 0.25 * rays) * fade, 1.0);
}
