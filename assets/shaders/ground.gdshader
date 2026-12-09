shader_type canvas_item;
// Procedural painted ground for one 64x64-tile chunk (2048x2048 px).
// data texture (64x64, linear): R = signed distance to shore in tiles (0.5 = shore, <0.5 water),
// G = path mask, B = dirt mask. Everything is snapped to the world pixel grid for a pixel-art look.

uniform sampler2D data : filter_linear;
uniform float chunk_px = 2048.0;
uniform float sdf_range = 8.0;
uniform float data_size = 64.0;     // data texture side in texels (64 + 2 * pad)
uniform float data_pad = 0.0;
uniform vec2 origin_tiles = vec2(0.0);   // chunk origin in world tiles (0 for the homestead); data lookups stay chunk-local

// palette
const vec3 DEEP = vec3(0.075, 0.25, 0.31);
const vec3 MID = vec3(0.13, 0.40, 0.42);
const vec3 SHALLOW = vec3(0.33, 0.62, 0.56);
const vec3 SUNK_ROCK = vec3(0.50, 0.72, 0.64);
const vec3 GRASS_D = vec3(0.24, 0.44, 0.16);
const vec3 GRASS_M = vec3(0.39, 0.58, 0.20);
const vec3 GRASS_L = vec3(0.58, 0.70, 0.28);
const vec3 DRY = vec3(0.74, 0.69, 0.36);
const vec3 DIRT_D = vec3(0.55, 0.32, 0.17);
const vec3 DIRT_M = vec3(0.72, 0.45, 0.24);
const vec3 DIRT_L = vec3(0.83, 0.58, 0.34);
const vec3 STONE_D = vec3(0.42, 0.44, 0.42);
const vec3 STONE_M = vec3(0.68, 0.69, 0.64);
const vec3 STONE_L = vec3(0.86, 0.86, 0.80);
const vec3 MOSS = vec3(0.45, 0.60, 0.25);
uniform vec3 season_mul = vec3(1.0);
uniform float season_frost = 0.0;
uniform float wet = 0.0;             // rain on city asphalt: darker surface, sky-coloured puddles with sparkles
uniform sampler2D puddle_tex : filter_linear, repeat_enable;   // PuddleMath field: the same water the game splashes in

vec3 sg(vec3 c) {
	vec3 t = c * season_mul;
	return mix(t, vec3(0.90, 0.95, 1.0) * (0.75 + 0.25 * t.g), season_frost);
}


// winter dusts the paths with frost, less than it whitens the grass
vec3 sg_dirt(vec3 c) { return mix(c, vec3(0.88, 0.90, 0.96), season_frost * 0.35); }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * vnoise(p); p *= 2.03; a *= 0.5; }
	return v;
}
// voronoi: x = distance to nearest centre, y = edge distance (F2-F1), zw = cell id
vec4 voronoi(vec2 p) {
	vec2 n = floor(p); vec2 f = fract(p);
	float d1 = 8.0; float d2 = 8.0; vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 o = hash2(n + g) * 0.8 + 0.1;
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; id = n + g; } else if (d < d2) { d2 = d; }
	}
	return vec4(d1, d2 - d1, id);
}
float sdf_at(vec2 tile) {
	vec2 warp = vec2(fbm(tile * 0.9), fbm(tile * 0.9 + 17.3)) - 0.5;
	float r = texture(data, (tile - origin_tiles + data_pad + warp * 0.9) / data_size).r;
	return (r - 0.5) * 2.0 * sdf_range + (fbm(tile * 2.5) - 0.5) * 0.5;
}
float puddle_at(vec2 wpx) { return smoothstep(0.58, 0.68, texture(puddle_tex, (floor(wpx) + 0.5) / 1024.0).r) * wet; }   // = PuddleMath.noise_at (4px texels, 256 side)
// a puddle over wet ground: damp halo, soft one-step edge, water, shaded north bank and a lit south lip (SEEN = 0.35)
vec3 puddle_paint(vec3 ground, vec2 wpx, float m, vec3 water, vec3 lip, float opacity) {
	vec3 c = ground * (1.0 - 0.13 * step(0.07, m) - 0.15 * step(0.2, m));             // darker wet rim in two crisp steps
	c = mix(c, water, opacity * (0.4 * step(0.29, m) + 0.6 * step(0.35, m)));
	c = mix(c, c * 0.86, smoothstep(0.75, 1.0, m));                                   // deeper middle
	if (m >= 0.35) {
		if (puddle_at(wpx - vec2(0.0, 2.0)) < 0.35) c *= 0.8;                          // the near bank shades the water's top edge
		else if (puddle_at(wpx + vec2(0.0, 1.0)) < 0.35) c = mix(c, lip, 0.55);        // sky catches the lower lip
		else if (puddle_at(wpx + vec2(0.0, 3.0)) < 0.35) c = mix(c, lip, 0.16);
	}
	return c;
}
float rain_ring(vec2 wpx) {
	// one expanding drop ring per 22px patch, each on its own beat
	vec2 c = floor(wpx / 22.0);
	float ph = fract(TIME * 1.1 + hash(c + 3.0));
	vec2 centre = (c + 0.35 + 0.3 * hash2(c + 11.0)) * 22.0;
	return step(abs(length((wpx - centre) * vec2(1.0, 1.9)) - ph * 8.0), 0.9) * (1.0 - ph);
}
float band(float v, float steps) { return floor(v * steps + 0.5) / steps; }

// ---------------- Port Halden ground. All detail is computed on integer world pixels; light from the top-left. ----------------
// cell kinds from the data texture: 0 asphalt, 1 paving, 2 anything else (grass, dirt, water)
int cell_kind(ivec2 t) {
	vec4 c = texelFetch(data, clamp(t, ivec2(0), ivec2(int(data_size) - 1)), 0);
	if (c.g > 0.5 && c.a < 0.75) return c.a < 0.25 ? 0 : 1;
	return 2;
}
// distance in whole pixels (0 = touching) from local pixel lp (0..31) to the neighbouring cell in direction o
float nb_dist(vec2 lp, ivec2 o) {
	float dx = o.x < 0 ? lp.x : (o.x > 0 ? 31.0 - lp.x : 0.0);
	float dy = o.y < 0 ? lp.y : (o.y > 0 ? 31.0 - lp.y : 0.0);
	return max(dx, dy);
}
float ihash(vec2 p) { return hash(mod(p, 241.0)); }

// small running-bond paving stones: 11px courses, joints jittered so widths run 9..23px; grout + 1px bevels
vec3 paving_stones(vec2 ip, float edge_moss) {
	float row = floor(ip.y / 11.0);
	float ry = ip.y - row * 11.0;
	float sx = ip.x + floor(ihash(vec2(row, 3.0)) * 16.0);
	float k = floor(sx / 16.0);
	float j0 = k * 16.0 + floor(ihash(vec2(k, row)) * 8.0) - 4.0;
	if (sx < j0) { k -= 1.0; j0 = k * 16.0 + floor(ihash(vec2(k, row)) * 8.0) - 4.0; }
	float j1 = (k + 1.0) * 16.0 + floor(ihash(vec2(k + 1.0, row)) * 8.0) - 4.0;
	if (sx >= j1) { k += 1.0; j0 = j1; j1 = (k + 1.0) * 16.0 + floor(ihash(vec2(k + 1.0, row)) * 8.0) - 4.0; }
	float x = sx - j0;
	float w = j1 - j0;
	vec2 id = vec2(k, row);
	float h = ihash(id + 17.0);
	vec3 stone = vec3(0.665, 0.635, 0.575);
	if (h < 0.22) stone = vec3(0.630, 0.612, 0.575);          // cooler
	else if (h > 0.80) stone = vec3(0.700, 0.652, 0.570);     // warmer
	else if (h > 0.66) stone = vec3(0.690, 0.664, 0.605);     // paler
	stone *= 0.97 + 0.07 * band(fbm(ip / 90.0 + 4.0), 6.0);   // broad painterly light and shade
	vec3 grout = vec3(0.505, 0.470, 0.415);
	vec3 c = stone;
	if (ry < 1.5 || x < 1.5) c = stone * 1.085;                       // lit top and left bevel
	if (ry > 8.5 + 0.5 || x > w - 1.5) c = stone * 0.885;             // shaded bottom and right bevel
	float fleck = ihash(floor(ip / 2.0) + 61.0);
	if (fleck > 0.955) c *= 0.945;                                    // a few grain pits
	// cracked stones: one jagged hairline with a lit lower lip
	if (ihash(id + 47.0) > 0.962 && w > 12.0) {
		float cx = floor(w * (0.3 + 0.4 * ihash(id + 5.0)) + (ry - 5.0) * (ihash(id + 9.0) > 0.5 ? 0.8 : -0.8) + floor(ihash(vec2(floor(ry / 2.0), k + row)) * 3.0) - 1.0);
		if (floor(x) == cx) c = grout * 0.92;
		else if (floor(x) == cx + 1.0) c *= 1.06;
	}
	bool joint = ry < 0.9 || x < 0.9;
	bool corner = (ry < 1.9 || ry > 9.9) && (x < 1.9 || x > w - 1.1);   // knocked-off corners round each stone
	if (joint || corner) c = grout;
	// moss: soft clumps that live in the joints, more of them along the green edges
	float mn = fbm(ip / 46.0 + 71.0) + edge_moss * 0.22;
	if (mn > 0.63) {
		float speck = ihash(ip + 7.0);
		if ((joint || corner) && speck > 0.18) c = mix(sg(MOSS) * 0.78, grout, 0.2);
		else if ((ry < 2.9 || x < 2.9 || ry > 8.9) && mn > 0.67 && speck > 0.62) c = mix(c, sg(MOSS) * (speck > 0.85 ? 1.15 : 0.9), 0.8);
	}
	return c;
}

