shader_type canvas_item;
render_mode blend_add, unshaded;

// UV.x is the sample's age, including when the front of the strip has expired.
uniform float seed = 0.0;
uniform float phase = 0.0;
uniform float alive : hint_range(0.0, 1.0) = 1.0;

float trail_hash(float p) {
	float h = fract(p * 0.1031);
	h *= h + 33.33;
	return fract(h * (h + h));
}

float trail_noise(float p) {
	float i = floor(p);
	float f = fract(p);
	return mix(trail_hash(i), trail_hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

float soft_line(float y, float radius) {
	float d = y / radius;
	return exp2(-d * d);
}

void fragment() {
	float age = clamp(UV.x, 0.0, 1.0);
	float across = UV.y * 2.0 - 1.0;
	float flow = age * 9.0 - phase * 18.0 + seed;
	float eddy = trail_noise(flow);
	float heat = 0.67 * eddy + 0.33 * trail_noise(flow * 2.37 + phase * 4.0);
	float y = across - (eddy - 0.5) * 0.095 * age;
	float fade = (1.0 - age) * (1.0 - smoothstep(0.64, 1.0, age));
	float width = mix(0.047, 0.119, fade) * (0.82 + 0.36 * heat);
	// Keep the narrowest filament visible when zooming out.
	float aa = max(width, 0.52 * fwidth(across));
	float core = soft_line(y, aa) * width / aa;
	float glow = soft_line(y, 0.16 + 0.24 * fade);
	vec3 copper = mix(vec3(1.0, 0.21, 0.04), vec3(1.0, 0.62, 0.16), fade * heat);
	vec3 light = copper * core * (0.83 + 0.52 * heat);
	light += vec3(1.0, 0.32, 0.065) * glow * (0.13 + 0.23 * heat);
	light *= fade * smoothstep(0.0, 0.018, age);

	// Pin occasional cooling flecks to the time the tip passed this location.
	float cell = (phase - age * 0.11) * 105.0 + seed;
	float scatter = trail_hash(floor(cell) + seed) * 2.0 - 1.0;
	float fleck_y = across - scatter * (0.13 + 0.85 * age);
	float fleck = soft_line(fleck_y, 0.09) * soft_line(fract(cell) - 0.5, 0.15);
	fleck *= smoothstep(0.38, 0.9, abs(scatter)) * smoothstep(0.1, 0.3, age);
	light += vec3(1.0, 0.51, 0.16) * fleck * fade;

	float head = alive * smoothstep(0.0, 0.03, age) * soft_line(age - 0.03, 0.065);
	light += vec3(1.0, 0.91, 0.78) * head * soft_line(y, 0.19) * 1.65;
	light += vec3(1.0, 0.61, 0.18) * head * soft_line(y, 0.50) * 0.68;
	light *= 1.0 - smoothstep(0.7, 1.0, abs(across));
	float opacity = min(1.0, light.r);
	COLOR = vec4(COLOR.rgb * light / max(opacity, 0.0001), COLOR.a * opacity);
}
