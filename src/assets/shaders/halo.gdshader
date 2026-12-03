shader_type canvas_item;
// Halo de lumière doux (torches, plasma, balises) : disque dégradé qui respire.
render_mode blend_add;

uniform vec4 color : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float strength = 0.5;
uniform float pulse_speed = 3.0;
uniform float pulse_amount = 0.15;
uniform float seed = 0.0;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float glow = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	float pulse = 1.0 + pulse_amount * sin(TIME * pulse_speed + seed * 5.0)
			+ pulse_amount * 0.5 * sin(TIME * pulse_speed * 2.7 + seed);
	COLOR = vec4(color.rgb * glow * strength * pulse, 1.0);
}