// paving flavour from the data alpha: 0.5 pavement, 0.58 plaza (CityModel.PLAZAS), 0.66 harbour quay (World._city_alpha)
int pave_style(ivec2 t) {
	vec4 c = texelFetch(data, clamp(t, ivec2(0), ivec2(int(data_size) - 1)), 0);
	if (c.g < 0.5 || c.a < 0.54 || c.a >= 0.75) return 0;
	return c.a < 0.62 ? 1 : 2;
}
bool water_cell(ivec2 t) { return texelFetch(data, clamp(t, ivec2(0), ivec2(int(data_size) - 1)), 0).r < 0.5; }

// plaza: honey-sandstone herringbone (18x9 bricks), with a radial medallion in the middle of each square
const vec2 PLAZA_HUB_W = vec2(5840.0, 200.0);   // centre of CityModel.PLAZAS[0] in world pixels
const vec2 PLAZA_HUB_E = vec2(6480.0, 200.0);   // centre of PLAZAS[1], under the fountain
const float HUB_R = 76.0;
vec3 plaza_stones(vec2 ip) {
	vec3 grout = vec3(0.520, 0.440, 0.345);
	vec2 hub = ip.x < 6160.0 ? PLAZA_HUB_W : PLAZA_HUB_E;
	vec2 q = ip + 0.5 - hub;
	float r = length(q);
	vec3 c;
	if (r < HUB_R) {
		float a = atan(q.y, q.x) / 6.2831853 + 0.5;
		float lit = dot(q / max(r, 1.0), vec2(-0.707, -0.707));
		if (r < 25.0) {
			// eight-point star: long cardinal and short diagonal rays, each split into a lit and a shaded half
			float sa = a * 8.0;
			float f = abs(fract(sa + 0.5) - 0.5) * 2.0;               // 0 on a ray, 1 between rays
			float len = mod(floor(sa + 0.5), 2.0) < 0.5 ? 22.0 : 16.0;
			float tip = mix(len, 7.0, min(f * 1.6, 1.0));
			c = vec3(0.800, 0.715, 0.545);
			if (r < tip) c = fract(sa + 0.5) < 0.5 ? vec3(0.665, 0.390, 0.275) : vec3(0.500, 0.285, 0.215);
			else if (r < tip + 1.2) c = vec3(0.330, 0.245, 0.200);
			if (r < 4.0) c = lit > 0.0 ? vec3(0.900, 0.820, 0.620) : vec3(0.720, 0.610, 0.440);
			if (r > 23.5) c = grout * 0.75;
		} else {
			float ring = floor((r - 25.0) / 12.75);
			float rin = 25.0 + ring * 12.75;
			float n = floor(6.2831853 * (rin + 6.0) / 15.0);
			float sa = a * n + mod(ring, 2.0) * 0.5;
			float h = ihash(vec2(mod(floor(sa), n), ring + 31.0));
			c = mod(ring, 2.0) < 0.5 ? vec3(0.715, 0.665, 0.570) : vec3(0.655, 0.455, 0.340);
			if (ring > 2.5) c = vec3(0.760, 0.690, 0.545);
			c *= 0.95 + 0.09 * h;
			float v = r - rin;
			float u = fract(sa) * 6.2831853 * r / n;
			if (v < 2.2 || u < 2.0) c *= lit > 0.0 ? 1.11 : 0.92;
			else if (v > 10.5) c *= lit > 0.0 ? 0.92 : 1.07;
			if (v < 1.1 || u < 1.0) c = grout * 0.9;
			if (r > HUB_R - 1.5) c = vec3(0.360, 0.285, 0.225);
		}
	} else {
		vec2 cell = floor(ip / 9.0);
		float k = mod(cell.x - cell.y, 4.0);
		bool flat_b = k < 1.5;
		vec2 org = flat_b ? vec2(cell.x - k, cell.y) : vec2(cell.x, cell.y - (3.0 - k));
		vec2 size = flat_b ? vec2(18.0, 9.0) : vec2(9.0, 18.0);
		vec2 l = ip - org * 9.0;
		float h = ihash(org + 23.0);
		c = vec3(0.725, 0.635, 0.480);
		if (h < 0.20) c = vec3(0.690, 0.590, 0.455);
		else if (h > 0.82) c = vec3(0.765, 0.680, 0.520);
		else if (h > 0.70) c = vec3(0.710, 0.570, 0.430);
		if (!flat_b) c *= 0.955;                                   // the two lay directions catch the light differently
		if (l.x < 2.0 || l.y < 2.0) c *= 1.075;
		else if (l.x > size.x - 2.0 || l.y > size.y - 2.0) c *= 0.905;
		if (l.x < 1.0 || l.y < 1.0) c = grout;
		if (r < HUB_R + 4.0) c = r < HUB_R + 1.0 ? grout * 0.85 : vec3(0.800, 0.725, 0.570) * (r < HUB_R + 2.5 ? 1.05 : 0.93);
	}
	c *= 0.96 + 0.08 * band(fbm(ip / 90.0 + 14.0), 6.0);
	if (ihash(floor(ip / 2.0) + 67.0) > 0.965) c *= 0.945;
	return c;
}
// warm border band round a plaza; d = pixels in from its edge
vec3 plaza_border(vec2 ip, float d, float along) {
	vec3 grout = vec3(0.400, 0.300, 0.235);
	if (d < 1.0) return vec3(0.330, 0.250, 0.200);
	if (d < 3.0) return vec3(0.830, 0.760, 0.600);
	if (d < 4.0) return grout;
	if (d < 12.0) {
		float seg = mod(along, 8.0);
		vec3 c = vec3(0.665, 0.400, 0.285) * (0.93 + 0.14 * ihash(vec2(floor(along / 8.0), 41.0)));
		if (d < 5.0 || (seg >= 1.0 && seg < 2.0)) c *= 1.13;
		if (d >= 11.0 || seg >= 7.0) c *= 0.86;
		return seg < 1.0 ? grout : c;
	}
	if (d < 13.0) return grout;
	if (d < 15.0) return vec3(0.820, 0.750, 0.590) * (mod(along, 24.0) < 1.0 ? 0.75 : 1.0);
	return grout * 1.1;
}

