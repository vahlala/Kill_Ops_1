shader_type canvas_item;
// Flamme procédurale (torches) : langues de feu qui montent, cœur blanc-jaune,
// bords orange-rouge, scintillement. Mode d'addition pour qu'elle brille.
render_mode blend_add;
#include "res://assets/shaders/bruit.gdshaderinc"

uniform float speed = 2.2;
uniform float intensity = 1.0;
uniform float seed = 0.0;

void fragment() {
	vec2 uv = UV;
	uv.x = (uv.x - 0.5) * 2.0;                         // -1 .. 1
	float rise = 1.0 - uv.y;                           // 0 en bas, 1 en haut
	float n = fbm(vec2(uv.x * 2.0 + seed, uv.y * 3.0 + TIME * speed));
	// silhouette en goutte qui s'affine vers le haut
	float width = mix(0.85, 0.05, pow(rise, 0.8)) + (n - 0.5) * 0.6;
	float shape = smoothstep(width, width - 0.35, abs(uv.x + (n - 0.5) * 0.4 * rise));
	shape *= smoothstep(0.0, 0.12, 1.0 - rise) * smoothstep(1.0, 0.55, rise + (n - 0.5) * 0.5);
	float heat = shape * (0.6 + 0.6 * n);
	vec3 col = mix(vec3(0.9, 0.15, 0.02), vec3(1.0, 0.65, 0.1), smoothstep(0.2, 0.6, heat));
	col = mix(col, vec3(1.0, 0.97, 0.75), smoothstep(0.7, 1.0, heat));
	float flicker = 0.85 + 0.15 * sin(TIME * 23.0 + seed * 7.0);
	COLOR = vec4(col * heat * intensity * flicker, 1.0);
}
