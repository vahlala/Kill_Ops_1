shader_type canvas_item;
// Double saut : anneau d'air qui s'écrase sous les pieds et s'élargit.
render_mode blend_add;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y *= 2.6;                                         // ellipse aplatie (vue de côté)
	float r = length(p);
	float radius = 0.25 + 0.7 * sqrt(progress);
	float ring = smoothstep(0.16, 0.0, abs(r - radius));
	float fade = 1.0 - progress;
	vec3 col = mix(vec3(0.75, 0.95, 1.0), vec3(1.0), ring);
	COLOR = vec4(col * ring * fade * 0.9, 1.0);
}