// harbour quay: big weathered grey slabs in 24px courses, 34..58px long
vec3 quay_slabs(vec2 ip) {
	float row = floor(ip.y / 24.0);
	float ry = ip.y - row * 24.0;
	float sx = ip.x + floor(ihash(vec2(row, 113.0)) * 46.0);
	float k = floor(sx / 46.0);
	float j0 = k * 46.0 + floor(ihash(vec2(k, row + 7.0)) * 13.0) - 6.0;
	if (sx < j0) { k -= 1.0; j0 = k * 46.0 + floor(ihash(vec2(k, row + 7.0)) * 13.0) - 6.0; }
	float j1 = (k + 1.0) * 46.0 + floor(ihash(vec2(k + 1.0, row + 7.0)) * 13.0) - 6.0;
	if (sx >= j1) { k += 1.0; j0 = j1; j1 = (k + 1.0) * 46.0 + floor(ihash(vec2(k + 1.0, row + 7.0)) * 13.0) - 6.0; }
	float x = sx - j0;
	float w = j1 - j0;
	vec2 id = vec2(k, row);
	float h = ihash(id + 119.0);
	vec3 c = vec3(0.505, 0.525, 0.525);
	if (h < 0.28) c = vec3(0.465, 0.490, 0.505);
	else if (h > 0.76) c = vec3(0.545, 0.540, 0.505);
	// salt bloom and damp stains in soft flat patches
	float blot = fbm(ip / 21.0 + 57.0);
	if (blot > 0.60) c *= 1.07;
	else if (blot < 0.36) c *= 0.915;
	c *= 0.95 + 0.10 * band(fbm(ip / 100.0 + 8.0), 5.0);
	float pit = ihash(floor(ip / 2.0) + 131.0);
	if (pit > 0.95) c *= 0.89;
	else if (pit < 0.025) c *= 1.10;
	vec3 joint = vec3(0.255, 0.270, 0.285);
	if (ry < 3.0 || x < 3.0) c *= 1.12;
	else if (ry > 21.0 || x > w - 2.5) c *= 0.84;
	bool chip = (min(x - 1.0, w - x) + min(ry - 1.0, 23.0 - ry)) < 2.0 + floor(ihash(id + floor(vec2(x, ry) / 12.0)) * 3.0);   // worn corners
	if (ry < 1.0 || x < 1.0 || chip) c = joint;
	if (ihash(id + 137.0) > 0.86) {
		float cx = floor(w * (0.3 + 0.4 * ihash(id + 139.0)) + (ry - 12.0) * (h > 0.5 ? 0.55 : -0.55) + floor(ihash(vec2(floor(ry / 3.0), k + row)) * 3.0));
		if (floor(x) == cx && ry > 1.0) c = joint * 1.15;
		else if (floor(x) == cx + 1.0 && ry > 1.0) c *= 1.10;
	}
	if ((ry < 2.0 || x < 2.0) && fbm(ip / 38.0 + 91.0) > 0.60 && ihash(ip + 143.0) > 0.35) c = sg(MOSS) * 0.62;   // weed in the joints
	return c;
}
// coping: a course of long pale granite blocks along every edge that drops to the water; dir points at the water
vec3 quay_coping(vec2 ip, float d, ivec2 dir, float along) {
	bool lit_edge = dir.y < 0 || (dir.y == 0 && dir.x < 0);
	float seg = mod(along, 32.0);
	vec3 c = vec3(0.715, 0.705, 0.655) * (0.94 + 0.10 * ihash(vec2(floor(along / 32.0), 149.0)));
	if (ihash(floor(ip / 2.0) + 151.0) > 0.93) c *= 0.91;
	if (d < 1.0) return vec3(0.165, 0.180, 0.200);
	if (d < 3.0) return c * (lit_edge ? 1.22 : 0.72);        // nosing: sunlit on north and west, turned away on south and east
	if (d >= 11.0) return d < 12.0 ? vec3(0.235, 0.250, 0.265) : c * 0.55;
	if (d >= 10.0) c *= lit_edge ? 0.85 : 1.14;
	if (seg < 1.0) return vec3(0.330, 0.335, 0.340);
	if (seg < 2.0) c *= 1.10;
	else if (seg >= 31.0) c *= 0.86;
	return c;
}

// dropped kerb: the kerb sinks flush where this pavement cell faces a zebra, with a tactile strip behind it
bool zebra_toward(ivec2 t, ivec2 o) {   // is the cell at t+o a crossing that people reach by walking along o?
	vec4 c = texelFetch(data, clamp(t + o, ivec2(0), ivec2(int(data_size) - 1)), 0);
	if (c.g < 0.5 || c.a > 0.25) return false;
	return o.y == 0 ? (c.a > 0.04 && c.a < 0.12) : c.a > 0.12;
}
vec3 dropped_kerb(vec3 under, vec2 ip, vec2 lp, ivec2 tcell, ivec2 dir) {
	bool vert = dir.x != 0;
	float d = nb_dist(lp, dir);
	if (d >= 16.0) return under;
	float u = vert ? lp.y : lp.x;
	ivec2 ax = vert ? ivec2(0, 1) : ivec2(1, 0);
	bool end0 = !zebra_toward(tcell - ax, dir);
	bool end1 = !zebra_toward(tcell + ax, dir);
	float e = min(end0 ? u : 99.0, end1 ? 31.0 - u : 99.0);   // distance to an end of the whole ramp
	vec3 c = under;
	if (d < 8.0) {   // the lowered stones: flush, smooth, a shade darker toward the road
		c = vec3(0.610, 0.600, 0.565) * (0.965 + 0.06 * ihash(vec2(floor((vert ? ip.y : ip.x) / 16.0), 157.0)));
		if (d < 1.0) c = vec3(0.300, 0.295, 0.295);
		else if (d < 3.0) c *= 0.90;
		if (d >= 7.0) c = vec3(0.435, 0.405, 0.360);
		if (mod(vert ? ip.y : ip.x, 16.0) < 1.0 && d >= 1.0) c *= 0.84;
	}
	// sloping side stones at each end, from full kerb height down to the road
	if (e < 5.0 && d < 8.0 && d >= 1.0) {
		c = vec3(0.735, 0.725, 0.680) * (1.0 - 0.28 * clamp((7.0 - d) / 7.0 * e / 5.0, 0.0, 1.0));
		if (e < 1.0) c = vec3(0.880, 0.855, 0.770);
		else if (e >= 4.0) c = vec3(0.420, 0.400, 0.370);
	}
	if (d >= 8.0 && e >= 3.0) {   // tactile strip: ochre blister tiles in a 1px dark frame
		c = vec3(0.800, 0.625, 0.275);
		vec2 g = mod(ip, 3.0);
		if (g.x < 2.0 && g.y < 2.0) c = (g.x < 1.0 && g.y < 1.0) ? vec3(0.965, 0.820, 0.470) : vec3(0.855, 0.690, 0.325);
		else if (g.x < 2.0 || g.y < 2.0) c = vec3(0.735, 0.560, 0.240);
		if (d < 9.0 || d >= 15.0 || e < 4.0) c = vec3(0.350, 0.265, 0.160);
	}
	return c;
}

