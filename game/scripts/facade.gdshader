shader_type spatial;
// Windows, doors and shop shutters drawn on flat walls, so detail costs no geometry.
// Vertex colour is the paint; its alpha picks the wall: 0 plain, 0.5 house, 1 shop.
// UV is metres along and up the wall, UV2 is the wall's length and height.

uniform float night = 0.0;

float inside(vec2 p, vec2 low, vec2 high) {
	vec2 s = step(low, p) * step(p, high);
	return s.x * s.y;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	float glow = 0.0;
	vec2 cell = floor(UV / vec2(2.6, 3.0));
	// Only whole bays: no half windows at corners or under the roof.
	bool whole = (cell.x + 1.0) * 2.6 <= UV2.x && cell.y * 3.0 + 2.4 <= UV2.y;
	if (COLOR.a > 0.25) {
		vec2 p = UV - cell * vec2(2.6, 3.0);
		float chance = fract(sin(dot(cell + UV2, vec2(12.9898, 78.233))) * 43758.5453);
		vec3 detail = paint;
		if (cell.y < 0.5 && COLOR.a > 0.75 && whole) {
			float slat = 0.85 + 0.15 * step(0.5, fract(p.y * 7.0));
			detail = mix(detail, vec3(0.36, 0.38, 0.40) * slat, inside(p, vec2(0.15, 0.0), vec2(2.45, 2.25)));
			vec3 board = mix(vec3(0.62, 0.2, 0.16), vec3(0.15, 0.36, 0.55), step(0.5, chance));
			board = mix(board, vec3(0.85, 0.68, 0.2), step(0.75, chance));
			detail = mix(detail, board, inside(p, vec2(0.0, 2.35), vec2(2.6, 2.85)));
		} else if (cell.y < 0.5 && mod(cell.x, 3.0) == 1.0 && whole) {
			detail = mix(detail, vec3(0.32, 0.2, 0.12), inside(p, vec2(0.8, 0.0), vec2(1.8, 2.15)));
		} else if (whole) {
			detail = mix(detail, paint * 0.7, inside(p, vec2(0.65, 0.95), vec2(1.95, 2.3)));
			float pane = inside(p, vec2(0.75, 1.05), vec2(1.85, 2.2));
			float bar = step(abs(p.x - 1.3), 0.03);
			detail = mix(detail, vec3(0.19, 0.24, 0.3), pane * (1.0 - bar));
			glow = pane * step(0.6, chance) * night;
		}
		detail = mix(detail, paint * 0.75, step(UV.y, 0.35)); // plinth
		detail = mix(detail, paint * 1.12, step(UV2.y - 0.3, UV.y)); // parapet
		float far = smoothstep(0.15, 0.5, fwidth(UV.x)); // fade out before it shimmers
		paint = mix(detail, paint * 0.88, far);
		glow *= 1.0 - far;
	}
	if (!OUTPUT_IS_SRGB) {
		paint = mix(pow((paint + 0.055) * (1.0 / 1.055), vec3(2.4)), paint * (1.0 / 12.92), lessThan(paint, vec3(0.04045)));
	}
	ALBEDO = paint;
	ROUGHNESS = 0.9;
	EMISSION = vec3(1.0, 0.72, 0.35) * glow;
}
