shader_type canvas_item;
// Echo Cartograph - catch cinematic overlay.
// Screen-space glitch: block tearing, RGB split, scanlines, grain, red
// impact flash and a hard blackout. Driven entirely by uniforms so the
// game-over script owns the timing (real time, unaffected by slow-mo).

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensity = 0.0;
uniform float flash = 0.0;
uniform float blackout = 0.0;
uniform float time_s = 0.0;
uniform vec3 danger : source_color = vec3(1.0, 0.10, 0.28);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = time_s;
	float k = clamp(intensity, 0.0, 1.0);

	// Horizontal block tearing: only a few bands slip at a time.
	float band = floor(uv.y * 26.0);
	float rnd = hash21(vec2(band, floor(t * 26.0)));
	float slip = (rnd - 0.5) * 0.10 * k * step(0.62, rnd);
	vec2 off = vec2(slip, 0.0);

	// Chromatic aberration grows toward the edges.
	vec2 dir = uv - 0.5;
	float ca = (0.0035 + 0.006 * length(dir)) * k;
	vec3 col;
	col.r = texture(screen_tex, uv + off + dir * ca).r;
	col.g = texture(screen_tex, uv + off).g;
	col.b = texture(screen_tex, uv + off - dir * ca).b;

	// Torn scanline rows and coarse grain.
	float scan = 0.5 + 0.5 * sin(uv.y * 1080.0 + t * 40.0);
	col *= 1.0 - 0.16 * k * scan;
	float grain = hash21(uv * vec2(1920.0, 1080.0) + fract(t) * 77.0);
	col += (grain - 0.5) * 0.10 * k;

	// Desaturate the frame as the signal dies.
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(lum), 0.35 * k);

	// Red impact flash, stronger at the edges (vignette pressure).
	float vig = smoothstep(0.85, 0.15, length(dir * vec2(1.25, 1.0)));
	col = mix(col, danger, flash * (0.30 + 0.45 * (1.0 - vig)));
	col += danger * flash * 0.25;

	// Dead-signal blackout.
	col = mix(col, vec3(0.0), clamp(blackout, 0.0, 1.0));

	COLOR = vec4(col, 1.0);
}