vec3 city_paving(vec2 px, ivec2 tcell) {
	vec2 ip = floor(px);
	vec2 lp = mod(ip, 32.0);
	vec2 wc = floor(px / 32.0);
	// nearest road edge and nearest soft (grass) edge, remembering which side it is on
	float rd = 99.0; ivec2 rdir = ivec2(0);
	float gd = 99.0; ivec2 gdir = ivec2(0);
	// plus the nearest water edge (quay coping) and the nearest way out of a plaza (its border band)
	int style = pave_style(tcell);
	float wd = 99.0; ivec2 wdir = ivec2(0);
	float bd = 99.0; ivec2 bdir = ivec2(0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		ivec2 o = ivec2(i, j);
		if (o == ivec2(0)) continue;
		int kd = cell_kind(tcell + o);
		float dd = nb_dist(lp, o);
		// straight sides win ties against diagonals, so edge courses run unbroken
		if (style == 1 && pave_style(tcell + o) != 1 && (dd < bd || (dd == bd && (i == 0 || j == 0)))) { bd = dd; bdir = o; }
		if (kd == 1) continue;
		if (kd == 0) { if (dd < rd) { rd = dd; rdir = o; } }
		else if (style == 2 && water_cell(tcell + o)) { if (dd < wd || (dd == wd && (i == 0 || j == 0))) { wd = dd; wdir = o; } }
		else if (dd < gd) { gd = dd; gdir = o; }
	}
	vec3 c;
	if (style == 1) c = plaza_stones(ip);
	else if (style == 2) c = quay_slabs(ip);
	else c = paving_stones(ip, 1.0 - smoothstep(3.0, 18.0, gd));
	if (style == 0 && mod(wc.x, 4.0) == 0.0 && mod(wc.y, 4.0) == 0.0) {      // terracotta inlay every 4th tile: a small set diamond
		vec2 q = abs(lp - vec2(15.5, 15.5));
		float m = q.x + q.y;
		if (m < 10.0) {
			c = vec3(0.665, 0.470, 0.350);
			if (m > 8.0) c = vec3(0.475, 0.440, 0.390);
			else if (m > 6.5) c *= (lp.x + lp.y < 31.0) ? 1.13 : 0.86;
			else if (m < 2.5) c = vec3(0.780, 0.690, 0.520);
			else if (q.x < 0.9 || q.y < 0.9) c *= 0.82;
		}
	}
	if (bd < 16.0 && bd < rd) {
		bool bvert = bdir.x != 0 && nb_dist(lp, ivec2(bdir.x, 0)) >= bd;
		c = plaza_border(ip, bd, bvert ? ip.y : ip.x);
	}
	if (wd < 13.0 && wd < rd) {
		bool wvert = wdir.x != 0 && nb_dist(lp, ivec2(wdir.x, 0)) >= wd;
		c = quay_coping(ip, wd, wdir, wvert ? ip.y : ip.x);
	}
	if (gd < 6.0 && gd < rd && !(style == 1 && bd <= gd)) {
		// clean edging where paving meets grass: a course of small setts with a crisp outline
		float along = (gdir.x != 0 && nb_dist(lp, ivec2(gdir.x, 0)) <= gd) ? ip.y : ip.x;
		float seg = mod(along, 8.0);
		vec3 e = vec3(0.600, 0.570, 0.505) * (0.95 + 0.09 * ihash(vec2(floor(along / 8.0), wc.x + wc.y)));
		bool lit_side = gdir.y < 0 || (gdir.y == 0 && gdir.x < 0);
		if (gd < 1.0) e = vec3(0.270, 0.280, 0.190);
		else if (gd < 2.0) e *= lit_side ? 1.18 : 0.80;
		else if (gd >= 5.0) e = vec3(0.450, 0.420, 0.370);
		if (seg < 1.0 && gd >= 1.0) e = vec3(0.440, 0.410, 0.360);
		// grass tufts leaning over the edge
		float t = ihash(vec2(floor(along / 3.0), wc.x * 3.0 + wc.y));
		if (t > 0.74 && gd < 1.0 + floor((t - 0.74) * 12.0)) e = sg(gd < 1.0 ? GRASS_D : (t > 0.9 ? GRASS_L : GRASS_M));
		c = e;
	}
	if (rd < 8.0) {
		// raised kerb: long pale stones; south and east faces show their shaded side, every kerb has a lit lip
		bool vert = rdir.x != 0 && nb_dist(lp, ivec2(rdir.x, 0)) >= rd;
		float along = vert ? ip.y : ip.x;
		float seg = mod(along, 16.0);
		float tone = 0.965 + 0.06 * ihash(vec2(floor(along / 16.0), vert ? wc.x : wc.y));
		vec3 top = vec3(0.735, 0.725, 0.680) * tone;
		vec3 k = top;
		bool face_s = !vert && rdir.y > 0;
		bool face_e = vert && rdir.x > 0;
		if (face_s) {          // we look at the front face
			if (rd < 1.0) k = vec3(0.230, 0.225, 0.230);
			else if (rd < 3.0) k = vec3(0.455, 0.440, 0.420) * tone;
			else if (rd < 4.0) k = vec3(0.920, 0.895, 0.800);
		} else if (face_e) {   // side turned away from the sun
			if (rd < 1.0) k = vec3(0.250, 0.245, 0.250);
			else if (rd < 2.0) k = vec3(0.480, 0.465, 0.445) * tone;
			else if (rd < 3.0) k = vec3(0.880, 0.855, 0.770);
		} else {               // north / west edges catch the light
			if (rd < 1.0) k = vec3(0.330, 0.320, 0.310);
			else if (rd < 3.0) k = vec3(0.900, 0.875, 0.785) * tone;
		}
		if (seg < 1.0 && rd >= 1.0) k *= 0.76;
		else if (seg < 2.0 && rd >= 3.0) k *= 1.05;
		if (rd >= 6.0) k = rd < 7.0 ? vec3(0.435, 0.405, 0.360) : c * 0.9;   // joint + soft contact line behind the kerb
		c = k;
	}
	for (int n = 0; n < 4; n++) {
		ivec2 o = n == 0 ? ivec2(1, 0) : (n == 1 ? ivec2(-1, 0) : (n == 2 ? ivec2(0, 1) : ivec2(0, -1)));
		if (zebra_toward(tcell, o)) c = dropped_kerb(c, ip, lp, tcell, o);
	}
	c *= mix(vec3(1.0), vec3(0.955, 0.975, 1.03), season_frost);
	c = mix(c, vec3(0.86, 0.89, 0.95), season_frost * 0.22 * step(0.5, fbm(ip / 40.0 + 9.0)));   // patchy frost in winter
	return c * (1.0 - 0.17 * wet);
}

// flaked road paint: 0 = gone, 1 = fresh
float paint_wear(vec2 ip) {
	float n = fbm(ip / 9.0 + 13.0);
	float chip = ihash(floor(ip / 2.0) + 29.0);
	float a = 0.93 - 0.2 * smoothstep(0.45, 0.65, n);
	if (chip + n * 0.55 > 1.22) a = 0.22;
	return a;
}

// rain on slabs: the same PuddleMath water as everywhere else, so every splash has a puddle under it
vec3 paving_rain(vec3 col, vec2 px, vec2 tile) {
	float pud = puddle_at(px);
	col = puddle_paint(col, px, pud, vec3(0.40, 0.50, 0.62) * (0.88 + 0.24 * fbm(tile * 5.0 + TIME * 0.18)), vec3(0.82, 0.86, 0.88), 0.62);
	col += vec3(0.45) * step(0.983, hash(floor(px / 2.0) + floor(TIME * 3.0) + 41.0)) * step(0.35, pud) * pud;
	return mix(col, vec3(0.80, 0.87, 0.94), rain_ring(px) * step(0.45, pud) * 0.7);
}

