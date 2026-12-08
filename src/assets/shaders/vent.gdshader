shader_type canvas_item;

uniform float strength = 2.5;
uniform float speed = 1.6;
uniform float gust_scale = 0.012;
uniform float tile_px = 16.0;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 tile = TEXTURE_PIXEL_SIZE * tile_px;
	vec2 origin = floor(UV / tile + 0.0001) * tile;
	float local_y = (UV.y - origin.y) / tile.y;
	float column = floor(world_pos.x / tile_px);
	float gust = 0.6 + 0.4 * sin(world_pos.x * gust_scale + TIME * 0.7);
	float sway = sin(TIME * speed + column * 1.7) * strength * gust * pow(1.0 - local_y, 1.5);
	vec2 uv = UV - vec2(sway * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < origin.x || uv.x > origin.x + tile.x) {
		c.a = 0.0;
	}
	COLOR = c * COLOR;
}
