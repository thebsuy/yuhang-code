shader_type canvas_item;

// Clockwise radians in ship space. The two 1774 x 887 hulls point right.
uniform float gimbal : hint_range(-0.174533, 0.174533) = 0.0;
uniform bool patrol = false;

varying vec4 sprite_tint;

void vertex() {
	// Preserve modulation without multiplying by the original silhouette's alpha.
	sprite_tint = COLOR;
}

void fragment() {
	vec2 sample_uv = UV;
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	float pivot_x = patrol ? 188.0 : 116.0;
	if (gimbal != 0.0 && pixel.x > 24.0 && pixel.x < pivot_x) {
		vec2 centers = patrol ? vec2(319.0, 568.0) : vec2(308.0, 595.0);
		vec2 pivot = vec2(pivot_x, pixel.y < 443.5 ? centers.x : centers.y);
		vec2 p = pixel - pivot;

		// Rotate the rim rigidly. Reduce motion inside the collar and pin the armor.
		float rim_end = patrol ? 104.0 : 65.0;
		float joint = 1.0 - smoothstep(rim_end, pivot_x, pixel.x);
		float collar = 1.0 - smoothstep(rim_end - 14.0, rim_end + 16.0, pixel.x);
		float side = smoothstep(54.0, 89.0, abs(p.y));
		float band = 1.0 - smoothstep(90.0, 122.0, abs(p.y));
		float angle = gimbal * mix(joint, collar, side) * band;
		float c = cos(angle);
		float s = sin(angle);

		// Inverse sample so the rotating rim covers previously transparent pixels.
		vec2 source = vec2(c * p.x + s * p.y, c * p.y - s * p.x);
		sample_uv += (source - p) * TEXTURE_PIXEL_SIZE;
	}
	COLOR = texture(TEXTURE, sample_uv) * sprite_tint;
}
