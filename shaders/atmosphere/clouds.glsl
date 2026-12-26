#define PT_CLOUD_COMPOSITE

layout(buffer_reference, scalar, buffer_reference_align = 8) readonly buffer VoltCloudMap {
	vec2 offset;
	uint cells[];
};

float volt_cloud_body(vec3 p, float tile) {
	float base = 1.0 - smoothstep(0.0, 0.22, p.y);
	p.y -= base * (0.052 + 0.04 * sin(8.0 * p.x + tile) * cos(7.0 * p.z));
	vec3 uv = p * vec3(0.5, 1.0 / 1.15, 0.5) + vec3(0.5, 0, 0.5);
	vec3 edge = 0.5 / vec3(128, 72, 128);
	uv = clamp(uv, edge, 1.0 - edge);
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

float volt_cloud_detail(vec3 q, float nearWeight) {
	mat3 rot = mat3(0, 0.8, 0.6, -0.8, 0.36, -0.48, -0.6, -0.48, 0.64);
	float coarse = volt_cloud_noise(q);
	vec3 r = rot * q + nearWeight * coarse * vec3(0.39, -0.31, 0.22);
	float medium = volt_cloud_noise(r * 2.13);
	vec3 fine = rot * r + nearWeight * medium * vec3(-0.14, 0.11, 0.16);
	float shape = coarse + 0.5 * medium + 0.23 * volt_cloud_noise(fine * 4.37);
	if (nearWeight > 0.0) shape += nearWeight * 0.18 * volt_cloud_noise(rot * fine * 9.2);
	return shape;
}

float volt_cloud_phase(float cosine, float g) {
	return (1.0 - g * g) / (4.0 * PT_PI * pow(max(1.0 + g * g - 2.0 * g * cosine, 0.001), 1.5));
}

vec3 volt_cloud_light(vec3 p, vec3 ray, float tile, float radius, float body, mat2 axes, float relief) {
	vec3 sun = normalize(pt.sunDir.xyz);
	float day = smoothstep(-0.15, 0.08, sun.y);
	vec3 key = sun.y > -0.035 ? sun : normalize(pt.moonDir.xyz);
	vec3 localKey = key;
	localKey.xz = axes * key.xz;
	float toward = volt_cloud_body(p + localKey * 0.024, tile);
	if (relief > 0.0) toward += relief * volt_cloud_noise((p + localKey * 0.024) * (radius * 0.31) + tile);
	float form = smoothstep(-0.4, 1.0, (toward - body) / 0.024);
	float optical = 0.024 * clamp(-toward / 0.016, 0.0, 1.0);
	float stepSize = 0.036;
	float t = 0.024;
	for (int i = 0; i < 8; ++i) {
		t += stepSize;
		float lightBody = volt_cloud_body(p + localKey * t, tile);
		optical += stepSize * (1.0 - smoothstep(-0.024, 0.024, lightBody));
		stepSize *= 1.42;
	}
	float trans = exp(-0.087 * radius * optical);
	float cover = smoothstep(-0.035, 0.065, volt_cloud_body(p + vec3(0, 0.085, 0), tile));
	float rim = smoothstep(-0.35, 0.85, (volt_cloud_body(p - ray * 0.018, tile) - body) / 0.018);
	float lit = mix(trans, smoothstep(0.02, 0.50, trans), 0.5) * mix(0.68, 1.0, form);
	float cosine = dot(ray, key);
	float phase = volt_cloud_phase(cosine, 0.35) + 0.07 * volt_cloud_phase(cosine, 0.90);
	vec3 direct = sun.y > -0.035 ? pt_sun_irradiance() : pt_moon_irradiance();
	float noon = volt_day(sun.y);
	float morning = smoothstep(-0.1, 0.1, sun.x);
	float exposure = 0.58 * cover + 0.42 * smoothstep(0.10, 0.75, p.y);
	float directionality = smoothstep(0.0, 0.095, abs(sun.y + 0.035));
	float light = mix(0.14 + 0.46 * exposure, lit, directionality);
	float edge = smoothstep(0.48, 0.98, rim) * smoothstep(0.15, 0.85, light);

	vec3 base = mix(vec3(0.16, 0.12, 0.30), vec3(0.31, 0.27, 0.51), morning);
	vec3 top = mix(vec3(2.55, 0.85, 0.35), vec3(2.50, 1.33, 0.88), morning);
	base = mix(base, vec3(0.38, 0.74, 1.01), noon);
	top = mix(top, vec3(3.90, 3.76, 3.18), noon);
	base = mix(vec3(0.014, 0.038, 0.079), base, day);
	top = mix(vec3(0.074, 0.165, 0.28) * (0.4 + pt.moonDir.w), top, day);
	base *= 0.73 + 0.55 * exposure + 0.09 * rim;
	float wash = 0.36 * light + 0.64 * smoothstep(0.13, 0.79, light);
	vec3 ambient = mix(base, top, wash) + top * edge * mix(0.34, 0.10, noon);
	ambient *= mix(0.32, 1.0, volt_clear());
	float midday = smoothstep(0.65, 1.0, sun.y);
	return CLOUD_BRIGHTNESS * (1.0 - 0.10 * midday) * (ambient + 0.2 * direct * (0.001 + phase) * lit * mix(0.4, 1.0, form));
}

vec3 volt_cloud_cell(vec2 xz, vec2 cellSize, out vec2 center, out float tile, out float radius, out mat2 axes, out float extent) {
	ivec2 index = ivec2(floor(xz / cellSize));
	center = (vec2(index) + 0.5) * cellSize;
	ivec2 cell = clamp(index + 17, ivec2(0), ivec2(34));
	uint entry = VoltCloudMap(pt.cloudMapAddr).cells[cell.y * 35 + cell.x];
	tile = float(entry & 63u);
	vec4 rnd = volt_cloud_hash(vec4(float(entry >> 8u)) + vec4(0, 1, 2, 3));
	float angle = 6.283185 * rnd.z;
	float stretch = tile >= 60.0 ? 1.0 : mix(mod(tile, 2.0) < 0.5 ? 1.0 : 1.5, mod(tile, 2.0) < 0.5 ? 1.5 : 2.8, rnd.w * rnd.w);
	axes = mat2(cos(angle), sin(angle), -sin(angle), cos(angle));
	axes[0].x /= stretch;
	axes[1].x /= stretch;
	extent = min(mix(137.0, 214.0, rnd.x), 0.49 * min(cellSize.x, cellSize.y));
	radius = extent / stretch;
	vec2 offset = center + (rnd.yz - 0.5) * (cellSize - 2.0 * extent);
	return vec3(offset.x, rnd.z * 6.0, offset.y);
}

float pt_cloud_shadow(vec3 pos, vec3 light) {
	if (pt.cloudMapAddr == 0ul || pt.cloudA.w < 0.5 || light.y <= 0.08 || pt.params.z != 0.0) return 1.0;
	pos += vec3(VoltCloudMap(pt.cloudMapAddr).offset, -pt.cloudA.z).xzy;
	if (pos.y >= 256.0) return 1.0;
	vec2 cellSize = vec2(3072.0 / 7.0);
	float depth = 0.0;
	for (int i = 0; i < 8; ++i) {
		float h = 10.0 + 25.0 * float(i);
		if (h < pos.y) continue;
		vec3 p = pos + light * ((h - pos.y) / light.y);
		vec2 center;
		float tile, radius, extent;
		mat2 axes;
		vec3 origin = volt_cloud_cell(p.xz, cellSize, center, tile, radius, axes, extent);
		vec3 q = (p - origin) / radius;
		q.xz = axes * q.xz;
		if (max(abs(q.x), abs(q.z)) > 1.0 || q.y > 1.15) continue;
		depth += 1.0 - smoothstep(-0.08, 0.10, volt_cloud_body(q, tile));
	}
	float fade = smoothstep(0.08, 0.32, light.y);
	return mix(1.0, exp(-0.9 * depth), 0.74 * fade);
}

bool pt_cloud_volume(vec3 o, vec3 d, float limit, out float first, out vec3 color, out float transmission, out float inverseDepth) {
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
	vec2 invDir = 1.0 / max(abs(d.xz), vec2(1e-7));
	vec2 dirSign = mix(vec2(-1), vec2(1), greaterThanEqual(d.xz, vec2(0)));
	color = vec3(0);
	first = limit;
	for (int cell = 0; cell < 40 && t < limit && transmission > 0.003; ++cell) {
		vec2 center;
		float tile, radius, extent;
		mat2 axes;
		vec3 local = o - volt_cloud_cell(o.xz + d.xz * (t + 0.002), cellSize, center, tile, radius, axes, extent);
		vec2 exitTime = ((center - o.xz) * dirSign + 0.5 * cellSize) * invDir;
		float end = min(limit, min(exitTime.x, exitTime.y));
		vec2 mid = -local.xz * dirSign * invDir;
		vec2 span = extent * invDir;
		t = max(t, max(mid.x - span.x, mid.y - span.y));
		float stop = min(end, min(mid.x + span.x, mid.y + span.y));
		if (abs(d.y) > 1e-6) {
			vec2 heights = (vec2(0, 1.15 * radius) - local.y) / d.y;
			t = max(t, min(heights.x, heights.y));
			stop = min(stop, max(heights.x, heights.y));
		} else if (local.y < 0.0 || local.y > 1.15 * radius) {
			stop = t;
		}
		float detail = 1.0 - smoothstep(140.0, 430.0, t);
		int refinements = 0;
		float stride = mix(0.012, 0.03, smoothstep(160.0, 1600.0, t));
		for (int i = 0; i < 192 && t < stop && transmission > 0.003; ++i) {
			vec3 p = (local + d * t) / radius;
			p.xz = axes * p.xz;
			float body = volt_cloud_body(p, tile);
			float relief = detail * (1.0 - smoothstep(0.022, 0.055, abs(body))) * 0.021;
			float stepSize = max(stride, max(-body * 0.48, (body - 0.009 - 0.018 * detail) * 0.76));
			float nearWeight = 1.0 - smoothstep(60.0, 180.0, t);
			if (relief > 0.0) {
				body += relief * volt_cloud_detail(p * (radius * 0.31) + tile, nearWeight);
				stepSize = mix(stepSize, 0.005, relief / 0.021);
				if (nearWeight > 0.0 && refinements < 3 && abs(body - 0.005) < 0.003) {
					float surface = nearWeight * (1.0 - smoothstep(0.001, 0.003, abs(body - 0.005)));
					stepSize = mix(stepSize, clamp(0.0011 * radius, 0.12, 0.18) / radius, surface);
					refinements++;
				}
			}
			stepSize = min(stop - t, stepSize * radius);
			if (body < 0.009) {
				float density = (1.0 - smoothstep(-0.026, 0.009, body)) * smoothstep(0.025, 0.16, p.y);
				density *= 1.0 - smoothstep(0.78 * range, range, t * horizontal);
				float opacity = 1.0 - exp(-47.0 * density * stepSize / radius);
				if (opacity > 0.001) {
					first = min(first, t);
					inverseDepth += transmission * opacity / max(t, 1.0);
					color += transmission * opacity * volt_cloud_light(p, d, tile, radius, body, axes, relief);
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

bool pt_trace_volume(vec3 o, vec3 d, float limit, out float first, out vec3 color) {
	float transmission, inverseDepth;
	if (!pt_cloud_volume(o, d, limit, first, color, transmission, inverseDepth)) return false;
	if (transmission > 0.0) color += transmission * pt_sky(d);
	return true;
}
