shader_type canvas_item;
#include "res://assets/shaders/bruit.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec4 shallow_color : source_color = vec4(0.25, 0.70, 0.72, 0.55);
uniform vec4 deep_color : source_color = vec4(0.04, 0.22, 0.32, 0.92);
uniform vec4 foam_color : source_color = vec4(0.92, 1.0, 0.98, 1.0);
uniform float wave_height = 2.0;
uniform float wave_speed = 1.6;
uniform float refraction = 3.0;
uniform float depth_px = 56.0;
uniform vec2 rect_size = vec2(64.0, 64.0);

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = UV * rect_size;
	float t = TIME * wave_speed;
	float surf = wave_height * (0.6 * sin(world_pos.x * 0.09 + t * 1.3)
			+ 0.3 * sin(world_pos.x * 0.21 - t * 1.9) + 0.25 * sin(world_pos.x * 0.047 + t * 0.7));
	surf += wave_height;
	float d = px.y - surf;
	if (d < 0.0) {
		discard;
	}
	vec2 wobble = vec2(sin(world_pos.y * 0.25 + t * 2.0 + world_pos.x * 0.05),
			cos(world_pos.x * 0.18 + t * 1.7)) * refraction * SCREEN_PIXEL_SIZE;
	vec3 behind = texture(screen_tex, SCREEN_UV + wobble).rgb;
	float depth = clamp(d / depth_px, 0.0, 1.0);
	vec4 water = mix(shallow_color, deep_color, depth);
	vec3 col = mix(behind, water.rgb, water.a);
	float c = voronoi(world_pos * 0.09 + vec2(t * 0.15, t * 0.05), t * 0.8);
	float caustic = pow(1.0 - smoothstep(0.0, 0.55, c), 3.0) * (1.0 - depth) * 0.45;
	col += vec3(0.6, 0.95, 1.0) * caustic;
	float sparkle = step(0.994, hash21(floor(world_pos / 2.0) + floor(TIME * 6.0))) * (1.0 - depth);
	col += vec3(sparkle) * 0.6;
	float foam_noise = value_noise(vec2(world_pos.x * 0.25 + t * 2.0, TIME));
	float foam = 1.0 - smoothstep(0.0, 1.5 + foam_noise * 1.5, d);
	col = mix(col, foam_color.rgb, foam * 0.9);
	COLOR = vec4(col, 1.0);
}
