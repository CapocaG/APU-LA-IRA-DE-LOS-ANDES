shader_type canvas_item;
render_mode unshaded;

uniform float amplitude : hint_range(0.0, 0.15) = 0.025;
uniform float frequency = 27.0;
uniform float speed = 2.5;

void fragment() {
	vec2 bent_uv = UV;
	bent_uv.x += sin(UV.y * frequency + TIME * speed) * amplitude;
	vec4 effect = texture(TEXTURE, clamp(bent_uv, vec2(0.0), vec2(1.0)));
	float fade = smoothstep(0.0, 0.11, UV.y) * (1.0 - smoothstep(0.86, 1.0, UV.y));
	COLOR = vec4(effect.rgb, effect.a * fade);
}
