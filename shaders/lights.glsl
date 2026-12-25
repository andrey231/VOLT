#define PT_BLOCK_LIGHT_BOUNDED_RANGE

vec3 volt_light_tint(vec3 color) {
	if (color.r > 0.99 && color.b < 0.75) {
		if (color.g < 0.30) return vec3(0.82, 0.067, 0.038);
		if (pt.params.z == 1.0 && color.g < 0.50) return vec3(1.04, 0.284, 0.048);
		if (color.g < 0.50) return vec3(0.43, 0.122, 0.035);
		if (color.g < 0.72) return vec3(1.0, 0.49, 0.235);
		return vec3(1.0, 0.74, 0.44);
	}

	if (color.b > 0.99 && color.r > 0.89) return vec3(0.70, 0.91, 1.0);
	if (color.b > 0.99 && color.r < 0.35) return vec3(0.17, 0.75, 1.0);
	if (color.g > 0.99 && color.r < 0.5) return vec3(0.25, 0.95, 0.58);
	return color * mix(vec3(1.0), color, 0.38);
}

vec3 pt_block_light(vec3 color, float level, float d) {
	float range = level + 1.0;
	if (d >= range) return vec3(0.0);

	float x = d / range;
	float window = 1.0 - x * x * x * x;
	if (pt.params.z == 1.0) {
		float spread = smoothstep(2.0, 10.0, d);
		window = mix(window, 1.0 - x * x * x * x * x * x, spread);
	}
	float power = BLOCK_LIGHT_INTENSITY * (level / 15.0);
	float falloff = (1.0 + 0.32 * d) / (d * d + 1.1);
	return volt_light_tint(color) * (power * window * window * falloff);
}