vec3 city_asphalt(vec2 px, ivec2 tcell, vec4 cc) {
	vec2 ip = floor(px);
	vec2 lp = mod(ip, 32.0);
	vec2 wc = floor(px / 32.0);
	// calm base: broad tonal drift and fine aggregate
	vec3 c = vec3(0.262, 0.272, 0.305) * (0.93 + 0.13 * band(fbm(ip / 75.0 + 2.0), 7.0));
	float ag = ihash(ip + 5.0);
	if (ag > 0.945) c += vec3(0.045, 0.043, 0.038);
	else if (ag < 0.055) c -= vec3(0.032);
	// repair patches: sparse newer rectangles sealed with a tar seam
	vec2 pc = floor(ip / vec2(112.0, 80.0));
	if (ihash(pc + 83.0) > 0.70) {
		vec2 size = floor(vec2(22.0, 14.0) + vec2(30.0, 20.0) * hash2(mod(pc, 241.0) + 5.0));
		vec2 q = ip - pc * vec2(112.0, 80.0) - floor((vec2(112.0, 80.0) - size) * hash2(mod(pc, 241.0) + 31.0));
		if (q.x >= 0.0 && q.y >= 0.0 && q.x < size.x && q.y < size.y) {
			c *= ihash(pc + 2.0) > 0.4 ? 0.85 : 1.11;
			if (q.x < 1.0 || q.y < 1.0 || q.x > size.x - 2.0 || q.y > size.y - 2.0) c = vec3(0.165, 0.170, 0.195);
		}
	}
	// cracks: only short runs of a large cell network survive the mask
	if (fbm(ip / 55.0 + 33.0) > 0.595) {
		vec2 wob = vec2(vnoise(ip / 7.0), vnoise(ip / 7.0 + 19.0)) * 0.22;
		if (voronoi(ip / 44.0 + wob).y < 0.034) c = vec3(0.155, 0.160, 0.185);
		else if (voronoi((ip - vec2(0.0, 1.0)) / 44.0 + wob).y < 0.034) c += vec3(0.045);
	}
	// kerbs around this cell
	int kn = cell_kind(tcell + ivec2(0, -1)); int ks = cell_kind(tcell + ivec2(0, 1));
	int kw = cell_kind(tcell + ivec2(-1, 0)); int ke = cell_kind(tcell + ivec2(1, 0));
	float zb1 = step(0.04, cc.a) * step(cc.a, 0.12);                 // zebra: bars run north-south
	float zb2 = step(0.12, cc.a);                                     // zebra: bars run east-west
	bool zebra = zb1 + zb2 > 0.5;
	// tyre wear: two polished darker tracks in each kerb-side lane (distance measured from the kerb)
	float across = -1.0; float along = 0.0;
	if ((kn == 1) != (ks == 1)) { across = kn == 1 ? lp.y : 31.0 - lp.y; along = ip.x; }
	else if ((kw == 1) != (ke == 1)) { across = kw == 1 ? lp.x : 31.0 - lp.x; along = ip.y; }
	float tyre = 0.0;
	if (across >= 0.0) {
		float wobble = floor(vnoise(vec2(along / 60.0, 3.0)) * 3.0) - 1.0;
		float t = min(abs(across + wobble - 13.0), abs(across + wobble - 28.0));
		tyre = t < 2.5 ? 1.0 : (t < 4.5 ? 0.5 : 0.0);
		c *= 1.0 - 0.10 * tyre;
		// manhole covers: now and then in a city lane, clear of crossings
		if (!zebra && ihash(wc + 101.0) > 0.91) {
			vec2 q = lp - vec2(15.5, 18.5);
			if (kn != 1 && ks != 1) q = lp - vec2(kw == 1 ? 20.5 : 11.5, 15.5);
			else q = lp - vec2(15.5, kn == 1 ? 20.5 : 11.5);
			float r = length(q);
			if (r < 10.0) {
				bool lit = q.x + q.y < 0.0;
				if (r > 8.8) c = vec3(0.140, 0.140, 0.160);
				else if (r > 7.2) c = lit ? vec3(0.500, 0.490, 0.470) : vec3(0.290, 0.285, 0.290);
				else if (r > 6.2) c = vec3(0.190, 0.188, 0.205);
				else {
					c = vec3(0.355, 0.345, 0.345);
					vec2 g = mod(ip, 4.0);
					if (g.x < 2.0 && g.y < 2.0) c = lit ? vec3(0.455, 0.440, 0.420) : vec3(0.405, 0.392, 0.385);
					if (abs(q.y) < 1.0 && abs(q.x) < 4.0) c = vec3(0.180, 0.175, 0.190);
				}
			}
		}
	}
	// painted markings, worn
	float dash_h = step(0.5, fract(px.x / 64.0)) * step(abs(lp.y - 15.5), 1.6) * step(0.25, cc.b) * step(cc.b, 0.75);
	float dash_v = step(0.5, fract(px.y / 64.0)) * step(abs(lp.x - 15.5), 1.6) * step(0.75, cc.b);
	if (max(dash_h, dash_v) > 0.5 && !zebra) c = mix(c, vec3(0.890, 0.745, 0.300), paint_wear(ip));
	if (zebra) {
		float u = zb1 > 0.5 ? mod(ip.x, 16.0) : mod(ip.y, 16.0);
		bool bar = u >= 3.0 && u < 12.0;
		// bar ends stop short of the kerb or the end of the crossing
		float v = zb1 > 0.5 ? lp.y : lp.x;
		ivec2 ax = zb1 > 0.5 ? ivec2(0, 1) : ivec2(1, 0);
		float a0 = texelFetch(data, tcell - ax, 0).a; float a1 = texelFetch(data, tcell + ax, 0).a;
		if ((v < 3.0 && abs(a0 - cc.a) > 0.03) || (v > 28.0 && abs(a1 - cc.a) > 0.03)) bar = false;
		if (bar) {
			float w = paint_wear(ip) * (1.0 - 0.14 * tyre);
			vec3 white = vec3(0.855, 0.845, 0.790);
			if (u >= 11.0) white *= 0.86;
			c = mix(c, white, w);
		}
	}
	// gutter: a concrete channel hugging every kerb, with drain grates
	float pd = 99.0; ivec2 pdir = ivec2(0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		ivec2 o = ivec2(i, j);
		if (o == ivec2(0) || cell_kind(tcell + o) != 1) continue;
		float dd = nb_dist(lp, o);
		if (dd < pd) { pd = dd; pdir = o; }
	}
	if (pd < 7.0) {
		bool vert = pdir.x != 0 && nb_dist(lp, ivec2(pdir.x, 0)) >= pd;
		float a = vert ? ip.y : ip.x;
		c = vec3(0.365, 0.365, 0.370) * (0.95 + 0.08 * ihash(vec2(floor(a / 24.0), 7.0)));
		if (ag > 0.93) c *= 1.08;
		if (mod(a, 24.0) < 1.0) c *= 0.80;
		if (pd >= 6.0) c = vec3(0.190, 0.195, 0.220);
		else if (pd >= 5.0) c *= 1.10;
		float ga = mod(a, 32.0) - 8.0;
		if (!zebra && pd < 6.0 && ga >= 0.0 && ga < 16.0 && ihash(vec2(floor(a / 32.0), (vert ? wc.x : wc.y) + 57.0)) > 0.84) {
			c = vec3(0.500, 0.500, 0.485);                                    // grate frame
			if (ga >= 1.0 && ga < 15.0 && pd >= 1.0 && pd < 5.0) c = mod(ga, 3.0) < 2.0 ? vec3(0.095, 0.100, 0.125) : vec3(0.390, 0.390, 0.390);
		}
		// grit and the odd fallen leaf caught against the kerb
		float grit = ihash(floor(ip / 2.0) + 91.0);
		if (pd < 4.0 && grit > 0.975) c = mix(c, sg(DRY) * 0.8, 0.7);
	} else {
		// bare asphalt meeting grass (circuit, road ends): a clean dark edge with loose gravel
		float gd = 99.0;
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
			ivec2 o = ivec2(i, j);
			if (o == ivec2(0) || cell_kind(tcell + o) != 2) continue;
			gd = min(gd, nb_dist(lp, o));
		}
		if (gd < 2.0) c = vec3(0.165, 0.165, 0.170);
		else if (gd < 5.0 && ihash(floor(ip / 2.0) + 43.0) > 0.72) c = vec3(0.455, 0.425, 0.365);
	}
	// the raised pavement casts a two-step shadow down and to the right
	if (zebra) { }                                                     // the kerbs beside a crossing are dropped flush
	else if (cell_kind(ivec2(floor((px - vec2(2.0, 3.0)) / 32.0 - origin_tiles)) + ivec2(int(data_pad))) == 1) c *= 0.62;
	else if (cell_kind(ivec2(floor((px - vec2(4.0, 6.0)) / 32.0 - origin_tiles)) + ivec2(int(data_pad))) == 1) c *= 0.82;
	return c;
}

