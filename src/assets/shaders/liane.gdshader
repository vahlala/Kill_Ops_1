shader_type canvas_item;

uniform float strength = 3.0;
uniform float speed = 1.2;
uniform float phase = 0.0;

void fragment() {
	float bend = UV.y * UV.y;
	float sway = sin(TIME * speed + phase + UV.y * 2.0) * strength * bend;
	vec2 uv = UV - vec2(sway * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0) {
		c.a = 0.0;
	}
	COLOR = c;
}
