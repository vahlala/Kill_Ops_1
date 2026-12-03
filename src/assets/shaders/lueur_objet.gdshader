shader_type canvas_item;
// Objets à ramasser : contour lumineux qui pulse + reflet qui balaie l'objet.

uniform vec4 glow_color : source_color = vec4(1.0, 0.9, 0.4, 1.0);
uniform float pulse_speed = 4.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// contour : un pixel transparent touchant un pixel opaque
	float n = 0.0;
	vec2 o = TEXTURE_PIXEL_SIZE;
	n += texture(TEXTURE, UV + vec2(o.x, 0.0)).a;
	n += texture(TEXTURE, UV - vec2(o.x, 0.0)).a;
	n += texture(TEXTURE, UV + vec2(0.0, o.y)).a;
	n += texture(TEXTURE, UV - vec2(0.0, o.y)).a;
	float pulse = 0.55 + 0.45 * sin(TIME * pulse_speed);
	if (c.a < 0.1 && n > 0.0) {
		c = vec4(glow_color.rgb, pulse);
	}
	// reflet diagonal qui passe toutes les 2 secondes
	float sweep = fract(TIME * 0.5) * 3.0 - 1.0;
	float band = 1.0 - smoothstep(0.0, 0.12, abs(UV.x + UV.y * 0.6 - sweep));
	c.rgb += band * 0.6 * c.a;
	COLOR = c;
}
