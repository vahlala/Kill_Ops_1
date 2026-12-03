shader_type canvas_item;
// Explosion procédurale : boule de feu en bruit fractal qui gonfle, refroidit
// (jaune -> orange -> rouge -> fumée) et se dissout. progress de 0 à 1.
#include "res://assets/shaders/bruit.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float grow = 0.35 + 0.65 * sqrt(progress);
	float n = fbm(p * 2.5 + seed + vec2(0.0, progress * 2.0));
	float n2 = fbm(p * 5.0 - seed - progress * 3.0);
	float ball = grow - r + (n - 0.5) * 0.7;
	float dissolve = progress * 1.15 - n2 * 0.6;
	float mask = smoothstep(0.0, 0.08, ball) * (1.0 - smoothstep(0.35, 0.75, dissolve + (1.0 - grow + r) * 0.4));
	float heat = clamp(ball * 2.2 - progress * 1.4 + n2 * 0.4, 0.0, 1.0);
	vec3 smoke = vec3(0.18, 0.15, 0.14) * (0.6 + n);
	vec3 fire = mix(vec3(0.85, 0.18, 0.04), vec3(1.0, 0.62, 0.12), smoothstep(0.15, 0.5, heat));
	fire = mix(fire, vec3(1.0, 0.96, 0.7), smoothstep(0.6, 0.95, heat));
	vec3 col = mix(smoke, fire, smoothstep(0.05, 0.3, heat));
	float alpha = mask * (0.85 + 0.15 * n);
	COLOR = vec4(col, alpha);
}
