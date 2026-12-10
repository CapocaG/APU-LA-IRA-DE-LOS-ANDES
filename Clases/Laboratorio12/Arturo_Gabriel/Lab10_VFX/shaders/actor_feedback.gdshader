shader_type canvas_item;

uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.83, 0.61, 1.0);
uniform sampler2D noise_texture : filter_nearest, repeat_enable;
uniform bool use_local_noise = false;
varying vec2 model_position;

uniform float threshold : hint_range(0.0, 1.0) = 0.0;
uniform float edge_width : hint_range(0.005, 0.2) = 0.075;
uniform vec4 edge_color : source_color = vec4(1.0, 0.44, 0.16, 1.0);

void vertex() {
	model_position = VERTEX;
}

void fragment() {
	vec4 base = COLOR;
	// Conserva la transparencia de la textura y del modulate del actor.
	vec3 surface = mix(base.rgb, flash_color.rgb, hit_flash);
	if (threshold > 0.0) {
		// Los Polygon2D sin textura carecen de un mapa UV util para este patron.
		vec2 noise_uv = use_local_noise ? model_position * 0.018 + vec2(0.5) : UV;
		float noise_value = texture(noise_texture, noise_uv).r;
		if (noise_value < threshold || threshold >= 1.0) {
			discard;
		}
		float edge = 1.0 - smoothstep(threshold, threshold + edge_width, noise_value);
		surface = mix(surface, edge_color.rgb, edge);
	}
	COLOR = vec4(surface, base.a);
}
