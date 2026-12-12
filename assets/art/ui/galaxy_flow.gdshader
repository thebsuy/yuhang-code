shader_type canvas_item;
render_mode unshaded;

uniform bool motion_enabled = true;

void fragment() {
	vec4 scene_color;
	if (motion_enabled && UV.x < 0.42) {
		float aspect = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
		vec2 from_core = (UV - vec2(-0.015, 0.465)) * vec2(aspect, 1.0);
		float radius = length(from_core);
		float angle = atan(from_core.y, from_core.x);
		vec2 tangent = vec2(-from_core.y, from_core.x) / max(radius, 0.001);
		tangent.x /= aspect;

		// Let the dust move along the arms, keeping the core and right-hand sky fixed.
		float arm_mask = smoothstep(0.065, 0.19, radius) * (1.0 - smoothstep(0.29, 0.42, UV.x));
		float phase = radius * 42.0 - angle * 5.0 - TIME * 0.75;
		float drift = sin(phase) * 0.0065 + sin(radius * 96.0 + angle * 8.0 - TIME * 1.18) * 0.0021;
		vec2 sample_uv = clamp(UV + tangent * drift * arm_mask, vec2(0.0), vec2(1.0));
		scene_color = texture(TEXTURE, sample_uv);

		float luminance = dot(scene_color.rgb, vec3(0.2126, 0.7152, 0.0722));
		float dust_mask = smoothstep(0.035, 0.28, luminance) * (1.0 - smoothstep(0.64, 0.94, luminance));
		scene_color.rgb *= 1.0 + arm_mask * dust_mask * sin(phase + 1.0) * 0.17;
	} else {
		scene_color = texture(TEXTURE, UV);
	}
	COLOR = scene_color;
}
