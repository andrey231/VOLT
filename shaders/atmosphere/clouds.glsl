#define PT_CLOUD_COMPOSITE

layout(buffer_reference, scalar, buffer_reference_align = 8) readonly buffer VoltCloudMap {
	vec2 offset;
	uint cells[];
};

float volt_cloud_near(vec3 p, float tile) {
	vec3 uv = p * vec3(0.5, 1.0 / 1.15, 0.5) + vec3(0.5, 0, 0.5);
	vec3 edge = 0.5 / vec3(384, 216, 384);
	uv = clamp(uv, edge, 1.0 - edge);
	vec3 texel = uv * vec3(384, 216, 384);
	if (texel.y > 143.5 && all(greaterThan(abs(texel.xz - 192.0), vec2(123.5)))) return 0.15;
	uv.xy = (uv.xy + vec2(mod(tile, 8.0), floor(tile / 8.0))) / 8.0;
	float body = (textureLod(pt_cloud_shapes, uv, 0.0).r - 0.5) * 0.3;
	float bounds = max(max(abs(p.x), abs(p.z)) - 1.0, max(-p.y, p.y - 1.15));
	return max(body, bounds);
}

float volt_cloud_far(vec3 p, float tile) {
	float base = 1.0 - smoothstep(0.0, 0.22, p.y);
	p.y -= base * (0.052 + 0.04 * sin(8.0 * p.x + tile) * cos(7.0 * p.z));
	vec3 uv = p * vec3(0.5, 1.0 / 1.15, 0.5) + vec3(0.5, 0, 0.5);
	vec3 edge = 0.5 / vec3(128, 72, 128);
	uv = clamp(uv, edge, 1.0 - edge);
	uv = (uv * vec3(128, 72, 128) + vec3(256.0 * step(0.5, uv.x), 144.0, 256.0 * step(0.5, uv.z))) / vec3(384, 216, 384);
	uv.xy = (uv.xy + vec2(mod(tile, 8.0), floor(tile / 8.0))) / 8.0;
	float body = (textureLod(pt_cloud_shapes, uv, 0.0).r - 0.5) * 0.3;
	float bounds = max(max(abs(p.x), abs(p.z)) - 1.0, max(-p.y, p.y - 1.15));
	return max(body, bounds);
}

#define PT_CLOUD_MOTION

vec4 volt_cloud_hash(vec4 h) {
	uvec4 n = uvec4(ivec4(h));
	n = (n ^ (n >> 16u)) * 0x7feb352du;
	n = (n ^ (n >> 15u)) * 0x846ca68bu;
	return vec4(n ^ (n >> 16u)) * (1.0 / 4294967296.0);
}

float volt_cloud_noise(vec3 p) {
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float k = dot(floor(p), vec3(1, 157, 11317));
	vec4 corners = k + vec4(0, 1, 157, 158);
	vec4 xy = mix(volt_cloud_hash(corners), volt_cloud_hash(corners + 11317.0), f.z);
	return mix(mix(xy.x, xy.y, f.x), mix(xy.z, xy.w, f.x), f.y) - 0.5;
}

float volt_cloud_lod(vec3 local, float radius, float extent) {
	float distanceToCenter = length(local - vec3(0, 0.5 * radius, 0));
	return smoothstep(1.08, 1.90, distanceToCenter / extent);
}

float volt_cloud_body(vec3 p, float tile, float lod) {
	float body = 0.0;
	if (lod < 1.0) body = volt_cloud_near(p, tile);
	if (lod > 0.0) body = mix(body, volt_cloud_far(p, tile), lod);
	return body;
}

float volt_cloud_surface(vec3 p, float tile, float body, float footprint, float lod) {
	vec2 tap = vec2(mix(0.021, 0.032, footprint), 0.0);
	float neighbors = volt_cloud_body(p + tap.xyy, tile, lod) + volt_cloud_body(p - tap.xyy, tile, lod)
			+ volt_cloud_body(p + tap.yxy, tile, lod) + volt_cloud_body(p - tap.yxy, tile, lod)
			+ volt_cloud_body(p + tap.yyx, tile, lod) + volt_cloud_body(p - tap.yyx, tile, lod);
	return 0.25 * body + 0.125 * neighbors - 0.002;
}

