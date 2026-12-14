shader_type canvas_item;
render_mode unshaded;
uniform float phase = 0.0;
void fragment() {
	vec4 hull = texture(TEXTURE, UV);
	vec2 d = fwidth(UV) * 1.1;
	float edge = min(texture(TEXTURE, UV + vec2(d.x, 0.0)).a, texture(TEXTURE, UV - vec2(d.x, 0.0)).a);
	edge = min(edge, min(texture(TEXTURE, UV + vec2(0.0, d.y)).a, texture(TEXTURE, UV - vec2(0.0, d.y)).a));
	float sweep = sin(phase * 1.6) * 0.55 + 0.5;
	float scan = exp2(-pow(abs(UV.x - sweep) * 13.0, 2.0));
	float value = 0.12 + dot(hull.rgb, vec3(0.4, 0.8, 0.2)) + 0.69 * (1.0 - edge) + 0.37 * scan;
	vec3 tint = mix(vec3(0.015, 0.20, 0.32), vec3(0.47, 0.97, 1.0), value);
	COLOR = vec4(tint, hull.a * COLOR.a);
}
