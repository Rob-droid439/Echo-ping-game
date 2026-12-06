shader_type canvas_item;
// Echo Cartograph - main menu backdrop.
// Layered procedural skyline, violet haze, light shafts, wet street, grain.
// Everything is generated in-shader: no textures, no extra draw calls.

uniform vec3 ink : source_color = vec3(0.012, 0.010, 0.030);
uniform vec3 haze : source_color = vec3(0.18, 0.09, 0.46);
uniform vec3 neon : source_color = vec3(0.55, 0.36, 1.00);
uniform vec3 neon2 : source_color = vec3(0.22, 0.48, 1.00);
uniform vec2 parallax = vec2(0.0);
uniform float speed = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// One parallax layer of city blocks. Variable block widths, rooftop
// antennas, sparse windows with warm/cool variation, neon sign strips.
vec4 city_layer(vec2 uv, float scale, float drift, float base_h, float var_h,
		float seed, vec3 tint) {
	float x = uv.x * scale + drift;
	float id = floor(x);
	float w = fract(x);
	float r1 = hash21(vec2(id, seed));
	float r2 = hash21(vec2(id, seed + 3.1));
	float left = 0.02 + r1 * 0.17;
	float right = 0.84 + r2 * 0.14;
	float top = 0.82 - (base_h + var_h * hash21(vec2(id, seed + 1.7)));
	float body = step(top, uv.y) * step(uv.y, 0.84);
	body *= smoothstep(left, left + 0.02, w) * smoothstep(right, right - 0.02, w);

	// Rooftop antenna on tall blocks.
	float antenna = step(0.82, r2) * step(abs(w - 0.5), 0.005);
	antenna *= step(top - 0.07, uv.y) * step(uv.y, top);

	// Window grid: 5 columns x 26 floors, sparse.
	vec2 cell = vec2(floor(x * 5.0), floor(uv.y * 26.0));
	float lit = step(0.76, hash21(cell + seed * 13.0));
	vec2 g = vec2(fract(x * 5.0), fract(uv.y * 26.0));
	float win = lit * step(0.26, g.x) * step(g.x, 0.60) * step(0.34, g.y) * step(g.y, 0.68);
	win *= smoothstep(top, top + 0.03, uv.y);
	float warm = step(0.80, hash21(cell + seed + 5.0));
	vec3 wc = mix(tint * 1.55, vec3(0.95, 0.72, 0.45), warm * 0.55);

	// Vertical neon sign strip on a few blocks.
	float strip = step(0.94, r1);
	strip *= smoothstep(0.30, 0.36, w) * smoothstep(0.62, 0.56, w);
	strip *= smoothstep(top + 0.02, top + 0.05, uv.y) * step(uv.y, 0.62);

	vec3 col = tint * 0.11 + wc * win * 1.05 + neon * strip * 0.75 + tint * antenna * 0.55;
	float mask = max(body, max(antenna, strip * body));
	return vec4(col * mask, mask);
}

void fragment() {
	vec2 uv = UV + parallax;
	float t = TIME * speed;

	// Night gradient + horizon haze.
	vec3 col = mix(vec3(0.030, 0.021, 0.066), ink, smoothstep(0.0, 0.84, uv.y));
	float horizon = exp(-pow((uv.y - 0.70) * 5.0, 2.0));
	col += haze * horizon * 0.46;

	// Distant glow source behind the title block.
	vec2 glow = vec2(0.27, 0.38);
	float gd = length((uv - glow) * vec2(1.55, 1.0));
	col += neon * exp(-gd * 6.0) * 0.10;
	col += neon2 * exp(-gd * 17.0) * 0.15;

	// Sonar identity: a slow pulse ring from the glow.
	float ring_r = fract(t * 0.045) * 0.95;
	float ring = smoothstep(0.012, 0.0, abs(length((uv - glow) * vec2(1.55, 1.0)) - ring_r));
	col += neon * ring * 0.05 * (1.0 - ring_r);

	// Megastructure on the horizon: taper silhouette + edge lights + beacon.
	vec2 m = uv - vec2(0.615, 0.82);
	float mw = max(0.0001, 0.078 * (1.0 - smoothstep(0.0, 0.34, -m.y)));
	float mbody = step(abs(m.x), mw) * step(-0.34, m.y) * step(m.y, 0.0);
	float medge = smoothstep(mw, mw * 0.90, abs(m.x)) * mbody;
	float mbands = step(0.58, fract(uv.y * 34.0)) * mbody * 0.10;
	float mcore = smoothstep(0.004, 0.0, abs(m.x)) * mbody;
	float beacon = exp(-length((uv - vec2(0.615, 0.475)) * vec2(1.4, 1.0)) * 70.0);
	col += vec3(0.022, 0.017, 0.055) * mbody;
	col += neon * (medge * 0.26 + mbands * 0.55 + mcore * 0.30 + beacon * 0.85);

	// Vertical light shafts from the lower city.
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float bx = 0.13 + fi * 0.19 + 0.05 * sin(t * 0.05 + fi * 2.1) + (uv.y - 0.80) * 0.10;
		float beam = exp(-abs(uv.x - bx) * 180.0) * smoothstep(0.18, 0.82, uv.y);
		col += mix(neon2, neon, fi * 0.5) * beam * 0.030;
	}

	// Three skyline layers, far to near, with haze separation.
	vec4 c1 = city_layer(uv, 8.0, t * 0.0035, 0.20, 0.13, 1.0, vec3(0.30, 0.24, 0.62));
	vec4 c2 = city_layer(uv + vec2(0.31, 0.0), 13.0, t * 0.0060, 0.15, 0.14, 2.0, vec3(0.20, 0.20, 0.52));
	vec4 c3 = city_layer(uv + vec2(0.67, 0.0), 21.0, t * 0.0100, 0.10, 0.12, 3.0, vec3(0.10, 0.12, 0.32));
	col = mix(col, c1.rgb, c1.a * 0.52);
	col += haze * c1.a * 0.02;
	col = mix(col, c2.rgb, c2.a * 0.70);
	col += haze * c2.a * 0.02;
	col = mix(col, c3.rgb, c3.a * 0.90);

	// Wet street band: horizontal light streaks, darker asphalt.
	float street = smoothstep(0.82, 0.90, uv.y);
	vec2 sg = vec2(floor(uv.x * 42.0), 1.0);
	vec3 sc = mix(neon2, neon, hash21(sg));
	float streak = vnoise(vec2(uv.x * 28.0, uv.y * 80.0 + t * 0.30));
	col += sc * street * (0.025 + streak * 0.045);
	col *= mix(1.0, 0.62, street);

	// Fog banks.
	float fog = vnoise(vec2(uv.x * 2.6 + t * 0.012, uv.y * 7.0 - t * 0.008));
	col += haze * fog * 0.045 * smoothstep(0.18, 0.86, uv.y);

	// CRT scanlines + film grain.
	col *= 1.0 - 0.030 * (0.5 + 0.5 * sin(uv.y * 1450.0));
	float grain = hash21(uv * vec2(1920.0, 1080.0) + fract(t) * 91.0);
	col += (grain - 0.5) * 0.022;

	// Vignette keeps the menu column readable.
	float vig = smoothstep(1.15, 0.22, length((uv - 0.5) * vec2(1.22, 1.0)));
	col *= mix(0.32, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