float volt_cloud_detail(vec3 q) {
	mat3 rot = mat3(0, 0.8, 0.6, -0.8, 0.36, -0.48, -0.6, -0.48, 0.64);
	float coarse = volt_cloud_noise(q);
	return 0.65 * coarse + 0.35 * volt_cloud_noise(rot * (q + 0.2 * coarse) * 2.37);
}

float volt_cloud_billows(vec3 p, float tile) {
	return volt_cloud_noise(p * 38.0 + tile);
}

float volt_cloud_phase(float cosine, float g) {
	return (1.0 - g * g) / (4.0 * PT_PI * pow(max(1.0 + g * g - 2.0 * g * cosine, 0.001), 1.5));
}

vec3 volt_cloud_color(float cosine, float height, float closeUp, float cover, float form, float rim, float lit) {
	vec3 sun = normalize(pt.sunDir.xyz);
	float day = smoothstep(-0.15, 0.08, sun.y);
	float noon = volt_day(sun.y);
	float phase = volt_cloud_phase(cosine, 0.35) + 0.07 * volt_cloud_phase(cosine, 0.90);
	vec3 direct = sun.y > -0.035 ? pt_sun_irradiance() : pt_moon_irradiance();
	float morning = smoothstep(-0.1, 0.1, sun.x);
	float exposure = 0.58 * cover + 0.42 * smoothstep(0.10, 0.75, height);
	float directionality = smoothstep(0.0, 0.095, abs(sun.y + 0.035));
	float light = mix(0.14 + 0.46 * exposure, lit, directionality);
	float edge = smoothstep(0.48, 0.98, rim) * smoothstep(0.15, 0.85, light);

	vec3 base = mix(vec3(0.16, 0.12, 0.30), vec3(0.31, 0.27, 0.51), morning);
	vec3 top = mix(vec3(2.55, 0.85, 0.35), vec3(2.50, 1.33, 0.88), morning);
	base = mix(base, vec3(0.255, 0.83, 1.78), noon);
	top = mix(top, vec3(6.75, 6.40, 7.15), noon);
	base = mix(vec3(0.014, 0.038, 0.079), base, day);
	top = mix(vec3(0.074, 0.165, 0.28) * (0.4 + pt.moonDir.w), top, day);
	const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
	float weather = mix(0.32, 1.0, volt_clear());
	float midpoint = weather * sqrt(dot(base, luma) * dot(top, luma));
	base *= 0.83 + 0.51 * exposure + 0.09 * rim;
	base *= 1.0 + closeUp * (0.25 * (rim - 0.5) + 0.24 * (form - 0.5));
	float wash = mix(light, smoothstep(0.13, 0.95, light), 0.55);
	wash *= 1.0 - 0.74 * noon * (1.0 - light * light * light);
	vec3 ambient = mix(base, top, wash) + top * edge * mix(0.34, 0.10, noon);
	vec3 radiance = weather * ambient + 0.2 * direct * (0.001 + phase) * lit * mix(0.4, 1.0, form);
	radiance *= mix(vec3(1), vec3(0.26, 0.29, 0.37), pt.camPos.w * (1.0 - 0.64 * light));
	float brightness = max(dot(radiance, luma), 1e-6);
	radiance *= mix(midpoint, brightness, 0.8) / brightness;
	float midday = smoothstep(0.65, 1.0, sun.y);
	return CLOUD_BRIGHTNESS * (1.0 - 0.10 * midday) * radiance;
}

