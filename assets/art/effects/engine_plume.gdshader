shader_type canvas_item;
render_mode unshaded, blend_add;

// Anchor UV (1, 0.5) under the nozzle. The carrier sets the jet length.
uniform float phase = 0.0;
uniform float thrust : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
uniform float heat = 0.0;
uniform vec4 halo_tint : source_color;
uniform vec4 mantle_tint : source_color;
uniform vec4 core_tint : source_color;

float plume_hash(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// Smoothly advected noise keeps adjacent frames coherent at small sprite sizes.
float plume_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float lo = mix(plume_hash(i), plume_hash(i + vec2(1.0, 0.0)), f.x);
	float hi = mix(plume_hash(i + vec2(0.0, 1.0)), plume_hash(i + vec2(1.0)), f.x);
	return mix(lo, hi, f.y) * 2.0 - 1.0;
}

float plume_bell(float d) {
	return exp(-d * d);
}

void fragment() {
	float power = clamp(thrust, 0.0, 1.0);
	float x = 1.0 - UV.x;
	float y = 2.0 * UV.y - 1.0;
	float t = phase;
	vec2 flow = vec2(4.8 * x - 3.9 * t, 3.1 * y) + vec2(7.13, 3.79) * seed;
	float drift = plume_noise(flow);
	float fine = plume_noise(flow * vec2(1.85, 2.7) + vec2(-1.3 * t, 9.7));
	float detail = 1.0 - smoothstep(0.06, 0.22, fwidth(y));
	float eddy = drift + 0.38 * fine * detail;

	// Fixed expansion and taper. Only the hot gas inside the envelope moves.
	float spread = 0.39 + 0.075 * smoothstep(0.0, 0.12, x);
	float radius = spread * (1.0 - 0.83 * smoothstep(0.08, 1.02, x));
	float r = abs(y - 0.048 * x * eddy) / radius;
	float fade = 1.0 - smoothstep(0.42, 0.99, x);
	float edge = 1.0 - smoothstep(0.75, 1.0, abs(y));
	float mouth = 1.0 / (1.0 + heat * 0.46);
	float aperture = 1.0 - smoothstep(0.35 * mouth + 1.8 * x, 0.46 * mouth + 4.0 * x, abs(y));
	float halo = plume_bell(y / (radius + 0.20)) * exp(-1.65 * x);
	float sheath = plume_bell(r * 1.04) * (1.0 - 0.58 * x);
	float rim = plume_bell((r - 0.83) * 5.5) * exp(-3.5 * x);

	// Successively weaker compression cells and axial filaments.
	float wave = cos(25.0 * x + 5.0 * x * x + 0.23 * eddy);
	float hot_width = 0.48 + 0.15 * wave * exp(-1.9 * x);
	float core = plume_bell(r / hot_width) * exp(-3.15 * x);
	float filament = plume_bell((r - 0.38 + 0.09 * eddy) * 7.0);
	float lip = (1.0 - smoothstep(0.74, 1.05, r)) * plume_bell(x * 12.0);

	vec3 glow = halo_tint.rgb * halo * 0.59;
	glow += mantle_tint.rgb * (sheath * (0.78 + 0.14 * eddy) + 0.45 * rim);
	glow += mantle_tint.rgb * filament * sheath * (0.18 + 0.10 * drift);
	glow += core_tint.rgb * (core * (1.18 + 0.16 * wave + 0.14 * eddy) + 0.74 * lip);

	// Moving bands stay inside the jet, leaving its mouth, tip and halo steady.
	float bands = sin(26.7 * x - 20.5 * t + seed + 1.8 * r * r + 0.35 * eddy);
	float inner = plume_bell(1.65 * r) * smoothstep(0.055, 0.16, x) * (1.0 - smoothstep(0.55, 0.77, x));
	glow *= 1.0 + bands * inner * mix(0.31, 0.16, smoothstep(0.70, 1.0, power));

	// Factor additive radiance into straight color and alpha, preserving modulation.
	glow *= aperture * edge * fade * power;
	float opacity = min(max(glow.r, max(glow.g, glow.b)), 1.0);
	COLOR = vec4(min(glow / max(opacity, 0.0001), vec3(1.0)), opacity) * COLOR;
}
