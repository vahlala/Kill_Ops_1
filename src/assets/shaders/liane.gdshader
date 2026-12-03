shader_type canvas_item;
// Liane suspendue : accrochée en haut, elle se balance de plus en plus vers le bas.
// À poser sur un Sprite2D (UV.y = 0 en haut, 1 en bas). Le décalage est fait dans
// le fragment pour courber la liane au lieu de simplement l'incliner.

uniform float strength = 3.0;
uniform float speed = 1.2;
uniform float phase = 0.0;

void fragment() {
	float bend = UV.y * UV.y;                          // plus libre vers le bas
	float sway = sin(TIME * speed + phase + UV.y * 2.0) * strength * bend;
	vec2 uv = UV - vec2(sway * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0) {
		c.a = 0.0;
	}
	COLOR = c;
}
