shader_type canvas_item;
// Eau de rivière : surface ondulée avec écume, réfraction de ce qui est derrière
// (l'écran), dégradé de profondeur, caustiques animées et reflets scintillants.
// À poser sur un ColorRect dont le haut est la surface de l'eau.
#include "res://assets/shaders/bruit.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec4 shallow_color : source_color = vec4(0.25, 0.70, 0.72, 0.55);
uniform vec4 deep_color : source_color = vec4(0.04, 0.22, 0.32, 0.92);
uniform vec4 foam_color : source_color = vec4(0.92, 1.0, 0.98, 1.0);
uniform float wave_height = 2.0;          // en pixels
uniform float wave_speed = 1.6;
uniform float refraction = 3.0;           // déformation de l'image derrière, en pixels
uniform float depth_px = 56.0;            // hauteur du dégradé de profondeur
uniform vec2 rect_size = vec2(64.0, 64.0); // taille du rectangle d'eau (réglée par le niveau)

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = UV * rect_size;                   // position locale en pixels
	float t = TIME * wave_speed;
	// hauteur de la surface à cette colonne (somme de vagues)
	float surf = wave_height * (0.6 * sin(world_pos.x * 0.09 + t * 1.3)
			+ 0.3 * sin(world_pos.x * 0.21 - t * 1.9) + 0.25 * sin(world_pos.x * 0.047 + t * 0.7));
	surf += wave_height;
	float d = px.y - surf;                     // profondeur sous la surface (px)
	if (d < 0.0) {
		discard;
	}
	// réfraction : on lit l'écran légèrement décalé par des ondulations
	vec2 wobble = vec2(sin(world_pos.y * 0.25 + t * 2.0 + world_pos.x * 0.05),
			cos(world_pos.x * 0.18 + t * 1.7)) * refraction * SCREEN_PIXEL_SIZE;
	vec3 behind = texture(screen_tex, SCREEN_UV + wobble).rgb;
	float depth = clamp(d / depth_px, 0.0, 1.0);
	vec4 water = mix(shallow_color, deep_color, depth);
	vec3 col = mix(behind, water.rgb, water.a);
	// caustiques : réseau lumineux qui bouge, plus fort près de la surface
	float c = voronoi(world_pos * 0.09 + vec2(t * 0.15, t * 0.05), t * 0.8);
	float caustic = pow(1.0 - smoothstep(0.0, 0.55, c), 3.0) * (1.0 - depth) * 0.45;
	col += vec3(0.6, 0.95, 1.0) * caustic;
	// reflets scintillants
	float sparkle = step(0.994, hash21(floor(world_pos / 2.0) + floor(TIME * 6.0))) * (1.0 - depth);
	col += vec3(sparkle) * 0.6;
	// écume sur la ligne de surface
	float foam_noise = value_noise(vec2(world_pos.x * 0.25 + t * 2.0, TIME));
	float foam = 1.0 - smoothstep(0.0, 1.5 + foam_noise * 1.5, d);
	col = mix(col, foam_color.rgb, foam * 0.9);
	COLOR = vec4(col, 1.0);
}
