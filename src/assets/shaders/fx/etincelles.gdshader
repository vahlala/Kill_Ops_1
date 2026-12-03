shader_type canvas_item;
// Impact de balle : étoile d'étincelles qui jaillit puis s'éteint.
// progress va de 0 à 1 (animé par le script de l'effet).
render_mode blend_add;
#include "res://assets/shaders/bruit.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color : source_color = vec4(1.0, 0.8, 0.35, 1.0);
uniform float seed = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	// 7 rayons de longueur aléatoire
	float rays = 0.0;
	for (int i = 0; i < 7; i++) {
		float ang = 6.2831 * (float(i) / 7.0 + hash21(vec2(float(i), seed)) * 0.1);
		float len = 0.5 + 0.5 * hash21(vec2(seed, float(i)));
		float da = abs(mod(a - ang + 3.1416, 6.2831) - 3.1416);
		float reach = len * smoothstep(0.0, 0.35, progress);
		float tail = reach * 0.35 + progress * 0.4;
		rays += smoothstep(0.08, 0.0, da * r * 4.0) * step(tail, r) * step(r, reach);
	}
	float flash = smoothstep(0.35, 0.0, r) * (1.0 - smoothstep(0.0, 0.4, progress));
	float fade = 1.0 - smoothstep(0.5, 1.0, progress);
	vec3 col = mix(color.rgb, vec3(1.0), flash);
	COLOR = vec4(col * (rays + flash * 1.5) * fade, 1.0);
}
