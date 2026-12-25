float volt_clear() {
	return clamp(pt.skyColor.w, 0.0, 1.0);
}

float volt_day(float height) {
	return smoothstep(0.16, 0.54, height);
}

vec3 pt_sun_irradiance() {
	if (pt.params.z != 0.0) return vec3(0.0);
	float h = normalize(pt.sunDir.xyz).y;
	vec3 tint = mix(vec3(1.0, 0.50, 0.31), vec3(1.0, 0.89, 0.68), volt_day(h));
	if (pt.sunDir.w > 0.0) tint = mix(vec3(1.0, 0.43, 0.22), vec3(0.96, 0.87, 0.66), volt_day(h));
	float weather = mix(mix(0.15, 0.045, pt.camPos.w), 1.0, volt_clear());
	return tint * SUN_INTENSITY * 1.25 * smoothstep(-0.03, 0.14, h) * weather;
}

vec3 pt_moon_irradiance() {
	float h = normalize(pt.moonDir.xyz).y;
	vec3 tint = pt.sunDir.w > 0.0 ? vec3(0.72, 1.01, 1.86) : vec3(0.59, 0.86, 1.25);
	return tint * MOON_INTENSITY * pt.moonDir.w
		* smoothstep(-0.02, 0.16, h) * mix(0.2, 1.0, volt_clear());
}

vec3 volt_indirect_sky(vec3 dir, vec3 sun) {
	float up = sqrt(clamp(dir.y, 0.0, 1.0));
	float twilight = smoothstep(-0.24, 0.06, sun.y);
	vec3 night = mix(vec3(0.149, 0.253, 0.53), vec3(0.098, 0.18, 0.482), up) * mix(0.75, 1.0, pt.moonDir.w);
	vec3 evening = mix(vec3(0.61, 0.405, 0.30), vec3(0.29, 0.345, 0.61), up);
	vec3 day = mix(vec3(1.06, 1.19, 1.31), vec3(0.59, 0.86, 1.28), up);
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
	vec3 night = mix(vec3(0.040, 0.088, 0.205), vec3(0.014, 0.029, 0.102), gradient);
	vec3 horizon = mix(vec3(1.28, 0.60, 0.29), vec3(0.9, 0.74, 0.55), morning);
	vec3 high = mix(vec3(0.185, 0.175, 0.39), vec3(0.053, 0.29, 0.39), morning);
	vec3 dusk = mix(horizon, high, gradient);
	float blue = 1.0 - exp(-6.5 * up);
	vec3 noon = mix(vec3(0.28, 0.94, 1.42), vec3(0.0, 0.31, 0.79), blue);
	vec3 sky = mix(night, mix(dusk, noon, day), twilight);
	float facing = clamp(dot(dir, sun), 0.0, 1.0);
	sky += mix(vec3(0.9, 0.41, 0.19), vec3(0.18, 0.32, 0.42), day) * pow(facing, 12.0) * twilight;
	sky *= mix(0.58, 1.0, smoothstep(-0.18, 0.0, dir.y));
	return mix(pt_srgb_to_linear(pt.skyColor.rgb), sky, volt_clear());
}
