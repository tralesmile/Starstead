shader_type canvas_item;
// A mirrored prop lying on the water: only shows where the ground shader paints water (same warped sdf),
// breaks into wavering 2 px rows and fades away from the foot of the thing it mirrors.

uniform sampler2D data : filter_linear;
uniform float data_size = 66.0;
uniform float data_pad = 1.0;
uniform vec2 origin_tiles = vec2(0.0);
uniform float sdf_range = 8.0;
uniform float foot_y = 0.0;
uniform float phase = 0.0;

varying vec2 wpos;
varying vec4 tint;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return 0.55 * vnoise(p) + 0.3 * vnoise(p * 2.13 + 7.0) + 0.15 * vnoise(p * 4.4 + 19.0); }
float sdf_at(vec2 tile) {
	vec2 warp = vec2(fbm(tile * 0.9), fbm(tile * 0.9 + 17.3)) - 0.5;
	float r = texture(data, (tile - origin_tiles + data_pad + warp * 0.9) / data_size).r;
	return (r - 0.5) * 2.0 * sdf_range + (fbm(tile * 2.5) - 0.5) * 0.5;
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; tint = COLOR; }

void fragment() {
	vec2 px = floor(wpos) + 0.5;
	vec2 tile = px / 32.0;
	float down = max(px.y - foot_y, 0.0);
	float row = floor(px.y / 2.0);
	float shift = floor(sin(row * 0.85 - TIME * 2.4 + phase) * min(0.6 + down * 0.04, 3.2) + 0.5);
	vec4 c = texture(TEXTURE, UV + vec2(shift * TEXTURE_PIXEL_SIZE.x, 0.0));
	float sdf = sdf_at(tile);
	float bank = step(0.42, sdf_at(tile - vec2(0.0, 0.55)));   // the stone face under a bank stays dry
	float water = step(sdf, mix(-0.1, -0.55, bank));
	float gap = step(0.84, fract(row * 0.171 - TIME * 0.3 + vnoise(vec2(px.x * 0.07, row * 0.4)) * 0.5));
	float fade = 1.0 - 0.65 * smoothstep(24.0, 104.0, down);
	COLOR = vec4(mix(c.rgb * tint.rgb, vec3(0.08, 0.32, 0.40), 0.46), c.a * water * fade * (1.0 - gap * 0.75) * tint.a);
}
