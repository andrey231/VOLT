vec3 volt_end_texture(vec3 dir) {
	uint index = uint(pt.endFlashSky.w);
	if (index == 0u) return vec3(0.0);

	vec3 size = abs(dir);
	vec2 uv;
	if (size.y >= max(size.x, size.z)) uv = vec2(dir.x, -sign(dir.y) * dir.z) / size.y;
	else if (size.x >= size.z) uv = vec2(sign(dir.x) * dir.y, dir.z) / size.x;
	else uv = vec2(dir.x, sign(dir.z) * dir.y) / size.z;

	return textureLod(pt_textures[nonuniformEXT((index - 1u) * 3u)], fract(uv * 8.0), 0.0).rgb;
}

#define PT_END_FLASH_LIGHT

vec3 pt_end_flash_light() {
	return vec3(4.6, 3.65, 6.4) * pow(pt.endFlashSky.z, 3.0);
}

vec3 volt_end_afterglow(vec3 dir) {
	float intensity = pt.endFlashSky.z;
	if (intensity <= 0.0) return vec3(0.0);

	vec2 angle = radians(pt.endFlashSky.xy);
	vec3 axis = vec3(-sin(angle.y) * cos(angle.x), -sin(angle.x), cos(angle.y) * cos(angle.x));
	float facing = 0.5 + 0.5 * dot(dir, axis);
	float glow = (0.38 + 0.62 * facing * facing) * smoothstep(-0.65, 0.18, dir.y);
	return vec3(0.14, 0.115, 0.31) * (intensity * intensity * glow);
}

vec3 volt_end_flash(vec3 dir) {
	if (pt.endFlashSky.z <= 0.0 || pt.renderOptions.x == 0u) return vec3(0.0);

	vec2 angle = radians(vec2(90.0 + pt.endFlashSky.x, pt.endFlashSky.y - 180.0));
	vec2 c = cos(angle), s = sin(angle);
	dir.xz = mat2(c.y, -s.y, s.y, c.y) * dir.xz;
	dir.yz = mat2(c.x, s.x, -s.x, c.x) * dir.yz;
	if (dir.y <= 0.0) return vec3(0.0);

	vec2 uv = dir.xz / (1.2 * dir.y) + 0.5;
	if (any(lessThan(uv, vec2(0))) || any(greaterThan(uv, vec2(1)))) return vec3(0.0);

	vec2 atlas = mix(pt.endFlashUv.xy, pt.endFlashUv.zw, uv);
	vec4 flash = textureLod(pt_textures[nonuniformEXT((pt.renderOptions.x - 1u) * 3u)], atlas, 0.0);
	return flash.rgb * flash.a * pt.endFlashSky.z * 1.8;
}

vec3 volt_end_sky(vec3 dir) {
	float upper = smoothstep(-0.21, 0.63, dir.y);
	if (pt_indirectSky) {
		return mix(vec3(0.048, 0.032, 0.083), vec3(0.59, 0.56, 0.75), upper);
	}

	float horizon = exp(-4.6 * abs(dir.y));
	vec3 sky = mix(vec3(0.009, 0.005, 0.022), vec3(0.012, 0.041, 0.078), upper);
	sky = mix(sky, vec3(0.142, 0.079, 0.195), horizon);
	float axis = dot(dir, vec3(0.54, 0.68, -0.49));
	float band = sin(axis * 19.0 + 1.8 * dir.z) + 0.32 * sin(axis * 39.0 - dir.x);
	sky += vec3(0.002, 0.024, 0.029) * smoothstep(-0.8, 1.25, band) * upper;
	sky = sky * 0.72 + volt_end_texture(dir) * vec3(0.052, 0.045, 0.078);
	return sky + volt_end_afterglow(dir) + volt_end_flash(dir) + vec3(0.72, 0.88, 1.0) * pt_stars(dir) * upper;
}