vec3 volt_cloud_light(vec3 p, vec3 localRay, vec3 localKey, float cosine, float tile, float radius, float body, float closeUp, float relief, float lod) {
	vec3 sun = normalize(pt.sunDir.xyz);
	float reach = mix(0.024, 0.014, closeUp);
	vec3 probe = p + localKey * reach;
	float toward = volt_cloud_body(probe, tile, lod);
	if (relief > 0.0) {
		float noise = 0.0;
		if (lod < 1.0) noise = volt_cloud_noise(probe * (radius * 0.31) + tile);
		if (lod > 0.0) noise = mix(noise, volt_cloud_billows(probe, tile), lod);
		toward += relief * noise;
	}
	float form = smoothstep(-0.4, 1.0, (toward - body) / reach);
	float optical = reach * clamp(-toward / (reach * (2.0 / 3.0)), 0.0, 1.0);
	float stepSize = mix(0.036, 0.018, closeUp);
	float penumbra = mix(0.024, 0.010, closeUp);
	float growth = mix(1.42, 1.63, closeUp);
	float noon = volt_day(sun.y);
	float extinction = mix(0.087, 0.135, noon) * radius;
	float t = reach;
	for (int i = 0; i < 8; ++i) {
		t += stepSize;
		vec3 samplePoint = p + localKey * t;
		if (samplePoint.y > 1.15 + penumbra || optical * extinction > 6.0) break;
		float lightBody = volt_cloud_body(samplePoint, tile, lod);
		optical += stepSize * (1.0 - smoothstep(-penumbra, penumbra, lightBody));
		stepSize *= growth;
	}
	float trans = exp(-extinction * optical);
	float cover = smoothstep(-0.035, 0.065, volt_cloud_body(p + vec3(0, 0.085, 0), tile, lod));
	float rim = smoothstep(-0.35, 0.85, (volt_cloud_body(p - localRay * 0.018, tile, lod) - body) / 0.018);
	float lit = mix(trans, smoothstep(0.02, 0.50, trans), 0.5) * mix(0.52, 1.0, form);
	float bands = 0.28 * smoothstep(0.16, 0.32, lit)
			+ 0.44 * smoothstep(0.43, 0.55, lit) + 0.28 * smoothstep(0.73, 0.85, lit);
	lit = mix(lit, bands, closeUp * 0.82);
	return volt_cloud_color(cosine, p.y, closeUp, cover, form, rim, lit);
}

float volt_cloud_storm() {
	return smoothstep(0.0, 1.0, max(pt.camPos.w, 0.75 * (1.0 - volt_clear())));
}

const float VOLT_BANK_START = 0.37;

float volt_bank_node(ivec2 cell) {
	cell = clamp(cell + 17, ivec2(0), ivec2(34));
	uint entry = VoltCloudMap(pt.cloudMapAddr).cells[cell.y * 35 + cell.x];
	if ((entry & 64u) == 0u) return 0.0;
	float fair = float((entry >> 7u) & 63u) / 63.0;
	float front = float((entry >> 13u) & 15u) / 15.0;
	return mix(fair, 0.59 + 0.64 * front, volt_cloud_storm());
}

