vec3 pt_tonemap(vec3 hdr) {
	if (pt.params.z == 1.0) {
		float light = dot(hdr, vec3(0.2126, 0.7152, 0.0722));
		float shadow = 1.0 / (1.0 + 135.0 * max(light, 0.0));
		hdr *= 1.08 * (0.88 + 1.32 / (1.0 + 8.0 * light) + 5.0 * shadow * shadow);
	}

	if (pt.sunDir.w > 0.0 && pt.underwater == 0u) {
		float night = 1.0 - smoothstep(-0.25, 0.08, normalize(pt.sunDir.xyz).y);
		float foliage = smoothstep(0.0, 0.55, (hdr.g - max(hdr.r, hdr.b)) / max(hdr.g, 0.001));
		float moonlight = night * foliage * (1.0 - smoothstep(0.10, 0.4, hdr.g));
		hdr += vec3(0.28, 0.23, 1.65) * hdr.g * moonlight;
		float cool = smoothstep(0.0, 0.45, (hdr.b - hdr.r) / max(hdr.b, 0.001));
		float shadows = 1.0 - smoothstep(0.025, 0.24, max(hdr.g, hdr.b));
		hdr *= 1.0 + 0.18 * night * cool * shadows;
	}

	return pt_aces2_srgb(hdr * EXPOSURE);
}
