shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Elapsed simulation time keeps both the optics and their highlights still on pause.
uniform float phase = 0.0;
uniform float velocity : hint_range(0.0, 1.0) = 0.0;

float bell(float x) {
	return exp2(-x * x);
}

void fragment() {
	vec2 p = UV * vec2(1480.0, 310.0) - vec2(740.0, 0.0);
	float x = p.x / 680.0;
	float h = 259.0 - p.y;
	float t = phase;
	vec3 ice = vec3(0.22, 0.91, 1.0);
	vec3 blue = vec3(0.07, 0.39, 1.0);
	float fade = 1.0 - smoothstep(0.77, 1.075, abs(x));

	// The projection film dissolves on all four edges. A travelling caustic
	// reveals short sections of its rolled surface instead of a closed frame.
	float arch = 65.0 - 24.0 * x * x - 34.0 * bell(x * 3.3);
	float foot = 207.0 - 9.0 * x * x + 8.0 * bell(x * 3.0);
	float roof = p.y - arch;
	float base = p.y - foot;
	float film = smoothstep(-23.0, 24.0, roof) * (1.0 - smoothstep(-16.0, 24.0, base)) * fade;
	float glint = bell((x - 0.77 * sin(t * 0.78)) * 6.5);
	float echo = bell((x + 0.81 * sin(t * 0.63 + 2.1)) * 8.0);
	float sweep = bell((p.y - 120.0 + 96.0 * cos(t * 1.3 + 0.9 * x)) * 0.052);
	float grain = 0.5 + 0.5 * sin(roof * 1.15 + 1.5 * t);
	vec2 cell = abs(fract(vec2(p.x, roof) / 17.0 + 0.5) - 0.5) * 17.0;
	float dots = bell(length(cell) * 0.65) * (0.115 + 0.27 * sweep);
	vec3 layer = vec3(0.002, 0.022, 0.053) + vec3(0.05, 0.31, 0.51) *
		(0.068 + 0.021 * grain + 0.093 * sweep + 0.053 * glint + dots);
	layer *= film;
	float rim = (0.22 + 0.60 * glint + 0.27 * echo) * (bell(roof * 0.56) + 0.28 * bell(roof * 0.12));
	rim += (0.18 + 0.50 * echo) * (bell(base * 0.54) + 0.32 * bell(base * 0.09));
	layer += mix(blue, ice, 0.60 + 0.36 * glint) * rim * fade;
	layer += blue * fade * (0.17 * bell((roof + 7.0) * 0.27) + 0.13 * bell((base - 6.0) * 0.33));

	// One continuous slit. Ray angles drift independently and spread out
	// under the display, with a second set rising behind the telemetry.
	float above = max(h, 0.0);
	float u = p.x / (91.0 + 7.8 * above);
	float envelope = (1.0 - smoothstep(0.68, 1.09, abs(u))) *
		smoothstep(-2.0, 3.0, h) * (1.0 - smoothstep(45.0, 160.0, h));
	float a = u * 19.0 + 1.3 * sin(t * 1.5 + 7.0 * u) + t * 0.89;
	float rays = pow(abs(sin(a)), 9.0) + 0.38 * pow(abs(cos(a * 2.37 - t * 2.0)), 12.0);
	float focus = bell(11.0 * (u - 0.51 * sin(1.23 * t))) + bell(13.0 * (u + 0.63 * cos(t * 0.94)));
	float pulse = 0.86 + 0.14 * sin(phase * 3.4) + 0.16 * velocity;
	float light = (0.21 + 0.39 * rays + 0.34 * focus + 0.28 * bell(u * 5.0)) * pulse;
	light *= envelope * fade * (1.0 - 0.72 * film) / (1.0 + 0.017 * above);
	layer += mix(blue, ice, 0.49 + 0.30 * cos(u * 6.2 + t)) * light;
	layer += ice * pulse * bell(p.x / 105.0) * (0.5 * bell(h / 15.0) + 0.9 * bell(h / 3.0));

	// Soft emission trailing the active speed scale.
	float dist = length(p - vec2(392.0, 180.0)) - 94.0;
	float angle = atan(p.x - 392.0, 180.0 - p.y);
	float progress = (angle + 1.36) / 2.72;
	float arc = smoothstep(-0.04, 0.03, progress) * (1.0 - smoothstep(0.98, 1.04, progress));
	float cursor = bell((progress - velocity) * 23.0);
	layer += ice * arc * (0.12 + 0.48 * cursor + 0.16 * step(progress, velocity)) * bell(dist / 10.0);
	// Split, counter-rotating light traces around the emitter axis.
	vec2 axis = p - vec2(0.0, 127.0);
	float r = length(axis);
	float spin = atan(axis.y, axis.x + 0.00001);
	float spoke = pow(0.5 + 0.5 * cos(3.0 * spin - t * 1.8), 3.0);
	float glimmer = pow(0.5 + 0.5 * cos(2.0 * spin + t * 1.3), 4.0);
	layer += ice * spoke * (0.85 * bell((r - 62.0) * 0.65) + 0.24 * bell((r - 62.0) * 0.13));
	layer += vec3(0.34, 0.55, 1.0) * glimmer * (0.91 * bell((r - 69.0) * 0.6) + 0.28 * bell((r - 69.0) * 0.11));
	layer += blue * (0.18 + 0.12 * sin(t * 2.4)) * bell(r * 0.025);
	// A pair of inclined light rings passes in front of and behind the core.
	if (r < 42.0) {
		float orbit = t * 0.49 + 0.42;
		for (int i = 0; i < 2; i++) {
			vec2 dir = vec2(cos(orbit), sin(orbit));
			vec2 q = vec2(dot(axis, dir), dot(axis, vec2(-dir.y, dir.x)));
			float tilt = 0.44 + 0.13 * sin(t + float(i) * 2.1);
			float edge = length(vec2(q.x * tilt, q.y)) - 34.0 * tilt;
			float side = smoothstep(-12.0, 15.0, q.y);
			layer += mix(ice, vec3(0.37, 1.0, 0.74), float(i)) *
				(0.42 + 0.51 * side) * (bell(edge / 1.28) + 0.23 * bell(edge / 4.0));
			orbit += 1.57;
		}
		layer += ice * pulse * (bell(r / 13.0) + 0.44 * bell(axis.x / 25.0) * bell(axis.y / 1.8));
		layer += vec3(0.96, 1.0, 1.0) * bell(r / 6.0);
	}
	float opacity = min(1.0, film * 0.72 + layer.b * 0.37);
	COLOR = vec4(layer * COLOR.rgb, opacity) * COLOR.a;
}
