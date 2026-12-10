shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float speed = 3.0;
uniform float intensity : hint_range(0.0, 1.0) = 0.65;

void fragment() {
	float pulse = 0.5 + 0.5 * sin(TIME * speed);
	vec4 base = COLOR;
	COLOR = vec4(base.rgb, base.a * mix(1.0 - intensity, 1.0, pulse));
}