vec3 volt_cloud_cell(ivec2 index, vec2 cellSize, out float tile, out float radius, out mat2 axes, out float extent) {
	vec2 center = (vec2(index) + 0.5) * cellSize;
	ivec2 cell = clamp(index + 17, ivec2(0), ivec2(34));
	uint entry = VoltCloudMap(pt.cloudMapAddr).cells[cell.y * 35 + cell.x];
	tile = float(entry & 63u);
	// CloudPool stores clear-sky bands and crossing storm fronts in world cells.
	bool layoutData = (entry & 64u) != 0u && tile < 60.0;
	float clearBand = float((entry >> 7u) & 63u) / 63.0;
	float front = float((entry >> 13u) & 15u) / 15.0;
	float storm = layoutData ? volt_cloud_storm() : 0.0;
	float coverage = layoutData ? mix(clearBand, 0.04 + 0.96 * front, storm) : 1.0;
	vec4 rnd = volt_cloud_hash(vec4(float(entry >> 8u)) + vec4(0, 1, 2, 3));
	float angle = 6.283185 * rnd.z;
	float stretch = tile >= 60.0 ? 1.0 : mix(1.0, 1.18, rnd.w * rnd.w);
	axes = mat2(cos(angle), sin(angle), -sin(angle), cos(angle));
	axes[0].x /= stretch;
	axes[1].x /= stretch;
	extent = mix(137.0, 214.0, rnd.x);
	if (layoutData) {
		float bank = smoothstep(0.68, 1.0, coverage);
		extent = mix(135.0, mix(178.0, 214.0, rnd.x), coverage) + 32.0 * (rnd.x - 0.5) * (1.0 - bank);
		extent = mix(extent, 214.0, storm * front);
		extent *= smoothstep(0.015, 0.22, coverage);
	}
	extent = min(extent, 0.49 * min(cellSize.x, cellSize.y));
	radius = extent / stretch;
	vec2 offset = center + (rnd.yz - 0.5) * (cellSize - 2.0 * extent);
	float lift = layoutData ? mix(18.0, 85.0, rnd.w) * (1.0 - storm * front) : rnd.z * 6.0;
	return vec3(offset.x, min(lift, 256.0 - 1.15 * radius), offset.y);
}

struct VoltCloudInstance {
	vec3 origin;
	mat2 axes;
	float radius;
	float tile;
	float lod;
};

VoltCloudInstance volt_cloud_primary(ivec2 index, vec2 cellSize, vec3 camera, out float extent) {
	VoltCloudInstance cloud;
	cloud.origin = volt_cloud_cell(index, cellSize, cloud.tile, cloud.radius, cloud.axes, extent);
	cloud.lod = extent >= 1.0 ? volt_cloud_lod(camera - cloud.origin, cloud.radius, extent) : 1.0;
	return cloud;
}

// Each corner is shared by four cells. Pick a different mapped tile from the primary.
VoltCloudInstance volt_cloud_cluster(ivec2 node, vec2 cellSize, vec3 camera, float coverage) {
	ivec2 cell = clamp(node + ivec2(18, 16), ivec2(0), ivec2(34));
	uint entry = VoltCloudMap(pt.cloudMapAddr).cells[cell.y * 35 + cell.x];
	float tile = float(entry & 63u);
	vec4 rnd = volt_cloud_hash(float(entry >> 8u) + vec4(17, 18, 19, 20));
	float angle = 6.283185 * rnd.z;
	mat2 axes = mat2(cos(angle), sin(angle), -sin(angle), cos(angle));
	vec2 offset = (vec2(node) + (rnd.xy - 0.5) * 0.18) * cellSize;
	float radius = mix(160.0, 204.0, rnd.x) * smoothstep(VOLT_BANK_START, 0.87, coverage);
	if (tile >= 60.0 || radius < 10.0) radius = 0.0;
	vec3 origin = vec3(offset.x, min(28.0 + 62.0 * rnd.w, 256.0 - 1.15 * radius), offset.y);
	float lod = radius > 0.0 ? volt_cloud_lod(camera - origin, radius, radius) : 1.0;
	return VoltCloudInstance(origin, axes, radius, tile, lod);
}

void volt_cloud_nearest(VoltCloudInstance cloud, vec3 world, inout float gap, inout VoltCloudInstance hit) {
	if (cloud.radius < 1.0) return;
	vec3 delta = world - cloud.origin;
	delta.xz = cloud.axes * delta.xz;
	float bounds = max(max(abs(delta.x), abs(delta.z)) - cloud.radius, max(-delta.y, delta.y - 1.15 * cloud.radius));
	if (bounds >= gap) return;
	float distanceToBody = bounds > 0.15 * cloud.radius ? bounds
			: volt_cloud_body(delta / cloud.radius, cloud.tile, cloud.lod) * cloud.radius;
	if (distanceToBody < gap) {
		gap = distanceToBody;
		hit = cloud;
	}
}