// the water beside the quay. We look at the south side in 3/4 view, so it shows a 23px wall: coping lip, shadowed
// recess, three stone courses that turn dark and wet, a weed band, then lapping foam and a soft shadow on the water.
const float QUAY_WATERLINE = 23.0;
vec3 quay_face(vec3 water, vec2 px, vec2 lp, bool end_w, bool end_e) {
	vec2 ip = floor(px);
	float line = QUAY_WATERLINE + floor(sin(TIME * 1.7 + ip.x * 0.19) * 0.7 + vnoise(vec2(ip.x / 7.0, TIME * 0.8)) * 1.6 - 0.6);   // the swell rides up and down
	if (lp.y >= line) {
		float below = lp.y - line;
		vec3 c = water;
		if (below < 7.0) c *= below < 3.0 ? 0.62 : 0.80;                                              // the wall's shadow, two soft steps
		else if (below < 9.0 && mod(ip.x + ip.y, 2.0) < 1.0) c *= 0.88;
		// broken reflection of the coping, wobbling
		float wob = floor(sin(TIME * 1.3 + ip.y * 1.9) * 2.5);
		if (below >= 3.0 && below < 8.0 && mod(ip.y, 2.0) < 1.0 && ihash(vec2(floor((ip.x + wob) / 7.0), ip.y)) > 0.66) c = mix(c, vec3(0.47, 0.58, 0.57), 0.38);
		float foam = vnoise(vec2(ip.x / 5.0 + TIME * 0.35, TIME * 0.5));
		vec3 white = mix(vec3(0.84, 0.94, 0.92), vec3(0.93, 0.96, 1.0), season_frost);
		if (below < 1.0) c = mix(c, white, 0.45 + 0.5 * step(0.42, foam));
		else if (below < 2.0 && foam > 0.58) c = mix(c, white, 0.7);
		else if (below < 4.0 && foam > 0.74 && ihash(ip + floor(TIME * 2.0)) > 0.5) c = mix(c, white, 0.5);
		return c;
	}
	vec3 c;
	if (lp.y < 5.0) {                  // front of the coping blocks (same 32px joints as their tops)
		float seg = mod(ip.x, 32.0);
		c = vec3(0.520, 0.515, 0.490) * (0.94 + 0.10 * ihash(vec2(floor(ip.x / 32.0), 149.0)));
		if (lp.y < 1.0) c = vec3(0.830, 0.815, 0.750);                                                // the lip catches the sky
		else if (lp.y >= 4.0) c *= 0.72;
		if (seg < 1.0 && lp.y >= 1.0) c = vec3(0.250, 0.260, 0.275);
		else if (seg < 2.0 && lp.y >= 1.0) c *= 1.14;
		c = mix(c, vec3(0.88, 0.91, 0.96), season_frost * (lp.y < 2.0 ? 0.75 : 0.12));
	} else {
		float crs = floor((lp.y - 5.0) / 6.0);                                                        // courses at 5, 11, 17
		float cy = lp.y - 5.0 - crs * 6.0;
		float sx = ip.x + crs * 13.0;
		float bx = mod(sx, 24.0);
		float h = ihash(vec2(floor(sx / 24.0), crs + 163.0));
		c = (crs < 0.5 ? vec3(0.395, 0.405, 0.400) : (crs < 1.5 ? vec3(0.315, 0.335, 0.345) : vec3(0.205, 0.245, 0.265))) * (0.90 + 0.20 * h);
		if (cy < 1.0 || bx < 1.0) c *= 0.56;                                                          // mortar
		else if (cy < 2.0 || bx < 2.0) c *= 1.20;
		else if (cy >= 5.0 || bx >= 23.0) c *= 0.84;
		if (ihash(floor(ip / 2.0) + 167.0) > 0.92) c *= 0.88;
		if (lp.y < 7.0) c *= 0.55;                                                                    // overhang shadow
		else if (lp.y < 8.0) c *= 0.78;
		// tide mark: the stone below is wet, with a few glints
		float tidemark = 13.0 + floor(vnoise(vec2(ip.x / 9.0, 3.0)) * 3.0);
		if (lp.y >= tidemark) {
			c *= vec3(0.80, 0.86, 0.90);
			if (ihash(ip + 191.0) > 0.975) c += vec3(0.16, 0.20, 0.22) * (0.6 + 0.4 * sin(TIME * 2.0 + ip.x));
		}
		// weed band: ragged tufts climbing from the waterline
		float tuft = 17.0 + floor(ihash(vec2(floor(ip.x / 2.0), 173.0)) * 3.0 + vnoise(vec2(ip.x / 13.0, 9.0)) * 5.0 - 2.0);
		if (lp.y >= tuft) {
			vec3 weed = mix(vec3(0.185, 0.300, 0.150), vec3(0.330, 0.330, 0.240), season_frost);
			float w = ihash(ip + 179.0);
			if (w > 0.22) c = weed * (w > 0.82 ? 1.38 : (lp.y > 20.0 ? 0.72 : 1.0));
		}
		// rain: water running off the coping
		float run = ihash(vec2(ip.x, 193.0));
		if (wet > 0.05 && run > 0.93 && fract((lp.y / 18.0) - TIME * (1.1 + run * 0.4) + run * 31.0) < 0.28) c = mix(c, vec3(0.68, 0.78, 0.86), 0.55 * wet);
	}
	// winter: clusters of short icicles hanging from the lip
	float ice = ihash(vec2(floor(ip.x / 3.0), 181.0));
	float hang = 5.0 + floor(ice * 5.0) * step(0.45, vnoise(vec2(ip.x / 17.0, 21.0)));
	if (season_frost > 0.1 && lp.y >= 4.0 && lp.y < hang && mod(ip.x, 3.0) < (lp.y < 6.0 ? 2.0 : 1.0))
		c = mix(c, mod(ip.x, 3.0) < 1.0 ? vec3(0.82, 0.89, 0.97) : vec3(0.56, 0.68, 0.81), lp.y > hang - 2.0 ? 0.65 : 0.9);
	if ((end_w && lp.x < 2.0) || (end_e && lp.x > 29.0)) c *= 0.55;                                    // the wall turns the corner
	return c * (1.0 - 0.17 * wet);
}
vec3 quay_water_edge(vec3 col, vec2 px, ivec2 here) {
	vec2 lp = mod(floor(px), 32.0);
	bool west = pave_style(here + ivec2(-1, 0)) == 2;
	bool east = pave_style(here + ivec2(1, 0)) == 2;
	if (pave_style(here + ivec2(0, -1)) == 2) {
		col = quay_face(col, px, lp, !west && pave_style(here + ivec2(-1, -1)) != 2, !east && pave_style(here + ivec2(1, -1)) != 2);
		if (west && lp.x < 6.0) col *= lp.x < 1.0 ? 0.5 : 0.72;                                        // inside corner against a pier
	} else if (west) {
		if (lp.x < 1.0) col = vec3(0.150, 0.165, 0.185);
		else if (lp.x < 7.0) col *= 0.70;                                                             // shadow thrown east
	} else if (east && lp.x > 29.0) col = mix(col, vec3(0.88, 0.96, 0.94), 0.45 + 0.25 * sin(TIME + px.y * 0.2));
	return col;
}

