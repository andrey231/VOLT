#if PT_VOLUMETRIC_FOG
#define PT_FULL_RANGE_FOG
#define PT_SUN_SHAFT_RANGE (GOD_RAYS > 0.0 && pt.params.z == 0.0 && pt.sunDir.y > 0.04 ? 64.0 : 0.0)

vec3 volt_air_color(vec3 dir) {
	vec3 sun = normalize(pt.sunDir.xyz);
	float day = volt_day(sun.y);
	float twilight = smoothstep(-0.23, 0.035, sun.y);
	float clear = volt_clear();
	float forward = max(dot(dir, sun), 0.0);
	float glow = forward * forward;
	glow *= glow;
	vec3 nightTint = pt.sunDir.w > 0.0 ? vec3(0.036, 0.079, 0.186) : vec3(0.023, 0.062, 0.115);
	vec3 night = nightTint * mix(0.68, 1.0, pt.moonDir.w);
	vec3 evening = mix(vec3(0.30, 0.26, 0.37), vec3(0.91, 0.47, 0.27), glow);
	vec3 noon = mix(vec3(0.11, 0.49, 0.76), vec3(0.55, 0.84, 0.98), glow);
	vec3 air = mix(night, mix(evening, noon, day), twilight);
	vec3 rain = mix(vec3(0.013, 0.026, 0.049), vec3(0.23, 0.31, 0.36), twilight);
	air = mix(rain * mix(1.0, 0.55, pt.camPos.w), air, clear);
	return air;
}

#define PT_SHAFT_SAMPLE volt_shaft_sample
#define PT_SHAFT_SCATTER volt_sun_shafts
float volt_shadow = 0.0;
#ifndef PT_SHAFT_INTEGRATED
float volt_last_distance = 0.0;
#endif

vec3 volt_shaft_sample(vec3 visibility, float span) {
	float occlusion = 1.0 - clamp(dot(visibility, vec3(0.2126, 0.7152, 0.0722)), 0.0, 1.0);
	float optical = span * 0.28;
	float decay = exp(-optical);
	float average = mix(occlusion, volt_shadow, (1.0 - decay) / max(optical, 0.00001));
	volt_shadow = mix(occlusion, volt_shadow, decay);
	float gap = smoothstep(0.06, 0.84, 1.0 - occlusion);
	return visibility * average * mix(0.42, 1.38, gap);
}

vec3 volt_sun_shafts(float distance, float cosine, vec3 incident) {
	if (GOD_RAYS <= 0.0 || distance >= 64.0 || pt.sunDir.y <= 0.04) return vec3(0);

#ifndef PT_SHAFT_INTEGRATED
	vec3 sun = pt_sun_irradiance();
	incident = sun * volt_shaft_sample(incident / max(sun, vec3(0.001)), distance - volt_last_distance);
	volt_last_distance = distance;
#endif
	float d = max(1.0 + 0.55 * 0.55 - 1.1 * cosine, 0.2025);
	float phase = 1.75 + 1.23 * (1.0 - 0.55 * 0.55) / (d * sqrt(d));
	float fade = smoothstep(0.5, 4.0, distance) * (1.0 - smoothstep(16.0, 64.0, distance));
	return incident * (GOD_RAYS * phase * fade * volt_clear() * smoothstep(0.04, 0.22, pt.sunDir.y));
}

vec4 pt_fog_medium(float altitude, float distance, float cosine, vec3 incident, vec3 local, vec3 dir) {
	if (pt.params.z == 2.0) {
		float layer = smoothstep(0.0, 48.0, altitude) * (1.0 - smoothstep(80.0, 145.0, altitude));
		float density = 0.00185 * layer * FOG_DENSITY * smoothstep(5.0, 55.0, distance);
		vec3 air = mix(vec3(0.105, 0.069, 0.156), vec3(0.094, 0.15, 0.225), smoothstep(42.0, 110.0, altitude));
		return vec4(air + volt_end_afterglow(dir) + local * 0.12, density);
	}

	if (pt.params.z == 1.0) {
		float low = 1.0 - smoothstep(31.0, 70.0, altitude);
		float density = FOG_DENSITY * mix(0.007, 0.013, low) * smoothstep(1.0, 10.0, distance);
		vec3 glow = local / (1.0 + local * 0.22);
		float energy = dot(glow, vec3(0.2126, 0.7152, 0.0722));
		return vec4(volt_nether_air() * (energy / (energy + 0.18)) + glow * 0.32, density);
	}

	float weather = 1.0 - volt_clear();
	float lowland = 1.0 - smoothstep(62.0, 145.0, altitude);
	float horizon = 1.0 - smoothstep(0.0, 0.72, abs(dir.y));
	float farWeight = smoothstep(12.0, 110.0, distance);
	float density = mix(0.00043, 0.00086, lowland);
	density = mix(density, 0.00155 * (0.72 + 0.28 * horizon), farWeight);
	density *= 1.0 - 0.94 * smoothstep(145.0, 275.0, altitude);
	density *= 0.7225 * FOG_DENSITY * (1.0 + 1.9 * weather) * smoothstep(0.5, 5.0, distance);
	float phase = 0.84 * inversesqrt(pow(max(1.16 - 0.8 * cosine, 0.36), 3.0));
	vec3 scatter = incident * vec3(0.082, 0.101, 0.135) * phase;
	scatter = mix(scatter, volt_air_color(dir), 0.84 * farWeight);

#ifndef PT_SHAFT_INTEGRATED
	scatter += volt_sun_shafts(distance, cosine, incident);
#endif
	scatter += local * 0.23;
	return vec4(scatter, density);
}
#endif