void volt_cloud_neighbours(ivec2 index, vec2 cellSize, vec3 camera, out VoltCloudInstance clouds[4]) {
	for (int j = 0; j < 4; ++j) {
		ivec2 node = index + ivec2(j & 1, j >> 1);
		float coverage = volt_bank_node(node);
		clouds[j].radius = 0.0;
		if (coverage <= VOLT_BANK_START) continue;
		clouds[j] = volt_cloud_cluster(node, cellSize, camera, coverage);
	}
}

float pt_cloud_shadow(vec3 pos, vec3 light) {
	if (pt.cloudMapAddr == 0ul || pt.cloudA.w < 0.5 || light.y <= 0.08 || pt.params.z != 0.0) return 1.0;
	vec3 offset = vec3(VoltCloudMap(pt.cloudMapAddr).offset, -pt.cloudA.z).xzy;
	pos += offset;
	if (pos.y >= 256.0) return 1.0;
	vec3 camera = pt.camPos.xyz + offset;
	vec2 cellSize = vec2(3072.0 / 7.0);
	float depth = 0.0;
	VoltCloudInstance primary, neighbours[4], hit;
	ivec2 last = ivec2(9999);
	for (int i = 0; i < 8; ++i) {
		float h = 10.0 + 25.0 * float(i);
		if (h < pos.y) continue;
		vec3 p = pos + light * ((h - pos.y) / light.y);
		ivec2 index = ivec2(floor(p.xz / cellSize));
		if (any(notEqual(last, index))) {
			float extent;
			primary = volt_cloud_primary(index, cellSize, camera, extent);
			volt_cloud_neighbours(index, cellSize, camera, neighbours);
			last = index;
		}
		float gap = 1e5;
		volt_cloud_nearest(primary, p, gap, hit);
		for (int j = 0; j < 4; ++j) volt_cloud_nearest(neighbours[j], p, gap, hit);
		if (gap < 1e5) depth += 1.0 - smoothstep(-0.08, 0.10, gap / hit.radius);
	}
	float fade = smoothstep(0.08, 0.32, light.y);
	return mix(1.0, exp(-0.9 * depth), 0.74 * fade);
}