void fragment() {
	vec2 px = floor(UV * chunk_px) + 0.5 + origin_tiles * 32.0;      // world pixel centre
	vec2 tile = px / 32.0;                       // tile units
	vec2 duv = (tile - origin_tiles + data_pad + (vec2(fbm(tile * 0.9), fbm(tile * 0.9 + 17.3)) - 0.5) * 0.9) / data_size;
	vec4 d = texture(data, duv);
	float sdf = sdf_at(tile);
	// 3/4 view bank: where land lies just NORTH of shore/water we see the bank's vertical stone face
	float sN = sdf_at(tile - vec2(0.0, 0.55));
	float sS = sdf_at(tile + vec2(0.0, 0.3));
	// the harbour quay is built stone: its cells ignore the wavy natural shore, and the water beside it laps a straight wall
	ivec2 here = ivec2(floor(tile - origin_tiles)) + ivec2(int(data_pad));
	bool on_quay = pave_style(here) == 2;
	bool by_quay = false;
	if (!on_quay && water_cell(here)) {
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) if (pave_style(here + ivec2(i, j)) == 2) by_quay = true;
		if (by_quay) { sdf = min(sdf, -0.3); sS = min(sS, -0.3); }
	}
	vec3 col;
	if (on_quay) {
		col = paving_rain(city_paving(px, here), px, tile);
	} else if (!by_quay && sdf < 0.42 && sN >= 0.42 && sdf > -0.6) {
		// ---- bank face: stacked mossy stones, darker toward the waterline
		float k = clamp((0.42 - sdf) / 1.0, 0.0, 1.0);
		vec4 v = voronoi(tile * vec2(2.6, 4.0) + 11.0);
		float sh = band(clamp(1.0 - v.x * 1.3 + (hash(v.zw) - 0.5) * 0.3 - k * 0.5, 0.0, 1.0), 3.0);
		col = mix(STONE_D * 0.85, STONE_M * 0.95, sh);
		col = mix(STONE_D * 0.55, col, smoothstep(0.03, 0.1, v.y));
		col = mix(col, MOSS * 0.8, step(0.6, fbm(tile * 6.0 + 3.0)) * (1.0 - k) * 0.7);
		col = mix(col, sg(GRASS_D) * 0.6, 1.0 - smoothstep(0.0, 0.08, sN - 0.42) );  // grass overhang shadow
		if (sdf < -0.35) col = mix(col, DEEP, 0.5);   // wet base
	} else if (sdf < 0.0) {
		// ---- water: see-through, darkening with depth, submerged stones, ripples
		float depth = -sdf;
		float t = clamp(depth / 5.0, 0.0, 1.0);
		col = mix(SHALLOW, MID, smoothstep(0.0, 0.45, t));
		col = mix(col, DEEP, smoothstep(0.4, 1.0, t));
		// sparse rounded submerged boulders: lit top-left, fading out with depth
		vec2 bp = tile * 1.3 + 3.0;
		vec4 v = voronoi(bp);
		float hv = hash(v.zw);
		float radius = 0.18 + 0.36 * hash(v.zw + 7.0) * hash(v.zw + 13.0);
		float present = step(0.62, hv) * (1.0 - smoothstep(0.05, 0.5, t));
		float body = 1.0 - smoothstep(radius - 0.04, radius, v.x + (vnoise(tile * 4.0) - 0.5) * 0.22);
		vec4 v2 = voronoi(bp + vec2(0.1, 0.1));
		float lit = band(clamp(0.45 + (v2.x - v.x) * 3.5 + (radius - v.x) * 0.8, 0.0, 1.0), 3.0);
		vec3 rockc = mix(SUNK_ROCK * 0.8, SUNK_ROCK * 1.05, lit);
		col = mix(col, rockc, body * present * 0.75);
		col += (fbm(tile * 3.0 + TIME * 0.05) - 0.5) * 0.06;          // caustic shimmer
		col *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.35, depth));     // shadow under the bank
		// causeway / roadside shadow: a road just north-west casts a soft, two-step shadow onto the water (sun top-left)
		vec2 cwarp = (vec2(fbm(tile * 1.7 + 5.0), fbm(tile * 1.7 + 29.0)) - 0.5) * 0.7;
		vec2 cw = (tile - origin_tiles + data_pad - vec2(0.22, 0.85) + cwarp) / data_size;
		float road_n = max(texture(data, cw).g, texture(data, cw + vec2(0.0, 0.25) / data_size).g * 0.8);
		float cshadow = band(smoothstep(0.15, 0.75, road_n), 2.0) * (1.0 - smoothstep(1.5, 4.0, depth));
		col *= 1.0 - 0.32 * cshadow;
		// short animated ripple dashes
		vec2 rp = floor(vec2(px.x / 6.0 + TIME * 0.6 * (hash(vec2(floor(px.y / 5.0))) - 0.3), px.y / 5.0));
		float r = step(0.985, hash(rp)) * step(mod(px.y, 5.0), 1.0);
		col = mix(col, vec3(0.55, 0.78, 0.80), r * 0.55 * smoothstep(0.2, 1.0, depth));
		// sun glints: sparse single bright pixels that twinkle on and off
		vec2 gp = floor(px / 3.0);
		float gph = hash(gp + 31.0);
		float twinkle = step(0.97, hash(gp + floor(TIME * 1.5 + gph * 8.0)));
		col = mix(col, vec3(0.92, 0.98, 0.95), twinkle * 0.6 * smoothstep(0.15, 0.6, depth) * step(0.5, gph));
		// light rays: slow diagonal shafts of sunlight drifting across the deeper water
		float rayc = (px.x + px.y * 0.6) / 22.0 + TIME * 0.05;
		float ray = smoothstep(0.62, 1.0, sin(rayc * 3.1 + sin(rayc * 1.3) * 1.5) * 0.5 + 0.5);
		col += vec3(0.07, 0.12, 0.10) * ray * smoothstep(0.2, 0.9, depth);
		// lapping shore foam: a ragged white pixel line that creeps in and out with the swell
		float lap = 0.22 + 0.16 * sin(TIME * 0.9 + fbm(tile * 1.7) * 6.0);
		float fz = smoothstep(0.1, 0.0, abs(depth - lap)) * step(0.45, fbm(tile * 4.0 + TIME * 0.1));
		col = mix(col, vec3(0.90, 0.97, 0.94), fz * 0.8 * (1.0 - smoothstep(0.2, 0.5, depth)));
		// winter: a ragged shelf of cracked ice grows out from the bank, with a dark rim where the open water starts
		float shelf = (0.22 + 0.42 * fbm(tile * 1.4 + 3.0)) * smoothstep(0.1, 0.9, season_frost);
		if (shelf > 0.06 && depth < shelf + 0.05) {
			vec4 iv = voronoi(tile * vec2(1.4, 1.7) + 11.0);
			float crack = 1.0 - smoothstep(0.02, 0.07, iv.y);
			vec3 ice = mix(vec3(0.66, 0.80, 0.90), vec3(0.90, 0.96, 1.0), band(fbm(tile * 3.0 + 7.0), 3.0));
			ice = mix(ice, vec3(0.46, 0.63, 0.79), crack * 0.8);
			ice = mix(ice, vec3(0.95, 0.98, 1.0), step(0.93, hash(floor(px / 2.0))) * 0.7);   // frost glints
			float rim = smoothstep(0.045, 0.0, abs(depth - shelf));
			ice = mix(ice, vec3(0.38, 0.55, 0.72), rim * 0.8);
			col = mix(col, ice, step(depth, shelf + 0.02));
			col = mix(col, vec3(0.38, 0.55, 0.72), rim * 0.6 * step(shelf + 0.02, depth));
		}
		col = floor(col * 24.0) / 24.0;
		if (by_quay) col = quay_water_edge(col, px, here);
	} else if (sdf < 0.42) {
		// ---- shoreline: mossy rounded stones
		vec4 v = voronoi(tile * vec2(2.2, 2.8));
		float edge = smoothstep(0.03, 0.09, v.y);
		vec2 cellc = v.zw;
		float sh = band(clamp(1.0 - v.x * 1.4 + (hash(cellc) - 0.5) * 0.3, 0.0, 1.0), 3.0);
		col = mix(STONE_D, STONE_M, sh);
		col = mix(col, STONE_L, step(0.85, sh));
		float moss = step(0.55, fbm(tile * 5.0)) * step(0.15, sdf);
		col = mix(col, MOSS, moss * 0.85);
		col = mix(STONE_D * 0.7, col, edge);
		col = mix(col, sg(GRASS_D), step(0.36, sdf) * 0.6);
	} else {
		// ---- land: layered grass with dry patches and blade clusters; dirt/path on top
		float n = fbm(tile * 0.55);
		float m = fbm(tile * 2.2 + 5.0);
		float shade = band(clamp(n * 0.7 + m * 0.5 - 0.1, 0.0, 1.0), 4.0);
		col = mix(sg(GRASS_D), sg(GRASS_M), smoothstep(0.0, 0.5, shade));
		col = mix(col, sg(GRASS_L), smoothstep(0.5, 1.0, shade));
		float dry = smoothstep(0.58, 0.66, fbm(tile * 0.35 + 40.0));
		col = mix(col, sg(DRY), dry * 0.55);
		// blade clusters: small tufts on a 4px grid, lit tip + dark root
		vec2 cell = floor(px / 6.0);
		float h = hash(cell);
		vec2 lp = mod(px, 6.0);
		if (h > 0.8) {
			// a little tuft: three blades, lit tips, shadowed base
			bool blade = (lp.x == 1.5 && lp.y >= 1.5) || (lp.x == 2.5 && lp.y >= 0.5) || (lp.x == 3.5 && lp.y >= 2.5);
			if (blade) col = mix(col, (lp.y < 2.0 ? sg(GRASS_L) * 1.1 : sg(GRASS_M) * 1.05), 0.75);
			if (lp.y > 4.5 && lp.x > 0.5 && lp.x < 4.5) col = mix(col, sg(GRASS_D) * 0.8, 0.5);
		}
		if (hash(cell + 91.0) > 0.994) {  // tiny flower: 4 petals around a yellow centre
			vec3 petal = mix(vec3(0.96, 0.94, 0.86), vec3(0.93, 0.58, 0.70), step(0.5, hash(cell + 3.0)));
			vec2 q = abs(lp - vec2(2.5, 2.5));
			if (q.x + q.y < 0.1) col = vec3(0.98, 0.82, 0.30);
			else if (q.x + q.y < 1.1) col = petal;
		}
		// path and dirt
		float pathm = max(d.g, d.b * 0.9);
		float pe = pathm + (fbm(tile * 3.0 + 9.0) - 0.5) * 0.35;
		ivec2 tcell = ivec2(floor(tile - origin_tiles)) + ivec2(int(data_pad));
		vec4 cc = texelFetch(data, tcell, 0);                       // exact cell: city streets get crisp straight edges
		bool city_cell = cc.g > 0.5 && cc.a < 0.75;
		if (d.a < 0.98 && d.g > 0.02) pe = city_cell ? 1.0 : 0.0;
		if (pe > 0.5) {
			// packed earth: dithered tone patches, trodden streaks, grit, bedded stones with a cast shadow, a few tufts,
			// and the turf standing a little proud of the path (shade under its south side, a lit lip on the north side)
			vec2 g2 = floor(px / 2.0);
			float dither = (hash(g2 + 5.0) - 0.5) * 0.09;
			float ds = fbm(tile * 0.9 + 2.0) + dither;
			vec3 dc = mix(DIRT_D, DIRT_M, 0.72);
			if (ds > 0.40) dc = DIRT_M;
			if (ds > 0.62) dc = mix(DIRT_M, DIRT_L, 0.6);
			float worn = fbm(tile * vec2(0.7, 2.6) + 31.0) + dither * 0.6;       // long flat streaks where feet and wheels go
			if (worn > 0.60) dc = mix(dc, DIRT_L, 0.45);
			else if (worn < 0.34) dc = mix(dc, DIRT_D, 0.35);
			float grit = hash(g2 + 19.0);
			if (grit > 0.955) dc = mix(dc, DIRT_L, 0.5);
			else if (grit < 0.045) dc = mix(dc, DIRT_D, 0.55);
			// stones on an 11px lattice, jittered, 2-5px wide: lit top-left, dark underside
			vec2 sc = floor(px / 11.0);
			float sh = hash(sc + 47.0);
			if (sh > 0.64 && fbm(sc * 0.23 + 3.0) > 0.36) {                       // stones gather in drifts, not evenly
				vec2 at = sc * 11.0 + 3.0 + floor(hash2(sc) * 5.0);
				vec2 r = vec2(1.2, 0.9) + vec2(1.4, 0.9) * hash(sc + 7.0) * step(0.80, sh);
				vec2 q = (px - at) / r;
				vec2 qs = (px - at - vec2(1.0, 1.5)) / r;
				if (dot(q, q) < 1.0) {
					vec3 st = mix(vec3(0.70, 0.60, 0.48), vec3(0.62, 0.60, 0.55), step(0.5, hash(sc + 2.0)));
					if (q.x + q.y < -0.55) st = vec3(0.88, 0.80, 0.66);
					else if (q.y > 0.35) st *= 0.74;
					dc = st;
				} else if (dot(qs, qs) < 1.0) dc = mix(dc, DIRT_D * 0.72, 0.75);
			}
			// a rare tuft that has taken root in the path
			vec2 tc = floor(px / 9.0);
			if (hash(tc + 203.0) > 0.975 && pe < 0.78) {
				vec2 q = floor(px - tc * 9.0);
				if ((q.x == 2.0 && q.y >= 3.0 && q.y <= 5.0) || (q.x == 4.0 && q.y >= 2.0 && q.y <= 5.0) || (q.x == 6.0 && q.y >= 4.0 && q.y <= 5.0)) dc = q.y < 4.0 ? sg(GRASS_L) : sg(GRASS_M);
				else if (q.y == 6.0 && q.x >= 1.0 && q.x <= 6.0) dc = mix(dc, DIRT_D * 0.7, 0.7);
			}
			vec2 up = vec2(0.0, -5.0 / 32.0);
			float pm_up = max(texture(data, duv + up / data_size).g, texture(data, duv + up / data_size).b * 0.9) + (fbm((tile + up) * 3.0 + 9.0) - 0.5) * 0.35;
			float pm_dn = max(texture(data, duv - up / data_size).g, texture(data, duv - up / data_size).b * 0.9) + (fbm((tile - up) * 3.0 + 9.0) - 0.5) * 0.35;
			if (pm_up <= 0.5) dc *= vec3(0.70, 0.68, 0.74);
			else if (pm_dn <= 0.5) dc = mix(dc, DIRT_L * 1.08, 0.6);
			dc = mix(dc, DIRT_D, (1.0 - smoothstep(0.5, 0.54, pe)) * 0.45);  // soft darker rim
			dc = sg_dirt(dc);
			col = dc;
			if (!city_cell && wet > 0.05) {
				// rain on dirt paths: darker mud and glossy sky-coloured puddles in the ruts, with a bright rim and a few ripple glints
				float pd = puddle_at(px) * step(0.5, pe);
				col = mix(col, col * 0.72, 0.5 * wet);
				col = puddle_paint(col, px, pd, vec3(0.42, 0.52, 0.64) * (0.88 + 0.25 * fbm(tile * 6.0 + TIME * 0.15)), vec3(0.80, 0.78, 0.74), 0.68);
				col += vec3(0.45) * step(0.985, hash(floor(px / 2.0) + floor(TIME * 3.0) + 17.0)) * step(0.35, pd) * pd;
				col = mix(col, vec3(0.78, 0.86, 0.94), rain_ring(px) * step(0.45, pd) * 0.8);
			}
			if (city_cell) {
				// ---- Port Halden: asphalt (a=0) and paved sidewalk (a=0.5)
				if (cc.a < 0.25) {
					col = city_asphalt(px, tcell, cc);
					float pud = puddle_at(px);
					col *= 1.0 - 0.3 * wet;
					col = puddle_paint(col, px, pud, vec3(0.34, 0.45, 0.58) * (0.85 + 0.3 * fbm(tile * 5.0 + TIME * 0.2)), vec3(0.66, 0.76, 0.86), 0.66);
					col += vec3(0.5) * step(0.98, hash(floor(px / 2.0) + floor(TIME * 3.0))) * step(0.35, pud) * pud;
					col = mix(col, vec3(0.74, 0.82, 0.92), rain_ring(px) * step(0.45, pud) * 0.7);
				} else {
					col = paving_rain(city_paving(px, tcell), px, tile);
				}
			}
		}
		// grass -> path transition: darker grass fringe hugging the edge, tufts leaning over it, and grass specks creeping into the dirt rim
		if (pe <= 0.5 && pe > 0.36) {
			float fr = smoothstep(0.36, 0.5, pe);
			col = mix(col, sg(GRASS_D) * 0.92, fr * 0.7);
			if (hash(floor(px / 2.0) + 13.0) > 0.72 && pe > 0.43) col = mix(col, sg(GRASS_L), 0.8);  // lit blade tips on the lip
		} else if (pe > 0.5 && pe < 0.6) {
			float sp = hash(floor(px / 2.0) + 71.0);
			if (sp > 0.8) col = mix(col, sg(GRASS_M), 0.7);                                          // grass creeping onto the dirt
			else if (pe < 0.53) col = mix(col, DIRT_D, 0.25);
		}
		if (pe <= 0.5 && cell_kind(tcell) == 2 && cell_kind(ivec2(floor((px - vec2(2.0, 3.0)) / 32.0 - origin_tiles)) + ivec2(int(data_pad))) == 1) col *= 0.72;   // kerb-edge shadow on the grass
		col = mix(col, col * 0.8, (1.0 - smoothstep(0.42, 0.7, sdf)) * 0.5);  // damp grass near shore
		if (sS < 0.42 && sdf < 0.6) col = mix(col, sg(GRASS_L) * 1.05, 0.55);    // sunlit lip above a bank face
	}
	COLOR = vec4(col, 1.0);
}
