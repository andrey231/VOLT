#define PT_NETHER_LIT_SCATTER

vec3 volt_nether_air() {
	vec3 fog = max(pt.skyColor.rgb, vec3(0.0));
	vec3 hue = fog / max(max(fog.r, fog.g), max(fog.b, 0.001));
	return vec3(0.030, 0.018, 0.023) + hue * vec3(0.16, 0.084, 0.115);
}

vec3 pt_nether_scatter(float distance, vec3 incoming) {
	float visibility = 1.0 - exp(-0.15 * distance);
	vec3 fill = vec3(0.16, 0.134, 0.16) + volt_nether_air() * 1.55;
	float energy = dot(max(incoming, vec3(0.0)), vec3(0.2126, 0.7152, 0.0722));
	return fill * visibility * visibility * (energy / (energy + 0.010));
}