bool volt_cloud_volume(vec3 o, vec3 d, float limit, bool reflected, out float first, out vec3 color, out float transmission, out float inverseDepth) {
	inverseDepth = 0.0;
	transmission = 1.0;
	if (pt.cloudMapAddr == 0ul || pt.cloudA.w < 0.5 || pt.params.z != 0.0) return false;
	o += vec3(VoltCloudMap(pt.cloudMapAddr).offset, -pt.cloudA.z).xzy;
	float t = 0.0;
	if (abs(d.y) < 1e-6) {
		if (o.y < 0.0 || o.y > 256.0) return false;
	} else {
		vec2 slab = (vec2(0, 256) - o.y) / d.y;
		t = max(t, min(slab.x, slab.y));
		limit = min(limit, max(slab.x, slab.y));
	}
	float range = 3.0 * min(pt.cloudB.w, 2304.0);
	float horizontal = length(d.xz);
	limit = min(limit, range / max(horizontal, 0.001));
	if (t >= limit) return false;

	vec2 cellSize = vec2(3072.0 / 7.0);
	vec3 sun = normalize(pt.sunDir.xyz);
	vec3 key = sun.y > -0.035 ? sun : normalize(pt.moonDir.xyz);
	float cosine = dot(d, key);
	vec2 invDir = 1.0 / max(abs(d.xz), vec2(1e-7));
	vec2 dirSign = mix(vec2(-1), vec2(1), greaterThanEqual(d.xz, vec2(0)));
	color = vec3(0);
	first = limit;
	vec3 camera = pt.camPos.xyz + vec3(VoltCloudMap(pt.cloudMapAddr).offset, -pt.cloudA.z).xzy;
	// Advance integer coordinates even when the hit rounds back onto the entry plane.
	ivec2 index = ivec2(floor((o.xz + d.xz * t) / cellSize));
	ivec2 stepDir = ivec2(dirSign);
	vec2 forward = max(dirSign, vec2(0.0));
	for (int cell = 0; cell < 40 && t < limit && transmission > 0.003; ++cell) {
		float extent;
		VoltCloudInstance primary = volt_cloud_primary(index, cellSize, camera, extent);
		VoltCloudInstance neighbours[4];
		volt_cloud_neighbours(index, cellSize, camera, neighbours);
		vec2 edge = (vec2(index) + forward) * cellSize;
		vec2 exitTime = (edge - o.xz) * dirSign * invDir;
		exitTime = mix(exitTime, vec2(1e20), lessThan(abs(d.xz), vec2(1e-7)));
		float crossing = min(exitTime.x, exitTime.y);
		index += stepDir * ivec2(lessThanEqual(exitTime, vec2(crossing)));
		float end = clamp(crossing, t, limit);
		// Reject corner volumes once per ray segment before sampling the density field.
		bool bank = false;
		for (int j = 0; j < 4; ++j) {
			float radius = neighbours[j].radius;
			if (radius == 0.0) continue;
			vec3 delta = neighbours[j].origin - o;
			delta.y += 0.575 * radius;
			vec3 closest = delta - d * clamp(dot(delta, d), t, end);
			if (dot(closest, closest) > 2.45 * radius * radius) {
				neighbours[j].radius = 0.0;
			} else {
				bank = true;
			}
		}
		float stop = end;
		if (!bank) {
			if (extent < 1.0) {
				t = end;
				continue;
			}
			vec3 local = o - primary.origin;
			vec2 mid = -local.xz * dirSign * invDir;
			vec2 span = extent * invDir;
			t = max(t, max(mid.x - span.x, mid.y - span.y));
			stop = min(end, min(mid.x + span.x, mid.y + span.y));
			if (abs(d.y) > 1e-6) {
				vec2 heights = (vec2(0, 1.15 * primary.radius) - local.y) / d.y;
				t = max(t, min(heights.x, heights.y));
				stop = min(stop, max(heights.x, heights.y));
			} else if (local.y < 0.0 || local.y > 1.15 * primary.radius) {
				stop = t;
			}
		}
		for (int i = 0; i < 384 && t < stop && transmission > 0.003; ++i) {
			vec3 world = o + d * t;
			VoltCloudInstance hit;
			float gap = 1e5;
			volt_cloud_nearest(primary, world, gap, hit);
			if (bank) {
				for (int j = 0; j < 4; ++j) volt_cloud_nearest(neighbours[j], world, gap, hit);
			}
			if (gap >= 1e5) break;
			float radius = hit.radius;
			float body = gap / radius;
			float stride = mix(0.008, 0.018, smoothstep(160.0, 1600.0, t));
			if (body >= 0.032) {
				t += radius * max(stride, (body - 0.026) * 0.84);
				continue;
			}
			float lod = hit.lod;
			float tile = hit.tile;
			float footprint = smoothstep(1.0, 6.0, t / radius);
			float nearLimit = min(3.0 * radius, 420.0);
			float detail = 1.0 - smoothstep(140.0, 430.0, t);
			vec3 localKey = key;
			localKey.xz = hit.axes * key.xz;
			vec3 localRay = d;
			localRay.xz = hit.axes * d.xz;
			vec3 p = (world - hit.origin) / radius;
			p.xz = hit.axes * p.xz;
			float closeUp = 1.0 - smoothstep(0.25 * nearLimit, nearLimit, t);
			float proximity = 1.0 - smoothstep(0.15, 0.60, t / radius);
			float stepSize = max(stride, -body * 0.48);
			if (body > -0.035) {
				float filterWidth = mix(1.0, footprint * (1.0 - closeUp), lod);
				body = volt_cloud_surface(p, tile, body, filterWidth, lod);
				if (lod > 0.0 && detail > 0.0 && body > -0.035 && body < 0.01) {
					float interior = 1.0 - smoothstep(-0.02, 0.01, body);
					body += 0.016 * lod * detail * interior * volt_cloud_detail(p * 21.0 + tile);
				}
			}
			float relief = (1.0 - lod) * 0.021 * detail * (1.0 - smoothstep(0.022, 0.055, abs(body)));
			if (relief > 0.0) {
				vec3 q = p * (radius * 0.31) + tile;
				float coarse = volt_cloud_noise(q);
				float nearWeight = 1.0 - smoothstep(60.0, 180.0, t);
				mat3 rot = mat3(0, 0.8, 0.6, -0.8, 0.36, -0.48, -0.6, -0.48, 0.64);
				vec3 r = rot * q + nearWeight * coarse * vec3(0.39, -0.31, 0.22);
				vec3 fine = rot * r;
				body += relief * (coarse + 0.32857143 * volt_cloud_noise(fine * 4.37));
				if (nearWeight > 0.0) {
					body += relief * nearWeight * 0.126 * volt_cloud_noise(rot * fine * 9.2);
				}
			}
			float billows = 0.015 * lod * closeUp * (1.0 - smoothstep(0.008, 0.023, abs(body)));
			if (billows > 0.0) {
				float lobe = volt_cloud_billows(p, tile);
				float fine = volt_cloud_noise(p.yzx * 84.0 + tile + lobe * vec3(0.7, -0.5, 0.6));
				body += billows * (lobe + 0.24 * fine);
			}
			float surface = 1.0 - smoothstep(0.004, 0.015, abs(body));
			float visible = smoothstep(0.05, 0.70, transmission);
			float fineStep = reflected ? 0.006 : mix(0.0036, 0.0019, proximity);
			float core = (1.0 - lod) * (1.0 - smoothstep(-0.02, 0.0, body));
			stepSize *= 1.0 - 0.40 * core * smoothstep(0.01, 0.45, transmission);
			stepSize = mix(stepSize, fineStep, surface * visible * closeUp);
			stepSize = min(stop - t, stepSize * radius);
			float shading = lod * closeUp;
			float outer = mix(0.009, 0.003 - proximity * 0.0015, shading);
			if (body < outer) {
				float inner = mix(-0.032, mix(-0.023 - 0.009 * footprint, -0.005 + proximity * 0.0025, closeUp), lod);
				float density = (1.0 - smoothstep(inner, outer, body)) * smoothstep(0.025, 0.16, p.y);
				density *= 1.0 - smoothstep(0.78 * range, range, t * horizontal);
				float opacity = 1.0 - exp(-mix(47.0, 176.0 + proximity * 128.0, shading) * density * stepSize / radius);
				if (opacity > 0.001) {
					first = min(first, t);
					inverseDepth += transmission * opacity / max(t, 1.0);
					color += transmission * opacity * volt_cloud_light(p, localRay, localKey, cosine, tile, radius, body, shading, relief + billows, lod);
					transmission *= 1.0 - opacity;
				}
			}
			t += stepSize;
		}
		t = end;
	}
	if (transmission >= 1.0) return false;
	if (transmission < 0.003) transmission = 0.0;
	float haze = smoothstep(0.05 * range, 0.96 * range, first * horizontal);
	if (haze > 0.0) {
		vec3 air = volt_painted_sky(d, normalize(pt.sunDir.xyz)) * volt_clear();
		color = mix(color, (1.0 - transmission) * air, haze);
	}
	return true;
}

bool pt_cloud_volume(vec3 o, vec3 d, float limit, out float first, out vec3 color, out float transmission, out float inverseDepth) {
	return volt_cloud_volume(o, d, limit, false, first, color, transmission, inverseDepth);
}

bool pt_trace_volume(vec3 o, vec3 d, float limit, out float first, out vec3 color) {
	float transmission, inverseDepth;
	if (!volt_cloud_volume(o, d, limit, true, first, color, transmission, inverseDepth)) return false;
	if (transmission > 0.0) color += transmission * pt_sky(d);
	return true;
}
