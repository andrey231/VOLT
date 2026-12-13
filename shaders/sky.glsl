float volt_clear() {
	return clamp(pt.skyColor.w, 0.0, 1.0);
}

float volt_day(float height) {
	return smoothstep(0.16, 0.54, height);
}

vec3 pt_sun_irradiance() {
	float h = normalize(pt.sunDir.xyz).y;
	vec3 tint = mix(vec3(1.0, 0.50, 0.31), vec3(1.0, 0.89, 0.68), volt_day(h));
	float weather = mix(mix(0.15, 0.045, pt.camPos.w), 1.0, volt_clear());
	return tint * SUN_INTENSITY * 1.25 * smoothstep(-0.03, 0.14, h) * weather;
}

vec3 pt_moon_irradiance() {
	float h = normalize(pt.moonDir.xyz).y;
	return vec3(0.59, 0.86, 1.25) * MOON_INTENSITY * pt.moonDir.w
		* smoothstep(-0.02, 0.16, h) * mix(0.2, 1.0, volt_clear());
}

vec3 volt_indirect_sky(vec3 dir, vec3 sun) {
	float up = sqrt(clamp(dir.y, 0.0, 1.0));
	float twilight = smoothstep(-0.24, 0.06, sun.y);
	vec3 night = vec3(0.065, 0.135, 0.225) * mix(0.55, 1.0, pt.moonDir.w);
	vec3 evening = mix(vec3(0.54, 0.40, 0.37), vec3(0.28, 0.34, 0.53), up);
	vec3 day = mix(vec3(1.06, 1.19, 1.31), vec3(0.56, 0.89, 1.23), up);
	vec3 light = mix(night, mix(evening, day, volt_day(sun.y)), twilight);
	float facing = max(dot(dir, sun), 0.0);
	light += vec3(0.35, 0.17, 0.075) * pow(facing, 4.0) * twilight * (1.0 - volt_day(sun.y));
	return light * mix(0.3, 1.0, smoothstep(-0.18, 0.0, dir.y));
}

vec3 volt_painted_sky(vec3 dir, vec3 sun) {
	float up = clamp(dir.y, 0.0, 1.0);
	float gradient = 1.0 - exp(-4.2 * up);
	float day = volt_day(sun.y);
	float twilight = smoothstep(-0.23, 0.03, sun.y);
	float morning = smoothstep(-0.1, 0.1, sun.x);
	vec3 night = mix(vec3(0.028, 0.076, 0.135), vec3(0.012, 0.037, 0.071), gradient);
	vec3 horizon = mix(vec3(1.12, 0.62, 0.40), vec3(0.9, 0.74, 0.55), morning);
	vec3 high = mix(vec3(0.225, 0.21, 0.36), vec3(0.053, 0.29, 0.39), morning);
	vec3 dusk = mix(horizon, high, gradient);
	vec3 noon = mix(vec3(0.54, 1.08, 0.99), vec3(0.003, 0.41, 0.55), gradient);
	vec3 sky = mix(night, mix(dusk, noon, day), twilight);
	float facing = clamp(dot(dir, sun), 0.0, 1.0);
	sky += mix(vec3(0.9, 0.41, 0.19), vec3(0.32, 0.38, 0.35), day) * pow(facing, 12.0) * twilight;
	sky *= mix(0.58, 1.0, smoothstep(-0.18, 0.0, dir.y));
	return mix(pt_srgb_to_linear(pt.skyColor.rgb), sky, volt_clear());
}

vec3 pt_sky(vec3 dir) {
	if (pt.sunDir.w <= 0.0) return pt_srgb_to_linear(pt.skyColor.rgb) * 0.05;

	vec3 sun = normalize(pt.sunDir.xyz);
	float weather = mix(mix(0.82, 0.64, pt.camPos.w), 1.0, volt_clear());
	if (pt_indirectSky) return volt_indirect_sky(dir, sun) * weather;

	vec3 sky = volt_painted_sky(dir, sun) * weather;
	vec4 disk = pt_sun_sprite(dir);
	vec4 moon = pt_moon_sprite(dir);
	vec3 warm = mix(vec3(1.0, 0.57, 0.28), vec3(1.0, 0.94, 0.78), volt_day(sun.y));
	sky += 3.2 * warm * pt_srgb_to_linear(disk.rgb) * disk.a * volt_clear();
	sky += vec3(0.86, 1.04, 1.23) * pt_srgb_to_linear(moon.rgb) * moon.a * volt_clear();
	return sky + vec3(0.59, 0.76, 0.89) * pt_stars(dir);
}

vec3 pt_cloud(vec3 n, vec3 color) {
	vec3 sd = normalize(pt.sunDir.xyz);
	float day = volt_day(sd.y);
	vec3 tint = mix(vec3(1.03, 0.77, 0.69), vec3(1.15, 1.11, 0.94), day);
	vec3 base = pt_srgb_to_linear(color) * tint;
	float face = n.y > 0.5 ? 1.0 : (n.y < -0.5 ? 0.7 : (abs(n.x) > 0.5 ? 0.9 : 0.8));
	float sun = max(dot(n, sd), 0.0) * smoothstep(-0.05, 0.15, sd.y) * volt_clear();
	vec3 night = vec3(0.021, 0.056, 0.089) * mix(0.5, 1.0, volt_clear());
	return mix(night, base, smoothstep(-0.19, 0.04, sd.y)) * (face * CLOUD_BRIGHTNESS + 0.25 * sun);
}

